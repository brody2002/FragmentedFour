import AVFAudio

enum Cue: String, CaseIterable { case tap, confirm, complete, miss }

@MainActor
protocol PlayingSounds: AnyObject {
    func play(_ cue: Cue)
}

@MainActor
final class SoundPlayer: PlayingSounds {
    private var players: [Cue: AVAudioPlayer] = [:]

    init() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        for cue in Cue.allCases {
            if let file = Bundle.main.url(forResource: cue.rawValue, withExtension: "wav") {
                players[cue] = try? AVAudioPlayer(contentsOf: file)
            }
        }
    }

    func play(_ cue: Cue) {
        guard let player = players[cue] else { return }
        player.currentTime = 0
        player.play()
    }
}
