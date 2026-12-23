import Foundation
import Observation

enum Route: Hashable {
    case game(BoardID)
    case levels, guide, settings, daily, privacy
}

@MainActor
@Observable
final class AppModel {
    let store: DailyProviding
    let sound: PlayingSounds
    private let progress: ProgressStoring
    private(set) var library: PuzzleLibrary?
    private(set) var book = ProgressBook()
    private(set) var access = Access()
    private(set) var signedIn = false
    var path: [Route] = []
    var launchError = false
    var today = BoardID.today()
    var status: String?

    init(progress: ProgressStoring, store: DailyProviding, sound: PlayingSounds) {
        self.progress = progress
        self.store = store
        self.sound = sound
    }

    func start() async {
        launchError = false
        do {
            async let content = Task.detached(priority: .userInitiated) { try PuzzleLibrary.load() }.value
            await refreshAccess()
            reloadProgress()
            library = try await content
        } catch {
            launchError = true
        }
    }

    func refreshAccess() async {
        access = await store.entitlement()
        tick(.now)
    }

    private var openBoard: BoardID? {
        for case .game(let id) in path { return id }
        return nil
    }

    func tick(_ date: Date) {
        today = .today(date)
        if case .daily(let day) = openBoard {
            if today != .daily(day) {
                path = []
                status = "A new daily puzzle is ready."
            } else if !access.allows(date) {
                path = [.daily]
            }
        }
    }

    func openDaily() {
        tick(.now)
        path.append(access.allows(.now) ? .game(today) : .daily)
    }

    func checkAccount() async {
        await progress.verifyAccount()
        reloadProgress()
    }

    func signIn(_ id: String) {
        progress.connect(id)
        reloadProgress()
    }

    func signOut() {
        progress.disconnect()
        reloadProgress()
    }

    func erase() {
        book = ProgressBook(erasedAt: .now)
        progress.write(book)
    }

    func reloadProgress() {
        let loggedIn = progress.account != nil
        if signedIn != loggedIn, openBoard != nil { path = [] }
        signedIn = loggedIn
        book = progress.read()
        if case .level(let number) = openBoard, number > book.next { path = [] }
    }

    func board(_ id: BoardID) -> Puzzle? {
        guard let library else { return nil }
        switch id {
        case .level(let number):
            guard (1...book.next).contains(number) else { return nil }
            return library.levels[number - 1]
        case .daily(let day):
            guard id == today, access.allows(.now) else { return nil }
            return library.daily(day)
        }
    }

    func save(_ round: Round, restarting: Bool = false) {
        let id = round.puzzle.id
        var record = book[id]
        if restarting { record.reset = .now }
        record.words = round.words
        record.passed = record.passed || round.score >= Puzzle.passScore
        book[id] = record
        book = book.merging(progress.read())
        progress.write(book)
    }
}
