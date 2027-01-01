import SwiftUI
import MapKit

struct RadarView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var location: LocationManager
    @Binding var tab: Int
    @State private var camera: MapCameraPosition = .automatic
    @State private var pulse = false

    var body: some View {
        ZStack(alignment: .bottom) {
            Map(position: $camera) {
                UserAnnotation()
                if let home = store.state.homeCoordinate {
                    MapCircle(center: home, radius: store.state.radiusMeters)
                        .foregroundStyle(Color.white.opacity(0.05))
                        .stroke(Color.white.opacity(0.35), lineWidth: 1)
                }
                ForEach(store.state.spawns) { spawn in
                    Annotation(spawn.unitID, coordinate: spawn.coordinate) {
                        VStack(spacing: 2) {
                            ZStack {
                                Circle().stroke(spawn.unit.unitClass.color.opacity(0.6), lineWidth: 2)
                                    .frame(width: pulse ? 44 : 30, height: pulse ? 44 : 30)
                                Circle().fill(spawn.unit.unitClass.color).frame(width: 14, height: 14)
                                    .shadow(color: spawn.unit.unitClass.color, radius: 8)
                            }
                            if let d = store.distance(to: spawn, from: location.location) {
                                Text("\(Int(d))m").font(.caption2.monospaced())
                                    .padding(.horizontal, 6).padding(.vertical, 2)
                                    .background(.black.opacity(0.75), in: Capsule())
                            }
                        }
                        .onTapGesture { store.selectedSpawn = spawn }
                    }
                }
            }
            .mapStyle(.standard(elevation: .flat))
            .colorScheme(.dark)
            .ignoresSafeArea()

            VStack(spacing: 12) {
                header
                Spacer()
                if store.state.homeCoordinate == nil { setHomeCard }
                else if let nearest = store.nearest(from: location.location) { nearestCard(nearest) }
            }
            .padding()
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) { pulse = true }
            centerOnHome()
        }
        .onChange(of: store.state.homeLatitude) { _, _ in centerOnHome() }
    }

    private func centerOnHome() {
        if let home = store.state.homeCoordinate {
            camera = .region(MKCoordinateRegion(center: home,
                latitudinalMeters: store.state.radiusMeters * 2.6,
                longitudinalMeters: store.state.radiusMeters * 2.6))
        } else if let loc = location.location {
            camera = .region(MKCoordinateRegion(center: loc.coordinate,
                latitudinalMeters: 700, longitudinalMeters: 700))
        }
    }

    private var header: some View {
        VStack(spacing: 2) {
            Text("Axis Hunt").font(.headline)
            Text("\(store.state.spawns.count) Rogue Units Nearby")
                .font(.caption).foregroundStyle(Design.secondary)
        }
        .padding(.horizontal, 22).padding(.vertical, 10)
        .background(.black.opacity(0.72), in: Capsule())
        .overlay(Capsule().stroke(Design.border))
    }

    private var setHomeCard: some View {
        VStack(spacing: 10) {
            Text("Set your Home Base").font(.title3.weight(.semibold))
            Text("Spawns generate around your house. Live GPS only, nothing fake.")
                .font(.caption).foregroundStyle(Design.secondary).multilineTextAlignment(.center)
            Button {
                if let loc = location.location { store.setHomeBase(loc.coordinate); centerOnHome() }
            } label: {
                Text(location.location == nil ? "WAITING FOR GPS…" : "SET HOME BASE")
                    .font(.headline).frame(maxWidth: .infinity).padding()
                    .background(.white, in: RoundedRectangle(cornerRadius: 16))
                    .foregroundStyle(.black)
            }
            .disabled(location.location == nil)
        }
        .padding(18).background(Design.card.opacity(0.95), in: RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Design.border))
    }

    private func nearestCard(_ spawn: Spawn) -> some View {
        let d = store.distance(to: spawn, from: location.location)
        return VStack(alignment: .leading, spacing: 8) {
            Text("NEAREST UNIT\(d.map { " • \(Int($0))m" } ?? "")\(spawn.indoor ? " • INDOOR" : "")")
                .font(.caption.monospaced()).foregroundStyle(Design.secondary)
            Text("\(spawn.unitID) \(spawn.unit.name)").font(.title2.weight(.bold))
            Text("CLASS: \(spawn.unit.unitClass.label) • THREAT: \(spawn.unit.unitClass.threat) • STATUS: ACTIVE")
                .font(.caption.monospaced()).foregroundStyle(Design.secondary)
            Button {
                store.selectedSpawn = spawn
                SoundPlayer.shared.play("engage")
                tab = 1
            } label: {
                Text("ENGAGE SCAN").font(.headline).frame(maxWidth: .infinity).padding()
                    .background(spawn.unit.unitClass.color, in: RoundedRectangle(cornerRadius: 16))
                    .foregroundStyle(spawn.unit.unitClass == .signal ? .black : .black)
            }
        }
        .padding(18).background(Design.card.opacity(0.95), in: RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Design.border))
    }
}
