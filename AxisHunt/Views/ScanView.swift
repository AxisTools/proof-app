import SwiftUI
import ARKit
import RealityKit

struct ScanView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var location: LocationManager
    @State private var useAR = true
    @State private var capturing = false
    @State private var caughtMessage: String?

    private var target: Spawn? { store.selectedSpawn ?? store.nearest(from: location.location) }

    var body: some View {
        ZStack {
            if useAR && ARWorldTrackingConfiguration.isSupported {
                ARContainer(unitClass: target?.unit.unitClass ?? .glitch, capturing: capturing)
                    .ignoresSafeArea()
            } else {
                fallbackRadar
            }
            hud
        }
        .background(Design.background)
    }

    private var hud: some View {
        VStack {
            HStack {
                Label("SIGNAL LOCKED • 94%", systemImage: "waveform")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .background(.black.opacity(0.55), in: Capsule())
                    .overlay(Capsule().stroke(Design.border))
                Spacer()
                Text("AXIS HUNT").font(.caption.monospaced()).foregroundStyle(.white.opacity(0.7))
            }
            Spacer()
            reticle
            Spacer()
            if let target {
                Text("\(target.unitID) \(target.unit.name) • \(target.unit.unitClass.label) • THREAT \(target.unit.unitClass.threat)")
                    .font(.caption.monospaced())
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .background(.black.opacity(0.6), in: Capsule())
            } else {
                Text("No unit nearby. Set Home Base on Radar.")
                    .font(.caption).padding(10).background(.black.opacity(0.6), in: Capsule())
            }
            if let caughtMessage {
                Text(caughtMessage).font(.headline).foregroundStyle(Color(red: 0, green: 0.902, blue: 0.463))
            }
            HStack {
                Button { useAR.toggle() } label: {
                    Image(systemName: useAR ? "dot.radiowaves.left.and.right" : "camera")
                        .frame(width: 52, height: 52)
                        .background(.black.opacity(0.55), in: Circle())
                        .overlay(Circle().stroke(Design.border))
                }
                Spacer()
                containButton
                Spacer()
                Color.clear.frame(width: 52, height: 52)
            }
            .padding(.bottom, 8)
        }
        .padding()
        .foregroundStyle(.white)
    }

    private var reticle: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18).stroke(Color.white.opacity(0.5), lineWidth: 1.5)
                .frame(width: 240, height: 240)
            Circle().stroke((target?.unit.unitClass.color ?? .white).opacity(0.8), lineWidth: 2)
                .frame(width: capturing ? 60 : 150, height: capturing ? 60 : 150)
                .animation(.easeInOut(duration: 0.5), value: capturing)
        }
    }

    private var containButton: some View {
        Button {
            guard let target, !capturing else { return }
            let near = store.state.demoMode || target.indoor ||
                (store.distance(to: target, from: location.location) ?? 999) < 60
            guard near else {
                caughtMessage = "Too far. Get within 60m or use Demo."
                UINotificationFeedbackGenerator().notificationOccurred(.warning)
                return
            }
            capturing = true
            SoundPlayer.shared.play("contain")
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                let xp = store.capture(target)
                store.selectedSpawn = nil
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                SoundPlayer.shared.play("capture")
                caughtMessage = "CONTAINED +\(xp) XP"
                capturing = false
            }
        } label: {
            Text("CONTAIN").font(.headline)
                .frame(width: 132, height: 132)
                .background(.black.opacity(0.55), in: Circle())
                .overlay(Circle().stroke(target?.unit.unitClass.color ?? .white, lineWidth: 3))
                .overlay(Circle().stroke(Color.white.opacity(0.35), lineWidth: 1).padding(-9))
        }
        .disabled(target == nil)
        .onAppear { SoundPlayer.shared.startAmbient(unitClass: target?.unit.unitClass); SoundPlayer.shared.play("scan") }
        .onDisappear { SoundPlayer.shared.stopAmbient() }
    }

    private var fallbackRadar: some View {
        ZStack {
            Design.background.ignoresSafeArea()
            ForEach(0..<4) { i in
                Circle().stroke(Color.white.opacity(0.14), lineWidth: 1)
                    .frame(width: CGFloat(90 + i * 80), height: CGFloat(90 + i * 80))
            }
            Image(systemName: target?.unit.unitClass.symbol ?? "cube.transparent")
                .font(.system(size: 92, weight: .thin))
                .foregroundStyle(target?.unit.unitClass.color ?? .white)
                .shadow(color: target?.unit.unitClass.color ?? .white, radius: 20)
                .scaleEffect(capturing ? 0.3 : 1)
                .animation(.easeInOut(duration: 0.5), value: capturing)
        }
    }
}

struct ARContainer: UIViewRepresentable {
    let unitClass: UnitClass
    let capturing: Bool

    func makeUIView(context: Context) -> ARView {
        let view = ARView(frame: .zero)
        let config = ARWorldTrackingConfiguration()
        config.planeDetection = [.horizontal]
        view.session.run(config)
        let anchor = AnchorEntity(world: [0, 0, -1.6])
        anchor.addChild(Self.makeEntity(unitClass))
        view.scene.addAnchor(anchor)
        context.coordinator.anchor = anchor
        return view
    }

    func updateUIView(_ view: ARView, context: Context) {
        context.coordinator.anchor?.scale = capturing ? [0.2, 0.2, 0.2] : [1, 1, 1]
    }

    func makeCoordinator() -> Coordinator { Coordinator() }
    final class Coordinator { var anchor: AnchorEntity? }

    static func makeEntity(_ unitClass: UnitClass) -> Entity {
        let root = Entity()
        let uiColor: UIColor
        switch unitClass {
        case .glitch: uiColor = UIColor(red: 0, green: 0.898, blue: 1, alpha: 1)
        case .signal: uiColor = .white
        case .apex: uiColor = UIColor(red: 1, green: 0.18, blue: 0.298, alpha: 1)
        case .surge: uiColor = UIColor(red: 0, green: 0.902, blue: 0.463, alpha: 1)
        }
        var material = SimpleMaterial()
        material.color = .init(tint: uiColor.withAlphaComponent(0.85), texture: nil)
        material.metallic = 0.6
        material.roughness = 0.25

        let core: ModelEntity
        switch unitClass {
        case .glitch: core = ModelEntity(mesh: .generateBox(size: 0.34, cornerRadius: 0.03), materials: [material])
        case .signal: core = ModelEntity(mesh: .generateBox(size: [0.3, 0.44, 0.3], cornerRadius: 0.02), materials: [material])
        case .apex: core = ModelEntity(mesh: .generateSphere(radius: 0.2), materials: [material])
        case .surge: core = ModelEntity(mesh: .generateSphere(radius: 0.24), materials: [material])
        }
        root.addChild(core)

        // Orbiting shards for the glitch look, zero external assets
        for i in 0..<8 {
            let shard = ModelEntity(mesh: .generateBox(size: 0.07, cornerRadius: 0.01), materials: [material])
            let angle = Float(i) / 8 * 2 * .pi
            shard.position = [cos(angle) * 0.34, sin(angle * 2) * 0.12, sin(angle) * 0.34]
            shard.orientation = simd_quatf(angle: angle, axis: [0, 1, 0])
            root.addChild(shard)
        }
        root.components.set(SpinComponent())
        SpinSystem.registerSystem()
        return root
    }
}

struct SpinComponent: Component {}
final class SpinSystem: System {
    required init(scene: RealityKit.Scene) {}
    func update(context: RealityKit.SceneUpdateContext) {
        for entity in context.entities(matching: .init(where: .has(SpinComponent.self)), updatingSystemWhen: .rendering) {
            entity.orientation *= simd_quatf(angle: Float(context.deltaTime) * 0.9, axis: [0, 1, 0])
            entity.position.y = sin(Float(Date().timeIntervalSince1970) * 2) * 0.05
        }
    }
}
