import AVFoundation

final class SoundPlayer {
    static let shared = SoundPlayer()
    private var players: [String: AVAudioPlayer] = [:]
    private var ambient: AVAudioPlayer?
    private init() { try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default) }

    func play(_ name: String) {
        if let p = players[name] { p.currentTime = 0; p.play(); return }
        guard let url = Bundle.main.url(forResource: name, withExtension: "m4a", subdirectory: "Sounds")
            ?? Bundle.main.url(forResource: name, withExtension: "m4a"),
              let p = try? AVAudioPlayer(contentsOf: url) else { return }
        p.prepareToPlay(); players[name] = p; p.play()
    }
    func startAmbient(unitClass: UnitClass? = nil) {
        let name = unitClass.map { "ambient_\($0.rawValue)" } ?? "ambient"
        guard let url = Bundle.main.url(forResource: name, withExtension: "m4a", subdirectory: "Sounds")
            ?? Bundle.main.url(forResource: name, withExtension: "m4a"),
              let p = try? AVAudioPlayer(contentsOf: url) else { return }
        ambient?.stop(); p.numberOfLoops = -1; p.volume = 0.5; ambient = p; p.play()
    }
    func stopAmbient() { ambient?.stop(); ambient = nil }
}
