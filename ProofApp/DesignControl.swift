import SwiftUI
import Observation

// Axis Design Control: Kayden's iPhone only.
// One config drives layout, fonts, labels, color, glass, spacing, dock,
// screen order, icons, and motion. Elena edits it through the hub
// (design_get / design_set) with no rebuild; Kayden edits it live in
// Settings > Design. Saved on phone, restored on launch, versioned.
struct AxisDesign: Codable, Equatable {
    var version: Int = 1
    var fontDesign: String = "rounded"      // rounded | default | serif | mono
    var fontScale: Double = 1.0             // 0.85 ... 1.25
    var lineSpacing: Double = 2             // 0 ... 8
    var accentHex: String = "#007AFF"
    var backgroundHex: String = "#F5F7FA"
    var surfaceHex: String = "#FFFFFF"
    var textHex: String = "#11161D"
    var secondaryHex: String = "#6E7887"
    var darkHex: String = "#16181E"
    var glassOpacity: Double = 0.72         // 0.3 ... 1
    var cardRadius: Double = 20             // 8 ... 32
    var spacingScale: Double = 1.0          // 0.8 ... 1.3
    var dockLabels: Bool = true
    var dockFloating: Bool = true
    var filledIcons: Bool = false
    var motion: String = "spring"           // spring | gentle | none
    var screenOrder: [String] = ["ai", "life", "settings"]
    var labels: [String: String] = [:]      // key -> shown label, Title Case enforced
    var updatedBy: String = "default"

    // Dock only AI, Life, Settings. Devices lives inside Settings,
    // Money lives inside Life. No Earn label, no Home, no Devices tab.
    static let screens = ["ai", "life", "settings"]
    static let screenNames = ["ai": "AI", "life": "Life", "settings": "Settings"]
    static let screenIcons = ["ai": "sparkles", "life": "heart", "settings": "gearshape"]

    mutating func clamp() {
        fontScale = min(max(fontScale, 0.85), 1.25)
        lineSpacing = min(max(lineSpacing, 0), 8)
        glassOpacity = min(max(glassOpacity, 0.3), 1)
        cardRadius = min(max(cardRadius, 8), 32)
        spacingScale = min(max(spacingScale, 0.8), 1.3)
        if !["rounded", "default", "serif", "mono"].contains(fontDesign) { fontDesign = "rounded" }
        if !["spring", "gentle", "none"].contains(motion) { motion = "spring" }
        var seen = Set<String>()
        screenOrder = screenOrder.filter { Self.screens.contains($0) && seen.insert($0).inserted }
        for s in Self.screens where !screenOrder.contains(s) {
            screenOrder.append(s)
        }
        // Keep the agreed order no matter what an old hub config says.
        screenOrder = Self.screens.filter { screenOrder.contains($0) }
        labels = labels.mapValues { AxisDesign.titleCase($0) }
    }

    static func titleCase(_ s: String) -> String {
        s.split(separator: " ").map { w in
            let lower = w.lowercased()
            if ["ai", "pc", "tv", "ps4", "a16", "obd"].contains(lower) { return lower.uppercased() }
            return lower.prefix(1).uppercased() + lower.dropFirst()
        }.joined(separator: " ")
    }

    func label(_ key: String, fallback: String) -> String {
        AxisDesign.titleCase(labels[key] ?? fallback)
    }

    var isDark: Bool {
        let c = AxisDesign.rgb(backgroundHex)
        return (0.299 * c.0 + 0.587 * c.1 + 0.114 * c.2) < 0.45
    }

    static func rgb(_ hex: String) -> (Double, Double, Double) {
        var h = hex.trimmingCharacters(in: .whitespaces)
        if h.hasPrefix("#") { h.removeFirst() }
        guard h.count == 6, let v = UInt64(h, radix: 16) else { return (0, 0.48, 1) }
        return (Double((v >> 16) & 255) / 255, Double((v >> 8) & 255) / 255, Double(v & 255) / 255)
    }

    func color(_ hex: String) -> Color {
        let c = AxisDesign.rgb(hex)
        return Color(red: c.0, green: c.1, blue: c.2)
    }

    var design: Font.Design {
        switch fontDesign {
        case "serif": return .serif
        case "mono": return .monospaced
        case "default": return .default
        default: return .rounded
        }
    }

    func font(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size * fontScale, weight: weight, design: design)
    }

    var animation: Animation? {
        switch motion {
        case "none": return nil
        case "gentle": return .easeInOut(duration: 0.3)
        default: return .spring(response: 0.35, dampingFraction: 0.86)
        }
    }
}

@Observable
final class DesignStore {
    static let shared = DesignStore()
    var config: AxisDesign {
        didSet { save() }
    }
    var status: String = "Design Loaded From Phone"

    init() {
        if let data = UserDefaults.standard.data(forKey: "axisDesignJSON"),
           var saved = try? JSONDecoder().decode(AxisDesign.self, from: data) {
            saved.clamp()
            config = saved
        } else {
            config = AxisDesign()
        }
        if !UserDefaults.standard.bool(forKey: "axisGeminiV1") {
            // Gemini + Elena build: Black Night palette, radius 14,
            // dock AI/Life/Settings. Kayden can flip to Clean Ice in
            // Life > Edit > Mode. Hub sync stays live after this.
            UserDefaults.standard.set(true, forKey: "axisGeminiV1")
            var next = config
            next.backgroundHex = "#000000"; next.surfaceHex = "#111419"
            next.textHex = "#F5F7FA"; next.secondaryHex = "#A8B3C2"
            next.accentHex = "#F43F5E"; next.cardRadius = 14
            next.screenOrder = ["ai", "life", "settings"]
            next.labels = next.labels.filter { ["ai", "life", "settings"].contains($0.key) }
            next.version += 1
            next.updatedBy = "Gemini + Elena"
            next.clamp()
            config = next
            save()
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(config) {
            UserDefaults.standard.set(data, forKey: "axisDesignJSON")
        }
    }

    func index(forKey key: String) -> Int {
        config.screenOrder.firstIndex(of: key) ?? 0
    }

    func update(_ change: (inout AxisDesign) -> Void, by: String = "Kayden") {
        var next = config
        change(&next)
        next.version += 1
        next.updatedBy = by
        next.clamp()
        config = next
        status = "Design Saved · Version \(next.version)"
    }

    func reset() {
        var fresh = AxisDesign()
        fresh.version = config.version + 1
        fresh.updatedBy = "Kayden"
        config = fresh
        status = "Design Reset · Clean Ice"
    }

    // Hub sync: Elena writes design.json on the mini PC through the hub,
    // the phone pulls it here and applies live. No rebuild, no reinstall.
    func pullFromHub(pcAddress: String, hubCode: String) {
        hubCall(pcAddress: pcAddress, hubCode: hubCode, action: "design_get", params: [:]) { [weak self] json in
            guard let self else { return }
            guard let raw = json?["design"] as? [String: Any],
                  let data = try? JSONSerialization.data(withJSONObject: raw),
                  var remote = try? JSONDecoder().decode(AxisDesign.self, from: data) else {
                self.status = "Design Pull Failed · Hub Did Not Answer"
                return
            }
            remote.clamp()
            if remote.version > self.config.version {
                self.config = remote
                self.status = "Design Applied From Hub · Version \(remote.version)"
            } else {
                self.status = "Design Current · Version \(self.config.version)"
            }
        }
    }

    func pushToHub(pcAddress: String, hubCode: String) {
        guard let data = try? JSONEncoder().encode(config),
              let raw = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
        hubCall(pcAddress: pcAddress, hubCode: hubCode, action: "design_set",
                params: ["design": raw]) { [weak self] json in
            self?.status = (json?["message"] as? String) ?? "Design Push Failed"
        }
    }

    private func hubCall(pcAddress: String, hubCode: String, action: String,
                         params: [String: Any], done: @escaping ([String: Any]?) -> Void) {
        guard let url = URL(string: "http://\(pcAddress):8766/action") else { done(nil); return }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 8
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if !hubCode.isEmpty { request.setValue(hubCode, forHTTPHeaderField: "X-Axis-Code") }
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["action": action, "params": params])
        URLSession.shared.dataTask(with: request) { data, _, error in
            let json = (error == nil && data != nil)
                ? (try? JSONSerialization.jsonObject(with: data!)) as? [String: Any] : nil
            DispatchQueue.main.async { done(json) }
        }.resume()
    }
}

// Every explicit font in the app routes through here, so one config
// change restyles all screens live.
enum DesignFont {
    static func f(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        DesignStore.shared.config.font(size, weight)
    }
}
