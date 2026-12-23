import AVFAudio

enum Cue: String, CaseIterable {
    case tap, first, second, third, fourth, confirm, complete, miss

    static let fragments: [Cue] = [.first, .second, .third, .fourth]
}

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
                let player = try? AVAudioPlayer(contentsOf: file)
                player?.prepareToPlay()
                players[cue] = player
            }
        }
    }

    func play(_ cue: Cue) {
        guard let player = players[cue] else { return }
        player.currentTime = 0
        player.play()
    }
}
