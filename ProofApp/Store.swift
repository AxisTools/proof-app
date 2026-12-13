import SwiftUI
import UIKit
import Observation
import Network

struct DeviceItem: Identifiable {
    var id: String { name }
    var name: String
    var icon: String
    var detail: String
    var host: String?
    var port: UInt16?
}

// Ascend v10: five scenes, one tap, whole job. The hub owns the real
// definitions (action "scenes"); this list mirrors names and icons only,
// so Home, Devices, and AI can never drift into separate scene defs.
struct AxisScene: Identifiable {
    var id: String { key }
    let key: String
    let label: String
    let icon: String
    let blurb: String
    static let all: [AxisScene] = [
        AxisScene(key: "wake", label: "Wake", icon: "sunrise", blurb: "Warm 70"),
        AxisScene(key: "focus", label: "Focus", icon: "lamp.desk", blurb: "Clean 80"),
        AxisScene(key: "game", label: "Game", icon: "gamecontroller", blurb: "Ambient TV"),
        AxisScene(key: "sleep", label: "Sleep", icon: "moon", blurb: "Soft 15"),
        AxisScene(key: "leave", label: "Leave", icon: "door.left.hand.open", blurb: "Off + radar"),
    ]
    static func named(_ text: String) -> AxisScene? {
        let lower = text.lowercased()
        if lower.contains("wake") || lower.contains("morning") || lower.contains("calm") { return all[0] }
        if lower.contains("focus") || lower.contains("work") { return all[1] }
        if lower.contains("game") || lower.contains("ambient") || lower.contains("gaming") { return all[2] }
        if lower.contains("sleep") || lower.contains("night") || lower.contains("bed") { return all[3] }
        if lower.contains("leave") || lower.contains("leaving") || lower.contains("lights off") { return all[4] }
        return nil
    }
}

enum CheckState: Equatable {
    case unknown
    case checking
    case online
    case offline
    var label: String {
        switch self {
        case .unknown: return "Not checked"
        case .checking: return "Checking"
        case .online: return "Online"
        case .offline: return "No answer"
        }
    }
    var color: Color {
        switch self {
        case .online: return Color(red: 0.18, green: 0.45, blue: 0.28)
        case .checking: return AxisTokens.terracotta
        case .offline: return Color(red: 142/255, green: 142/255, blue: 147/255)
        case .unknown: return .gray
        }
    }
}

@Observable
final class PanelStore {
    var pcAddress: String { didSet { save("pcAddress", pcAddress) } }
    var tvAddress: String { didSet { save("tvAddress", tvAddress) } }
    var a16Address: String { didSet { save("a16Address", a16Address) } }
    var ps4Address: String { didSet { save("ps4Address", ps4Address) } }
    var ollamaModel: String { didSet { save("ollamaModel", ollamaModel) } }
    var nextMove: String { didSet { save("nextMove", nextMove) } }
    var moneyNote: String { didSet { save("moneyNote", moneyNote) } }
    var cruzeNote: String { didSet { save("cruzeNote", cruzeNote) } }
    var pushupsToday: Int { didSet { UserDefaults.standard.set(pushupsToday, forKey: "pushupsToday") } }
    var pushupGoal: Int { didSet { UserDefaults.standard.set(pushupGoal, forKey: "pushupGoal") } }
    var checks: [String: CheckState] = [:]
    var lastChecked: Date?
    var hubCode: String { didSet { save("hubCode", hubCode) } }
    var hubResult: String = "Not checked yet"
    var hubBusy = false
    var hubOnline: Bool? = nil
    var hubImageData: Data? = nil
    var lightsMessage: String = "Tap to check the strip."
    var radarMessage: String = "Tap to check who is awake."
    var lightsConnected: Bool? = nil
    var ambientOn: Bool? = nil
    var availableModels: [String] = []
    var activity: [String] = UserDefaults.standard.stringArray(forKey: "axisActivity") ?? []
    var lastHubAt: Date?
    var hubLatencyMs: Int?
    var hubReason: String = "Not checked yet"
    // Safety card state, saved on phone, enforced again in the hub.
    var nightCapOn: Bool { didSet { UserDefaults.standard.set(nightCapOn, forKey: "nightCapOn") } }
    var confirmAIWrites: Bool { didSet { UserDefaults.standard.set(confirmAIWrites, forKey: "confirmAIWrites") } }
    var restoreRedAfterTest: Bool { didSet { UserDefaults.standard.set(restoreRedAfterTest, forKey: "restoreRedAfterTest") } }
    var activeScene: String = ""
    var sceneProof: String = "Tap a scene. Proof shows here after the hub checks the strip."
    var sceneBusy = false

    var updatedText: String {
        guard let lastChecked else { return "Not checked yet" }
        let f = DateFormatter(); f.dateFormat = "h:mm:ss a"
        return "Updated " + f.string(from: lastChecked)
    }

    func logActivity(_ text: String) {
        let f = DateFormatter(); f.dateFormat = "h:mm a"
        activity.insert(f.string(from: Date()) + "  " + text, at: 0)
        activity = Array(activity.prefix(8))
        UserDefaults.standard.set(activity, forKey: "axisActivity")
    }

    init() {
        let d = UserDefaults.standard
        pcAddress = Self.saved(d, "pcAddress", "10.0.0.65")
        tvAddress = Self.saved(d, "tvAddress", "10.0.0.10")
        a16Address = Self.saved(d, "a16Address", "10.0.0.89")
        ps4Address = Self.saved(d, "ps4Address", "10.0.0.160")
        ollamaModel = d.string(forKey: "ollamaModel") ?? "axis-elena"
        nextMove = d.string(forKey: "nextMove") ?? "Tap to set your next move"
        moneyNote = d.string(forKey: "moneyNote") ?? ""
        cruzeNote = d.string(forKey: "cruzeNote") ?? ""
        pushupsToday = d.integer(forKey: "pushupsToday")
        pushupGoal = d.object(forKey: "pushupGoal") as? Int ?? 50
        hubCode = d.string(forKey: "hubCode") ?? ""
        nightCapOn = d.object(forKey: "nightCapOn") as? Bool ?? true
        confirmAIWrites = d.object(forKey: "confirmAIWrites") as? Bool ?? true
        restoreRedAfterTest = d.object(forKey: "restoreRedAfterTest") as? Bool ?? true
        // Instant open: last known status shows immediately, fresh checks run behind it.
        if let saved = d.dictionary(forKey: "cachedChecks") as? [String: String] {
            for (name, raw) in saved {
                checks[name] = raw == "online" ? .online : .offline
            }
        }
        rollPushupDay()
    }

    // A saved empty address must never hide a device forever.
    private static func saved(_ d: UserDefaults, _ key: String, _ fallback: String) -> String {
        let value = d.string(forKey: key) ?? ""
        return value.isEmpty ? fallback : value
    }

    private func save(_ key: String, _ value: String) {
        UserDefaults.standard.set(value, forKey: key)
    }

    var devices: [DeviceItem] {
        [
            DeviceItem(name: "Mini PC", icon: "desktopcomputer", detail: "WacOS, Relay, Ollama", host: pcAddress, port: 11434),
            DeviceItem(name: "A16", icon: "cpu", detail: a16Address.isEmpty ? "Kayden Home, add address in Devices" : "Kayden Home", host: a16Address.isEmpty ? nil : a16Address, port: 5555),
            DeviceItem(name: "iPhone", icon: "iphone", detail: batteryText, host: nil, port: nil),
            DeviceItem(name: "PS4", icon: "gamecontroller", detail: ps4Address.isEmpty ? "nexHEN, add address in Devices" : "nexHEN", host: ps4Address.isEmpty ? nil : ps4Address, port: 2121),
            DeviceItem(name: "TV", icon: "tv", detail: "CleanFrame", host: tvAddress, port: 80),
            DeviceItem(name: "Network", icon: "wifi", detail: "Ward HQ", host: "10.0.0.1", port: 80),
        ]
    }

    var batteryText: String {
        UIDevice.current.isBatteryMonitoringEnabled = true
        let level = UIDevice.current.batteryLevel
        if level < 0 { return "This phone" }
        let pct = Int(level * 100)
        let charging = UIDevice.current.batteryState == .charging || UIDevice.current.batteryState == .full
        return charging ? "Charging \(pct)%" : "Battery \(pct)%"
    }

    func state(for device: DeviceItem) -> CheckState {
        if device.name == "iPhone" { return .online }
        return checks[device.name] ?? .unknown
    }

    // Real connection check: try every port the device actually listens on.
    // Online if any one answers. One closed port never means the device is off.
    func ports(for device: DeviceItem) -> [UInt16] {
        switch device.name {
        case "Mini PC": return [11434, 445, 3389]
        case "A16": return [5555, 8022]
        case "PS4": return [2121, 9020, 9090]
        case "TV": return [7345, 8008, 80, 443]
        case "Network": return [80, 443]
        default: return device.port.map { [$0] } ?? []
        }
    }

    func check(_ device: DeviceItem) {
        let host = device.name == "Network" ? "10.0.0.1" : device.host
        guard let host, !host.isEmpty else {
            checks[device.name] = .unknown
            return
        }
        checks[device.name] = .checking
        let ports = ports(for: device)
        var remaining = ports.count
        var finished = false
        let finish: (CheckState) -> Void = { [weak self] state in
            guard !finished else { return }
            finished = true
            DispatchQueue.main.async {
                self?.checks[device.name] = state
                self?.lastChecked = Date()
                var saved = UserDefaults.standard.dictionary(forKey: "cachedChecks") as? [String: String] ?? [:]
                saved[device.name] = state == .online ? "online" : "offline"
                UserDefaults.standard.set(saved, forKey: "cachedChecks")
            }
        }
        for port in ports {
            guard let nwPort = NWEndpoint.Port(rawValue: port) else { continue }
            let connection = NWConnection(host: NWEndpoint.Host(host), port: nwPort, using: .tcp)
            var settled = false
            connection.stateUpdateHandler = { state in
                guard !settled else { return }
                switch state {
                case .ready:
                    settled = true
                    finish(.online)
                    connection.cancel()
                case .failed, .cancelled:
                    settled = true
                    remaining -= 1
                    if remaining <= 0 { finish(.offline) }
                default:
                    break
                }
            }
            connection.start(queue: .global(qos: .utility))
            DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 1.5) {
                guard !settled else { return }
                settled = true
                remaining -= 1
                if remaining <= 0 { finish(.offline) }
                connection.cancel()
            }
        }
    }

    func checkAll() {
        lastChecked = Date()
        for device in devices { check(device) }
        rollPushupDay()
        fetchModels()
        if !hubCode.isEmpty {
            hubAction("pc_status", label: "PC status")
            hubAction("lights_status", label: "Lights")
            hubAction("radar_status", label: "Radar")
        }
    }

    func fetchModels() {
        guard let url = URL(string: "http://\(pcAddress):11434/api/tags") else { return }
        var request = URLRequest(url: url)
        request.timeoutInterval = 5
        URLSession.shared.dataTask(with: request) { [weak self] data, _, error in
            guard error == nil, let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let models = json["models"] as? [[String: Any]] else { return }
            let names = models.compactMap { $0["name"] as? String }
                .sorted { ($0 == "axis-brain" ? 0 : 1, $0) < ($1 == "axis-brain" ? 0 : 1, $1) }
            DispatchQueue.main.async { self?.availableModels = names }
        }.resume()
    }

    func rollPushupDay() {
        let d = UserDefaults.standard
        let today = Self.dayKey()
        let savedDay = d.string(forKey: "pushupsDay") ?? ""
        if savedDay != today {
            if !savedDay.isEmpty {
                var history = d.dictionary(forKey: "pushupHistory") as? [String: Int] ?? [:]
                history[savedDay] = pushupsToday
                d.set(history, forKey: "pushupHistory")
            }
            d.set(today, forKey: "pushupsDay")
            pushupsToday = 0
        }
    }

    var pushupHistory: [(String, Int)] {
        let history = UserDefaults.standard.dictionary(forKey: "pushupHistory") as? [String: Int] ?? [:]
        return history.sorted { $0.key > $1.key }.prefix(7).map { ($0.key, $0.value) }
    }

    static func dayKey() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }
}

extension PanelStore {
    // Direct input and output: Axis sends one safe action to the hub on the
    // mini PC. The hub does the work on the real device and answers with
    // what happened, plus live fields (lights, radar, screenshot image).
    func hubAction(_ action: String, label: String, params: [String: Any] = [:], completion: ((String, Bool) -> Void)? = nil) {
        let started = Date()
        hubBusy = true
        if action.hasPrefix("lights") { lightsMessage = "Sending: \(label)..." }
        if action.hasPrefix("radar") { radarMessage = "Checking radar..." }
        hubResult = "Sending: \(label)..."
        guard let url = URL(string: "http://\(pcAddress):8766/action") else {
            hubBusy = false
            hubOnline = false
            hubResult = "Bad PC address. Fix it in Devices."
            return
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 15
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if !hubCode.isEmpty { request.setValue(hubCode, forHTTPHeaderField: "X-Axis-Code") }
        var sentParams = params
        // One tap, one key. A double tap or retry inside 10 minutes
        // returns the first hub result instead of writing twice.
        if action.hasPrefix("lights") && sentParams["idempotency_key"] == nil {
            sentParams["idempotency_key"] = UUID().uuidString
        }
        request.httpBody = try? JSONSerialization.data(
            withJSONObject: ["action": action, "params": sentParams])
        URLSession.shared.dataTask(with: request) { [weak self] data, _, error in
            DispatchQueue.main.async {
                guard let self else { return }
                self.hubBusy = false
                if error != nil {
                    self.hubOnline = false
                    self.hubLatencyMs = nil
                    self.hubReason = self.hubCode.isEmpty ? "No hub code" : "Unreachable"
                    self.hubResult = "Hub did not answer at \(self.pcAddress):8766. Check the mini PC is on and on the same Wi-Fi. Nothing is confirmed."
                    if action.hasPrefix("lights") { self.lightsMessage = self.hubResult }
                    if action.hasPrefix("radar") { self.radarMessage = self.hubResult }
                    completion?(self.hubResult, false)
                    return
                }
                guard let data,
                      let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                      let message = json["message"] as? String else {
                    // No readable proof means not confirmed. Never say sent.
                    self.hubResult = "Hub answered with no proof. \(label) is NOT confirmed."
                    completion?(self.hubResult, false)
                    return
                }
                self.hubOnline = !message.hasPrefix("Wrong hub code")
                self.hubLatencyMs = Int(Date().timeIntervalSince(started) * 1000)
                self.hubReason = message.hasPrefix("Wrong hub code") ? "Wrong hub code" : "Connected"
                self.lastHubAt = Date()
                self.lastChecked = Date()
                if action != "pc_status" || self.activity.first?.contains("Mini PC") != true {
                    self.logActivity(message)
                }
                self.hubResult = message
                if action.hasPrefix("lights") {
                    self.lightsMessage = message
                    if let connected = json["lights_connected"] as? Bool {
                        self.lightsConnected = connected
                    }
                    if let ambient = json["ambient_on"] as? Bool {
                        self.ambientOn = ambient
                    }
                }
                if action.hasPrefix("radar") { self.radarMessage = message }
                let verified = json["verified"] as? Bool ?? false
                if let scene = json["scene"] as? String {
                    self.sceneProof = message
                    if verified { self.activeScene = scene }
                }
                completion?(message, verified)
                if let encoded = json["image_jpeg_base64"] as? String,
                   let imageData = Data(base64Encoded: encoded) {
                    self.hubImageData = imageData
                }
                Haptics.success()
            }
        }.resume()
    }

    // One tap, whole job. The scene only shows active after the hub
    // readback proof comes back verified.
    func runScene(_ scene: AxisScene, completion: ((String, Bool) -> Void)? = nil) {
        sceneBusy = true
        sceneProof = "Running \(scene.label). Waiting for hub proof..."
        hubAction("lights_scene", label: scene.label,
                  params: ["scene": scene.key]) { [weak self] message, verified in
            self?.sceneBusy = false
            self?.sceneProof = message
            if verified {
                UserDefaults.standard.set(scene.label, forKey: "lightsPreset")
                UserDefaults.standard.set(scene.key != "leave", forKey: "lightsOn")
            }
            completion?(message, verified)
        }
    }
}
