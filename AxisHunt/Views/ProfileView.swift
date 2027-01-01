import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var location: LocationManager
    @State private var showReset = false
    @State private var exportURL: URL?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("AXIS HUNT").font(.caption.monospaced()).foregroundStyle(Design.secondary)
                Text("Profile").font(.largeTitle.weight(.bold))

                HStack(spacing: 12) {
                    stat("LEVEL", "\(store.state.level)")
                    stat("CAUGHT", "\(store.state.totalCaught)")
                    stat("STREAK", "\(store.state.streak)d")
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("XP \(store.state.xp)").font(.headline)
                    ProgressView(value: store.state.levelProgress).tint(.white)
                }
                .padding(16).background(Design.card, in: RoundedRectangle(cornerRadius: 20))
                .overlay(RoundedRectangle(cornerRadius: 20).stroke(Design.border))

                VStack(alignment: .leading, spacing: 12) {
                    Text("Home Base").font(.headline)
                    Text(store.state.homeCoordinate == nil ? "Not set yet" : "Set • radius \(Int(store.state.radiusMeters))m")
                        .font(.caption).foregroundStyle(Design.secondary)
                    Slider(value: Binding(
                        get: { store.state.radiusMeters },
                        set: { store.state.radiusMeters = $0 }
                    ), in: 100...600, step: 25)
                    .tint(.white)
                    Button("Set Home Base Here") {
                        if let loc = location.location { store.setHomeBase(loc.coordinate) }
                    }
                    .disabled(location.location == nil)
                    Button("Regenerate Spawns") { store.regenerateSpawns() }
                    Toggle("Demo Spawn (indoor testing)", isOn: Binding(
                        get: { store.state.demoMode },
                        set: { store.state.demoMode = $0 }
                    ))
                }
                .padding(16).background(Design.card, in: RoundedRectangle(cornerRadius: 20))
                .overlay(RoundedRectangle(cornerRadius: 20).stroke(Design.border))

                VStack(spacing: 12) {
                    Button("Export JSON") {
                        let url = FileManager.default.temporaryDirectory.appendingPathComponent("axishunt-export.json")
                        try? store.exportJSON().write(to: url)
                        exportURL = url
                    }
                    if let exportURL {
                        ShareLink(item: exportURL) { Text("Share Export") }
                    }
                    Button("Reset Everything", role: .destructive) { showReset = true }
                }
                .frame(maxWidth: .infinity)
                .padding(16).background(Design.card, in: RoundedRectangle(cornerRadius: 20))
                .overlay(RoundedRectangle(cornerRadius: 20).stroke(Design.border))
            }
            .padding()
        }
        .background(Design.background)
        .confirmationDialog("Reset all progress?", isPresented: $showReset) {
            Button("Reset", role: .destructive) { store.reset() }
        }
    }

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.title2.weight(.bold))
            Text(label).font(.caption2.monospaced()).foregroundStyle(Design.secondary)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 14)
        .background(Design.card, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Design.border))
    }
}
