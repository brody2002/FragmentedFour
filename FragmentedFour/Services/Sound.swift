import AVFAudio

enum Cue: String, CaseIterable {
    case tap, first, second, third, fourth, confirm, complete, miss
}

protocol PlayingSounds: AnyObject, Sendable {
    @MainActor
    func play(_ cue: Cue)
    func schedule(_ rhythm: WordRhythm, id: UUID) async -> ContinuousClock.Instant
    @MainActor
    func cancel(_ id: UUID)
}

actor SoundPlayer: PlayingSounds {
    private var players: [Cue: AVAudioPlayer] = [:]
    private var scheduled: [AVAudioPlayer] = []
    private var currentID: UUID?

    init() {
        Task { await prepare() }
    }

    private func prepare() {
        guard players.isEmpty else { return }
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        for cue in Cue.allCases {
            if let file = Bundle.main.url(forResource: cue.rawValue, withExtension: "wav") {
                let player = try? AVAudioPlayer(contentsOf: file)
                player?.prepareToPlay()
                players[cue] = player
            }
        }
    }

    nonisolated func play(_ cue: Cue) {
        Task { await playNow(cue) }
    }

    private func playNow(_ cue: Cue) {
        prepare()
        guard let player = players[cue] else { return }
        player.currentTime = 0
        player.play()
    }

    func schedule(_ rhythm: WordRhythm, id: UUID) -> ContinuousClock.Instant {
        guard !Task.isCancelled else { return .now }
        prepare()
        if let currentID { stop(currentID) }
        currentID = id
        let notes = rhythm.fragments + [rhythm.finish]
        scheduled = notes.compactMap { players[$0.cue] }
        for player in scheduled {
            player.currentTime = 0
            player.prepareToPlay()
        }
        // Sample both clocks after preparation. The audio device plays the entire
        // phrase independently of frame rate or work on the main actor.
        guard let reference = scheduled.first else { return .now }
        let deviceStart = reference.deviceCurrentTime
        let start = ContinuousClock.now
        for note in notes {
            players[note.cue]?.play(atTime: deviceStart + note.time)
        }
        return start
    }

    nonisolated func cancel(_ id: UUID) {
        Task { await stop(id) }
    }

    private func stop(_ id: UUID) {
        guard id == currentID else { return }
        for player in scheduled { player.stop() }
        scheduled.removeAll()
        currentID = nil
    }
}
