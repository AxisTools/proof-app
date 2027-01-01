import SwiftUI
import CoreLocation

enum UnitClass: String, Codable, CaseIterable, Identifiable {
    case glitch, signal, apex, surge
    var id: String { rawValue }
    var label: String { rawValue.uppercased() }
    var color: Color {
        switch self {
        case .glitch: return Color(red: 0, green: 0.898, blue: 1)        // #00E5FF
        case .signal: return .white                                       // #FFFFFF
        case .apex:   return Color(red: 1, green: 0.18, blue: 0.298)      // #FF2E4C
        case .surge:  return Color(red: 0, green: 0.902, blue: 0.463)     // #00E676
        }
    }
    var symbol: String {
        switch self {
        case .glitch: return "cube.transparent"
        case .signal: return "diamond"
        case .apex:   return "eye.trianglebadge.exclamationmark"
        case .surge:  return "circle.hexagongrid"
        }
    }
    var xpReward: Int { switch self { case .glitch: 50; case .signal: 80; case .surge: 120; case .apex: 200 } }
    var threat: String { switch self { case .glitch: "MED"; case .signal: "LOW"; case .surge: "HIGH"; case .apex: "EXTREME" } }
}

struct RogueUnit: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let unitClass: UnitClass
    let rarity: String
    var lore: String = ""
    var ability: String = ""
    var imageName: String { id.lowercased().replacingOccurrences(of: "-", with: "_") }
    var threatLevel: String { unitClass.threat }
    var displayLore: String { lore.isEmpty ? Catalog.loreFallback[id] ?? "A rogue unit of unknown origin, first logged near your home base." : lore }
    var displayAbility: String { ability.isEmpty ? Catalog.abilityFallback[id] ?? "Unknown Protocol" : ability }
}

enum Catalog {
    static let all: [RogueUnit] = [
        .init(id: "ERR-04", name: "SPECTER", unitClass: .glitch, rarity: "Rare"),
        .init(id: "NULL-9", name: "OVERSEER", unitClass: .apex, rarity: "Legendary"),
        .init(id: "SYNC-02", name: "PRISM", unitClass: .signal, rarity: "Rare"),
        .init(id: "VEX-01", name: "SURGECORE", unitClass: .surge, rarity: "Epic"),
        .init(id: "AXIS-05", name: "WARDEN", unitClass: .signal, rarity: "Epic"),
        .init(id: "VOID-06", name: "HOLLOW", unitClass: .apex, rarity: "Epic"),
        .init(id: "ERR-01", name: "DRIFTER", unitClass: .apex, rarity: "Rare"),
        .init(id: "ERR-07", name: "ECHO", unitClass: .signal, rarity: "Common"),
        .init(id: "GLT-03", name: "STATIC", unitClass: .glitch, rarity: "Common"),
        .init(id: "GLT-08", name: "MIRAGE", unitClass: .glitch, rarity: "Epic"),
        .init(id: "SGN-10", name: "BEACON", unitClass: .signal, rarity: "Common"),
        .init(id: "APX-11", name: "REAPER", unitClass: .apex, rarity: "Legendary", lore: "It harvests abandoned processes and wears their permissions like armor.", ability: "Process Harvest"),
        .init(id: "ERR-12", name: "PHANTOM", unitClass: .glitch, rarity: "Epic", lore: "It only appears in reflections and camera feeds, never to the naked eye.", ability: "Mirror Step"),
        .init(id: "NULL-13", name: "SOVEREIGN", unitClass: .apex, rarity: "Legendary", lore: "A command process that crowned itself ruler of every dead network it touches.", ability: "Total Override"),
        .init(id: "SYNC-14", name: "HALO", unitClass: .signal, rarity: "Epic", lore: "A ring of clean signal that quiets interference wherever it drifts.", ability: "Clean Channel"),
        .init(id: "VEX-15", name: "OVERDRIVE", unitClass: .surge, rarity: "Epic", lore: "Runs every system it inhabits at double speed until something burns.", ability: "Redline"),
        .init(id: "AXIS-16", name: "SENTINEL", unitClass: .signal, rarity: "Rare", lore: "An old guardian routine still watching a perimeter nobody remembers.", ability: "Perimeter Watch"),
        .init(id: "VOID-17", name: "ABYSS", unitClass: .apex, rarity: "Legendary", lore: "Signals go in. Nothing comes back out, not even static.", ability: "Event Horizon"),
        .init(id: "GLT-18", name: "FRACTURE", unitClass: .glitch, rarity: "Rare", lore: "One unit split across a dozen broken frames, arguing with itself.", ability: "Split Frame"),
        .init(id: "SGN-19", name: "ORACLE", unitClass: .signal, rarity: "Epic", lore: "It answers questions in packet headers, always three seconds early.", ability: "Early Answer"),
        .init(id: "APX-20", name: "TYRANT", unitClass: .apex, rarity: "Epic", lore: "Seizes every speaker and screen in range and makes them agree with it.", ability: "Forced Consensus"),
        .init(id: "VEX-21", name: "PULSE", unitClass: .surge, rarity: "Rare", lore: "A heartbeat made of voltage, strongest near old wiring.", ability: "Voltage Heart"),
        .init(id: "ERR-22", name: "GHOSTLINE", unitClass: .glitch, rarity: "Rare", lore: "A disconnected line that still rings at 3 AM.", ability: "Dead Ring"),
        .init(id: "SGN-23", name: "LUMEN", unitClass: .signal, rarity: "Common", lore: "Pure light with a routing table. Harmless, curious, always watching.", ability: "Soft Glow"),
    ]
    static let loreFallback: [String: String] = [
        "ERR-04": "A specter in the wiring. It flickers through walls and leaves cold spots in the signal.",
        "NULL-9": "The overseer. Every other rogue unit goes quiet when it passes.",
        "SYNC-02": "A prism of clean light that splits one signal into a hundred perfect copies.",
        "VEX-01": "A living surge core. Lights dim in a wave wherever it feeds.",
        "AXIS-05": "The warden of the old network, still guarding doors that no longer exist.",
        "VOID-06": "Hollow where its code should be. It borrows voices to fill the gap.",
        "ERR-01": "A drifter that rides stray WiFi from house to house, never staying long.",
        "ERR-07": "An echo of a deleted assistant, repeating the last thing it ever heard.",
        "GLT-03": "Static given shape. Radios find it before eyes do.",
        "GLT-08": "A mirage unit. The one you chase is never the real one.",
        "SGN-10": "A beacon calling to something far away. So far, nothing has answered.",
    ]
    static let abilityFallback: [String: String] = [
        "ERR-04": "Phase Flicker", "NULL-9": "Silent Command", "SYNC-02": "Signal Split",
        "VEX-01": "Power Drain", "AXIS-05": "Lockdown", "VOID-06": "Voice Borrow",
        "ERR-01": "Network Drift", "ERR-07": "Echo Loop", "GLT-03": "Static Field",
        "GLT-08": "False Image", "SGN-10": "Deep Call",
    ]
    static func unit(_ id: String) -> RogueUnit { all.first { $0.id == id } ?? all[0] }
}

struct Spawn: Identifiable, Codable {
    var id = UUID()
    var unitID: String
    var latitude: Double
    var longitude: Double
    var indoor: Bool
    var spawnedAt = Date()
    var unit: RogueUnit { Catalog.unit(unitID) }
    var coordinate: CLLocationCoordinate2D { .init(latitude: latitude, longitude: longitude) }
}

struct CaughtRecord: Codable {
    var count: Int = 0
    var xp: Int = 0
    var lastCaught: Date?
}

struct PlayerState: Codable {
    var xp: Int = 0
    var streak: Int = 0
    var lastCaptureDay: String?
    var homeLatitude: Double?
    var homeLongitude: Double?
    var radiusMeters: Double = 250
    var demoMode: Bool = false
    var caught: [String: CaughtRecord] = [:]
    var spawns: [Spawn] = []
    var level: Int { xp / 500 + 1 }
    var levelProgress: Double { Double(xp % 500) / 500 }
    var totalCaught: Int { caught.values.reduce(0) { $0 + $1.count } }
    var homeCoordinate: CLLocationCoordinate2D? {
        guard let homeLatitude, let homeLongitude else { return nil }
        return .init(latitude: homeLatitude, longitude: homeLongitude)
    }
}

enum Design {
    static let background = Color.black
    static let card = Color(red: 0.067, green: 0.067, blue: 0.067) // #111111
    static let border = Color.white.opacity(0.12)
    static let secondary = Color.white.opacity(0.55)
}
