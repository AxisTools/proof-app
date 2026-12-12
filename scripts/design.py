#!/usr/bin/env python3
"""Elena's Axis Design Control. Edit Kayden's iPhone app design live,
no rebuild. Talks to the hub on his mini PC only.

  design.py get
  design.py set fontDesign=serif accentHex=#A00200 dockLabels=false
  design.py set screenOrder=home,ai,devices,life,settings
  design.py label home="Right Now" devices="Control"
  design.py preset clean-ice|pure-black|warm
Env: AXIS_HUB=http://10.0.0.65:8766  AXIS_CODE=<hub code>
"""
import json
import os
import sys
import urllib.request

HUB = os.environ.get("AXIS_HUB", "http://10.0.0.65:8766")
CODE = os.environ.get("AXIS_CODE", "")

PRESETS = {
    "clean-ice": {"backgroundHex": "#F5F7FA", "surfaceHex": "#FFFFFF",
                  "textHex": "#11161D", "secondaryHex": "#6E7887", "accentHex": "#007AFF"},
    "pure-black": {"backgroundHex": "#000000", "surfaceHex": "#151B26",
                   "textHex": "#F5F7FA", "secondaryHex": "#9AA7B8", "accentHex": "#007AFF"},
    "warm": {"backgroundHex": "#F7F3EC", "surfaceHex": "#FFFFFF",
             "textHex": "#1C1917", "secondaryHex": "#78716C", "accentHex": "#007AFF"},
}


def call(action, params=None):
    req = urllib.request.Request(
        HUB + "/action",
        data=json.dumps({"action": action, "params": params or {}}).encode(),
        headers={"Content-Type": "application/json", "X-Axis-Code": CODE})
    with urllib.request.urlopen(req, timeout=8) as r:
        return json.load(r)


def coerce(v):
    if v.lower() in ("true", "false"):
        return v.lower() == "true"
    try:
        return int(v)
    except ValueError:
        pass
    try:
        return float(v)
    except ValueError:
        return v


def main(argv):
    if not argv or argv[0] == "get":
        print(json.dumps(call("design_get")["design"], indent=2))
        return
    design = call("design_get")["design"]
    if argv[0] == "preset":
        design.update(PRESETS[argv[1]])
    elif argv[0] == "label":
        for pair in argv[1:]:
            k, v = pair.split("=", 1)
            design.setdefault("labels", {})[k] = v
    elif argv[0] == "set":
        for pair in argv[1:]:
            k, v = pair.split("=", 1)
            design[k] = v.split(",") if k == "screenOrder" else coerce(v)
    else:
        sys.exit(__doc__)
    result = call("design_set", {"design": design, "by": "Elena"})
    print(result["message"])
    print(json.dumps(result["design"], indent=2))


if __name__ == "__main__":
    main(sys.argv[1:])
