import Foundation
import CoreLocation
import Combine

@MainActor
final class Store: ObservableObject {
    @Published var state = PlayerState() { didSet { save() } }
    @Published var selectedSpawn: Spawn?

    private var fileURL: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("axishunt-state.json")
    }

    init() {
        if let data = try? Data(contentsOf: fileURL),
           let decoded = try? JSONDecoder().decode(PlayerState.self, from: data) {
            state = decoded
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(state) { try? data.write(to: fileURL, options: .atomic) }
    }

    func setHomeBase(_ coordinate: CLLocationCoordinate2D) {
        state.homeLatitude = coordinate.latitude
        state.homeLongitude = coordinate.longitude
        regenerateSpawns()
    }

    func regenerateSpawns() {
        guard let home = state.homeCoordinate else { return }
        var rng = SystemRandomNumberGenerator()
        var spawns: [Spawn] = []
        let units = Catalog.all.shuffled(using: &rng)
        // Outdoor spawns inside radius
        for i in 0..<6 {
            let angle = Double.random(in: 0..<(2 * .pi), using: &rng)
            let dist = Double.random(in: 30...max(40, state.radiusMeters), using: &rng)
            let dLat = (dist * cos(angle)) / 111_320
            let dLon = (dist * sin(angle)) / (111_320 * max(0.2, cos(home.latitude * .pi / 180)))
            spawns.append(Spawn(unitID: units[i % units.count].id,
                                latitude: home.latitude + dLat,
                                longitude: home.longitude + dLon, indoor: false))
        }
        // Indoor spawns: at home, catchable with weak GPS / demo
        for i in 0..<2 {
            spawns.append(Spawn(unitID: units[(6 + i) % units.count].id,
                                latitude: home.latitude, longitude: home.longitude, indoor: true))
        }
        state.spawns = spawns
    }

    func distance(to spawn: Spawn, from location: CLLocation?) -> Double? {
        guard let location else { return nil }
        return location.distance(from: CLLocation(latitude: spawn.latitude, longitude: spawn.longitude))
    }

    func nearest(from location: CLLocation?) -> Spawn? {
        guard let location else { return state.spawns.first }
        return state.spawns.min {
            (distance(to: $0, from: location) ?? .infinity) < (distance(to: $1, from: location) ?? .infinity)
        }
    }

    @discardableResult
    func capture(_ spawn: Spawn) -> Int {
        let reward = spawn.unit.unitClass.xpReward
        var record = state.caught[spawn.unitID] ?? CaughtRecord()
        record.count += 1; record.xp += reward; record.lastCaught = Date()
        state.caught[spawn.unitID] = record
        state.xp += reward
        let today = ISO8601DateFormatter().string(from: Calendar.current.startOfDay(for: Date()))
        if state.lastCaptureDay != today {
            state.streak += 1
            state.lastCaptureDay = today
        }
        state.spawns.removeAll { $0.id == spawn.id }
        if state.spawns.count < 3 { regenerateSpawns() }
        return reward
    }

    func exportJSON() -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return (try? encoder.encode(state)) ?? Data()
    }

    func reset() { state = PlayerState() }
}
