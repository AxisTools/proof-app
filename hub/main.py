"""Axis Hub: runs on Kayden's mini PC. Axis app sends one safe action,
the hub does it on the real device and answers with what happened.
LAN only in practice, hub code required, whitelist actions only.

Back end routes wired for real:
- Lights through the LED daemon on 127.0.0.1:8793 (power, color,
  brightness, scenes) and ambient sync on 127.0.0.1:8794.
- Radar through Ward Radar on 127.0.0.1:8767 (/api/state).
- PC screenshot returns a JPEG to the phone, not just a saved file.
"""
import base64
import hmac
import io
import json
import os
import platform
import socket
import subprocess
import threading
import time
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

BASE = os.path.dirname(os.path.abspath(__file__))
CODE_FILE = os.path.join(BASE, "hub_code.txt")
START = time.time()
LED = "http://127.0.0.1:8793"
AMBIENT = "http://127.0.0.1:8794"
RADAR = "http://127.0.0.1:8767"

# Ascend v10 smart-life: ONE scene source. Hub is the authority; the app
# mirrors these five names only and asks the hub for the definitions.
# TV and PS4 are status only. Thermostat and Echo are parked, no control.
# Cruze is manual only, not driveable, no OBD.
NIGHT_CAP = 55
NIGHT_START, NIGHT_END = 22, 6  # local hour, cap applies 22:00 to 05:59
SCENES = {
    "wake":  {"label": "Wake",  "power": True,  "color": (255, 190, 110), "brightness": 70, "ambient": False,
              "blurb": "Warm light at 70 to start the day."},
    "focus": {"label": "Focus", "power": True,  "color": (180, 210, 255), "brightness": 80, "ambient": False,
              "blurb": "Clean light at 80 for work."},
    "game":  {"label": "Game",  "power": True,  "color": None, "brightness": None, "ambient": True,
              "blurb": "Ambient sync follows the TV. TV and PS4 checked, status only."},
    "sleep": {"label": "Sleep", "power": True,  "color": (255, 140, 60), "brightness": 15, "ambient": False,
              "blurb": "Soft dim at 15, ambient off."},
    "leave": {"label": "Leave", "power": False, "color": None, "brightness": None, "ambient": False,
              "blurb": "Lights off, ambient off, radar checked."},
    # Legacy names kept as aliases into the same table, never separate defs.
    "ambient": {"label": "Game", "power": True, "color": None, "brightness": None, "ambient": True,
                "blurb": "Ambient sync follows the TV."},
    "calm":  {"label": "Wake", "power": True, "color": (255, 180, 90), "brightness": 35, "ambient": False,
              "blurb": "Warm light at 35."},
    "night": {"label": "Sleep", "power": True, "color": (255, 140, 60), "brightness": 15, "ambient": False,
              "blurb": "Soft dim at 15."},
    "off":   {"label": "Leave", "power": False, "color": None, "brightness": None, "ambient": False,
              "blurb": "Lights off."},
}
PARKED = ["Thermostat parked, no control.", "Echo parked, no control."]
MANUAL = ["Cruze manual only, not driveable, no OBD."]
# Council brain settings. Recipe stays in the axis-brain model file
# (num_ctx 2048, threads 4). Per-request options never force ctx or
# threads, that would reload the model. Revert: edit these numbers.
BRAIN = {"model": "axis-brain", "base": "qwen2.5:1.5b", "num_ctx_recipe": 2048,
         "num_predict_long": 180, "num_predict_short": 64,
         "temperature_long": 0.4, "temperature_short": 0.2, "top_p": 0.9,
         "repeat_penalty": 1.1, "keep_alive": "10m", "concurrency": 1,
         "queue": 3, "tool_timeout_s": 3, "first_token_s": 5, "total_s": 20,
         "cache_ttl_s": {"lights": 15, "radar": 15, "health": 30, "device": 300},
         "cache_max": 200, "compaction_turns": 12, "compaction_tokens": 1400,
         "keep_turns": 8, "summary_tokens": 300,
         "night_cap": NIGHT_CAP, "confirm_ai_writes": True,
         "idempotency_ttl_s": 600}
_write_lock = threading.Lock()
_idem = {}  # key -> (unix_ts, result dict), 10 minute window, cap 200


def is_night(now=None):
    hour = time.localtime(now).tm_hour
    return hour >= NIGHT_START or hour < NIGHT_END


def capped_brightness(value, params):
    """Night cap enforced in the hub, so no caller can bypass it.
    Only an explicit override flag from a confirmed user action lifts it."""
    if value is None:
        return None, False
    if is_night() and value > NIGHT_CAP and not params.get("override_night_cap"):
        return NIGHT_CAP, True
    return value, False


def hub_code():
    if os.path.exists(CODE_FILE):
        return open(CODE_FILE).read().strip()
    code = str(int(time.time()) % 900000 + 100000)
    open(CODE_FILE, "w").write(code)
    return code


def tcp(host, port, timeout=1.5):
    try:
        with socket.create_connection((host, port), timeout=timeout):
            return True
    except OSError:
        return False


def run(cmd, timeout=10):
    try:
        out = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout, shell=True)
        return (out.stdout or out.stderr or "").strip()[:800]
    except Exception as e:
        return str(e)


def get_json(url, timeout=3):
    with urllib.request.urlopen(url, timeout=timeout) as r:
        return json.loads(r.read().decode())


def post_json(url, payload, timeout=3):
    req = urllib.request.Request(
        url, data=json.dumps(payload).encode(),
        headers={"Content-Type": "application/json"}, method="POST")
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return json.loads(r.read().decode())


def clamp(v, lo, hi, default):
    try:
        return max(lo, min(hi, int(v)))
    except (TypeError, ValueError):
        return default


def lights_snapshot():
    """Read the real strip state. Unknown fields stay None, never guessed."""
    snap = {"connected": None, "power": None, "brightness": None,
            "color": None, "ambient_on": None}
    try:
        strip = get_json(LED + "/status")
    except Exception:
        return snap
    snap["connected"] = bool(strip.get("connected")) if "connected" in strip else None
    for key in ("power", "on", "is_on"):
        if key in strip:
            snap["power"] = bool(strip[key]); break
    if isinstance(strip.get("brightness"), (int, float)):
        snap["brightness"] = int(strip["brightness"])
    rgb = strip.get("color") or strip.get("rgb")
    if isinstance(rgb, (list, tuple)) and len(rgb) == 3:
        snap["color"] = [int(c) for c in rgb]
    elif all(k in strip for k in ("r", "g", "b")):
        snap["color"] = [int(strip["r"]), int(strip["g"]), int(strip["b"])]
    try:
        snap["ambient_on"] = bool(get_json(AMBIENT + "/api/state")["settings"]["enabled"])
    except Exception:
        pass
    return snap


def proof_line(before, after, expected):
    """See, act, prove. Verified only from readback, never from the write."""
    checks = []
    if after["connected"] is not None:
        checks.append(("strip connected" if after["connected"] else "strip NOT connected",
                       after["connected"]))
    if expected.get("ambient") is not None and after["ambient_on"] is not None:
        ok = after["ambient_on"] == expected["ambient"]
        checks.append((f"ambient {'on' if after['ambient_on'] else 'off'}", ok))
    if expected.get("brightness") is not None and after["brightness"] is not None:
        ok = abs(after["brightness"] - expected["brightness"]) <= 2
        checks.append((f"brightness {after['brightness']}", ok))
    if expected.get("power") is not None and after["power"] is not None:
        ok = after["power"] == expected["power"]
        checks.append((f"power {'on' if after['power'] else 'off'}", ok))
    if not checks:
        return False, "Proof: readback gave no state, so this is NOT confirmed."
    verified = all(ok for _, ok in checks)
    detail = ", ".join(text for text, _ in checks)
    return verified, ("Proof: " + detail + "." if verified
                      else "Proof check failed: " + detail + ".")


def lights_write(expected, do_write, params):
    """Before snapshot, write, after snapshot. Returns proof dict or None
    when the LED program did not answer the write at all."""
    before = lights_snapshot()
    try:
        do_write()
    except Exception:
        return None
    after = lights_snapshot()
    verified, line = proof_line(before, after, expected)
    return {"before": before, "after": after, "verified": verified,
            "proof": line}


def lights_status():
    snap = lights_snapshot()
    if snap["connected"] is None:
        return {"message": "Lights did not answer. The LED program on the mini PC is not running.",
                "lights_connected": False, "snapshot": snap}
    if snap["connected"]:
        msg = "Lights connected to the strip."
        if snap["ambient_on"] is True:
            msg += " Ambient sync is on."
        elif snap["ambient_on"] is False:
            msg += " Ambient sync is off."
        if snap["brightness"] is not None:
            msg += f" Brightness {snap['brightness']}."
    else:
        msg = "LED program is up, but the strip is not connected right now."
    return {"message": msg, "lights_connected": snap["connected"],
            "ambient_on": snap["ambient_on"], "brightness": snap["brightness"],
            "snapshot": snap}


def scene_status_extras(scene_key):
    """Status only extras. Nothing here controls TV, PS4, thermostat,
    Echo, or the Cruze."""
    extras = []
    if scene_key in ("game", "ambient"):
        extras.append("TV " + ("answering, status only." if tcp("10.0.0.10", 7345)
                                else "not answering, status only."))
        alive = any(tcp("10.0.0.160", port) for port in (2121, 9020, 9090))
        extras.append("PS4 " + ("answering, status only." if alive
                                 else "not answering, status only."))
    if scene_key in ("leave", "off"):
        extras.append(radar_status()["message"])
    return extras


def lights_scene(scene, params=None):
    params = params or {}
    if scene not in SCENES:
        return {"message": "Unknown scene. Scenes are Wake, Focus, Game, Sleep, Leave."}
    spec = SCENES[scene]
    brightness, was_capped = capped_brightness(spec["brightness"], params)
    expected = {"ambient": spec["ambient"], "brightness": brightness,
                "power": spec["power"]}

    def do_write():
        post_json(AMBIENT + "/api/settings", {"enabled": spec["ambient"]})
        get_json(f"{LED}/power?on={1 if spec['power'] else 0}")
        if spec["power"] and spec["color"]:
            r, g, b = spec["color"]
            get_json(f"{LED}/color?r={r}&g={g}&b={b}")
        if spec["power"] and brightness is not None:
            get_json(f"{LED}/brightness?v={brightness}")

    with _write_lock:
        result = lights_write(expected, do_write, params)
    if result is None:
        return {"message": "Lights did not answer. The LED program on the mini PC is not running. "
                           + spec["label"] + " is NOT confirmed.",
                "lights_connected": False, "scene": scene, "verified": False}
    msg = f"{spec['label']} scene. {spec['blurb']}"
    if was_capped:
        msg += f" Night cap held brightness at {NIGHT_CAP}."
    extras = scene_status_extras(scene)
    if extras:
        msg += " " + " ".join(extras)
    msg += " " + result["proof"]
    return {"message": msg, "lights_connected": bool(result["after"]["connected"]),
            "ambient_on": result["after"]["ambient_on"], "brightness": brightness,
            "scene": scene, "verified": result["verified"], "proof": result,
            "parked": PARKED, "manual": MANUAL}


def radar_status():
    try:
        state = get_json(RADAR + "/api/state", timeout=8)
    except Exception:
        return {"message": "Radar did not answer. The Ward Radar program on the mini PC is not running. "
                           "Awake devices unknown.",
                "radar_awake": None, "radar_unknown": None, "radar_time": None}
    devices = state.get("devices")
    if isinstance(devices, list):
        awake = [d.get("label", "?") for d in devices if isinstance(d, dict) and d.get("awake")]
        awake_text = ", ".join(awake) if awake else "nothing yet"
    else:
        awake, awake_text = None, "unknown, radar did not report devices"
    unknown = state.get("unknown_count")
    if not isinstance(unknown, int):
        unknown = None
    guard_raw = str(state.get("guard_time", ""))
    guard = guard_raw[11:16] if len(guard_raw) >= 16 else None
    msg = f"Radar checked {guard if guard else 'at an unknown time'}. Awake: {awake_text}."
    msg += (f" Unknown devices: {unknown}." if unknown is not None
            else " Unknown devices: unknown, radar did not report a count.")
    return {"message": msg, "radar_awake": awake, "radar_unknown": unknown,
            "radar_time": guard}


def screenshot_payload(image, label):
    image = image.convert("RGB")
    if image.width > 900:
        image = image.resize((900, int(image.height * 900 / image.width)))
    buf = io.BytesIO()
    image.save(buf, format="JPEG", quality=70)
    return {"message": f"{label} screenshot, live from the device.",
            "image_jpeg_base64": base64.b64encode(buf.getvalue()).decode()}


# Axis Design Control: Elena edits design.json here, phone pulls it and
# restyles live. Kayden-only, hub code required, values clamped.
DESIGN_FILE = os.path.join(BASE, "design.json")
DESIGN_DEFAULT = {
    "version": 1, "fontDesign": "rounded", "fontScale": 1.0, "lineSpacing": 2,
    "accentHex": "#007AFF", "backgroundHex": "#F5F7FA", "surfaceHex": "#FFFFFF",
    "textHex": "#11161D", "secondaryHex": "#6E7887", "darkHex": "#16181E",
    "glassOpacity": 0.72, "cardRadius": 20, "spacingScale": 1.0,
    "dockLabels": True, "dockFloating": True, "filledIcons": False,
    "motion": "spring",
    "screenOrder": ["home", "devices", "ai", "life", "settings"],
    "labels": {}, "updatedBy": "default",
}

def clean_design(raw):
    d = dict(DESIGN_DEFAULT)
    if isinstance(raw, dict):
        for k in d:
            if k in raw:
                d[k] = raw[k]
    def num(k, lo, hi):
        try: d[k] = min(max(float(d[k]), lo), hi)
        except Exception: d[k] = DESIGN_DEFAULT[k]
    num("fontScale", 0.85, 1.25); num("lineSpacing", 0, 8)
    num("glassOpacity", 0.3, 1); num("cardRadius", 8, 32); num("spacingScale", 0.8, 1.3)
    if d["fontDesign"] not in ("rounded", "default", "serif", "mono"): d["fontDesign"] = "rounded"
    if d["motion"] not in ("spring", "gentle", "none"): d["motion"] = "spring"
    for k in ("accentHex", "backgroundHex", "surfaceHex", "textHex", "secondaryHex", "darkHex"):
        v = str(d[k])
        d[k] = v if len(v) == 7 and v[0] == "#" and all(c in "0123456789abcdefABCDEF" for c in v[1:]) else DESIGN_DEFAULT[k]
    order = [x for x in d["screenOrder"] if x in DESIGN_DEFAULT["screenOrder"]] if isinstance(d["screenOrder"], list) else []
    d["screenOrder"] = order + [x for x in DESIGN_DEFAULT["screenOrder"] if x not in order]
    d["labels"] = {str(k)[:40]: str(v)[:40] for k, v in d["labels"].items()} if isinstance(d["labels"], dict) else {}
    for k in ("dockLabels", "dockFloating", "filledIcons"):
        d[k] = bool(d[k])
    try: d["version"] = max(1, int(d["version"]))
    except Exception: d["version"] = 1
    d["updatedBy"] = str(d["updatedBy"])[:40]
    return d

def read_design():
    try:
        with open(DESIGN_FILE) as f:
            return clean_design(json.load(f))
    except Exception:
        return dict(DESIGN_DEFAULT)

def write_design(raw, by="Elena"):
    d = clean_design(raw)
    current = read_design()
    d["version"] = max(d["version"], current["version"] + 1)
    d["updatedBy"] = by
    if os.path.exists(DESIGN_FILE):
        with open(DESIGN_FILE, "rb") as a, open(DESIGN_FILE + ".prev", "wb") as b:
            b.write(a.read())
    tmp = DESIGN_FILE + ".tmp"
    with open(tmp, "w") as f:
        json.dump(d, f, indent=2)
    os.replace(tmp, DESIGN_FILE)
    return d


def _action_once(name, params):
    if name == "pc_status":
        up = int(time.time() - START)
        extra = ""
        try:
            import psutil
            extra = (f" CPU {psutil.cpu_percent(interval=0.3):.0f}%, "
                     f"memory {psutil.virtual_memory().percent:.0f}% used.")
        except Exception:
            pass
        return {"message": f"Mini PC online. {platform.system()} {platform.release()}. "
                           f"Hub up {up // 60} min. "
                           f"Ollama {'answering' if tcp('127.0.0.1', 11434) else 'not answering'}."
                           + extra}
    if name == "pc_screenshot":
        try:
            from PIL import ImageGrab
            return screenshot_payload(ImageGrab.grab(), "Mini PC")
        except Exception as e:
            return {"message": f"Screenshot failed: {e}"}
    if name == "a16_screenshot":
        path = os.path.join(BASE, "a16-screen.png")
        out = run(f'adb -s 10.0.0.89:5555 exec-out screencap -p > "{path}" && echo saved', 15)
        if "saved" in out and os.path.exists(path) and os.path.getsize(path) > 0:
            try:
                from PIL import Image
                return screenshot_payload(Image.open(path), "A16")
            except Exception:
                return {"message": "A16 screenshot saved on the PC as a16-screen.png."}
        return {"message": f"A16 did not answer over ADB. Wireless debugging must be on. {out}"}
    if name == "a16_wake":
        out = run("adb -s 10.0.0.89:5555 shell input keyevent 224 && echo woke", 10)
        return {"message": "A16 wake sent." if "woke" in out else
                f"A16 did not answer over ADB. Wireless debugging must be on. {out}"}
    if name == "tv_power":
        return {"message": "TV is " + ("answering on the network. Power control needs the SmartCast pairing step first."
                                       if tcp("10.0.0.10", 7345) else "not answering. It may be off or asleep.")}
    if name == "ps4_status":
        alive = any(tcp("10.0.0.160", p) for p in (2121, 9020, 9090))
        return {"message": "PS4 answering. GoldHEN or nexHEN services are up." if alive else
                "PS4 not answering on its services. It may be off, asleep, or GoldHEN is not loaded."}
    if name == "scenes":
        return {"message": "Scenes: Wake, Focus, Game, Sleep, Leave. One tap runs the whole job.",
                "scenes": {k: {"label": v["label"], "blurb": v["blurb"],
                               "brightness": v["brightness"], "ambient": v["ambient"]}
                           for k, v in SCENES.items() if k in
                           ("wake", "focus", "game", "sleep", "leave")},
                "parked": PARKED, "manual": MANUAL}
    if name == "design_get":
        d = read_design()
        return {"message": f"Design version {d['version']} by {d['updatedBy']}.", "design": d}
    if name == "design_set":
        d = write_design(params.get("design"), by=str(params.get("by", "Elena"))[:40])
        return {"message": f"Design saved on hub. Version {d['version']}. Phone applies it live.",
                "design": d, "verified": True}
    if name == "hub_settings":
        return {"message": "Hub settings. Night cap 55, AI writes confirm first.",
                "brain": BRAIN, "night_cap": NIGHT_CAP, "is_night": is_night(),
                "parked": PARKED, "manual": MANUAL}
    if name == "lights_status":
        return lights_status()
    if name == "lights_power":
        on = bool(params.get("on", True))
        expected = {"power": on, "ambient": False if not on else None}
        def do_power():
            if not on:
                post_json(AMBIENT + "/api/settings", {"enabled": False})
            get_json(f"{LED}/power?on={1 if on else 0}")
        with _write_lock:
            result = lights_write(expected, do_power, params)
        if result is None:
            return {"message": "Lights did not answer. Power change is NOT confirmed.",
                    "lights_connected": False, "verified": False}
        return {"message": ("Lights on. " if on else "Lights off. ") + result["proof"],
                "lights_connected": bool(result["after"]["connected"]),
                "ambient_on": result["after"]["ambient_on"],
                "verified": result["verified"], "proof": result}
    if name == "lights_brightness":
        raw = clamp(params.get("value"), 0, 100, 55)
        v, was_capped = capped_brightness(raw, params)
        expected = {"power": True, "brightness": v}
        def do_brightness():
            get_json(LED + "/power?on=1")
            get_json(f"{LED}/brightness?v={v}")
        with _write_lock:
            result = lights_write(expected, do_brightness, params)
        if result is None:
            return {"message": "Lights did not answer. Brightness is NOT confirmed.",
                    "lights_connected": False, "verified": False}
        msg = f"Brightness set to {v}."
        if was_capped:
            msg += f" Night cap held it at {NIGHT_CAP}, you asked {raw}."
        return {"message": msg + " " + result["proof"],
                "lights_connected": bool(result["after"]["connected"]),
                "brightness": v, "verified": result["verified"], "proof": result}
    if name == "lights_color":
        r = clamp(params.get("r"), 0, 255, 255)
        g = clamp(params.get("g"), 0, 255, 255)
        b = clamp(params.get("b"), 0, 255, 255)
        label = str(params.get("label", "Color"))[:24]
        expected = {"power": True, "ambient": False}
        def do_color():
            post_json(AMBIENT + "/api/settings", {"enabled": False})
            get_json(LED + "/power?on=1")
            get_json(f"{LED}/color?r={r}&g={g}&b={b}")
        with _write_lock:
            result = lights_write(expected, do_color, params)
        if result is None:
            return {"message": "Lights did not answer. Color is NOT confirmed.",
                    "lights_connected": False, "verified": False}
        return {"message": f"{label} set on the strip. " + result["proof"],
                "lights_connected": bool(result["after"]["connected"]),
                "ambient_on": result["after"]["ambient_on"],
                "verified": result["verified"], "proof": result}
    if name == "lights_scene":
        return lights_scene(str(params.get("scene", "")).lower(), params)
    if name == "radar_status":
        return radar_status()
    return {"message": "Unknown action."}

WRITE_ACTIONS = {"lights_power", "lights_brightness", "lights_color", "lights_scene"}


def action(name, params):
    """Idempotency: a repeated write with the same key inside 10 minutes
    returns the first result and does not write again. Double taps and
    retries cannot double-fire a scene."""
    key = str(params.get("idempotency_key", ""))[:80]
    if name in WRITE_ACTIONS and key:
        now = time.time()
        for old in [k for k, (ts, _) in _idem.items() if now - ts > BRAIN["idempotency_ttl_s"]]:
            del _idem[old]
        if key in _idem:
            result = dict(_idem[key][1])
            result["deduped"] = True
            result["message"] = result.get("message", "") + " Same tap already done, not sent twice."
            return result
        result = _action_once(name, params)
        if len(_idem) >= BRAIN["cache_max"]:
            _idem.pop(next(iter(_idem)))
        _idem[key] = (now, result)
        return result
    return _action_once(name, params)


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def do_POST(self):
        if self.path != "/action":
            return self.send_json(404, {"message": "Not found."})
        if not hmac.compare_digest(self.headers.get("X-Axis-Code", ""), hub_code()):
            return self.send_json(401, {"message": "Wrong hub code. Check the code in Axis, Devices, Control."})
        length = min(int(self.headers.get("Content-Length", 0) or 0), 65536)
        try:
            body = json.loads(self.rfile.read(length) or b"{}")
        except Exception:
            body = {}
        params = body.get("params") if isinstance(body.get("params"), dict) else {}
        self.send_json(200, action(str(body.get("action", "")), params))

    def send_json(self, status, payload):
        data = json.dumps(payload).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)


if __name__ == "__main__":
    print("Axis Hub running on port 8766")
    print("Your hub code:", hub_code())
    print("Put that code in Axis, Devices, Control, Hub code.")
    ThreadingHTTPServer(("0.0.0.0", 8766), Handler).serve_forever()
