import AuthenticationServices
import SwiftUI

@main
struct FragmentedFourApp: App {
    private let dependencies: Dependencies
    @State
    private var model: AppModel
    @Environment(\.scenePhase)
    private var phase

    init() {
        #if DEBUG
            let args = ProcessInfo.processInfo.arguments
            let suite = args.firstIndex(of: "-fragment-ui-tests").flatMap { args.dropFirst($0 + 1).first }
            let graph = Dependencies(overrides: suite.map { [UITestAssembly(suite: $0)] } ?? [])
        #else
            let graph = Dependencies()
        #endif
        dependencies = graph
        _model = State(initialValue: graph.makeApp())
    }

    var body: some Scene {
        WindowGroup {
            AppRoot(model: model)
                .task { await model.start() }
                .task { await model.store.observe { await model.refreshAccess() } }
                .task(id: phase) {
                    guard phase == .active else { return }
                    if model.library != nil { await model.refreshAccess() }
                    await model.checkAccount()
                    while !Task.isCancelled {
                        model.tick(.now)
                        try? await Task.sleep(for: .seconds(15))
                    }
                }
                .onReceive(
                    NotificationCenter.default.publisher(
                        for: NSUbiquitousKeyValueStore.didChangeExternallyNotification)
                ) { _ in
                    model.reloadProgress()
                }
                .onReceive(
                    NotificationCenter.default.publisher(
                        for: ASAuthorizationAppleIDProvider.credentialRevokedNotification)
                ) { _ in
                    Task { await model.checkAccount() }
                }
                .tint(.primary)
        }
    }
}

private struct AppRoot: View {
    @Bindable
    var model: AppModel

    var body: some View {
        Group {
            if let library = model.library {
                NavigationStack(path: $model.path) {
                    HomeView(model: model)
                        .navigationDestination(for: Route.self) { route in
                            switch route {
                            case .levels: LevelsView(model: model)
                            case .guide: GuideView()
                            case .settings: SettingsView(model: model)
                            case .privacy: PrivacyView(model: model)
                            case .daily: DailyView(model: model)
                            case .game(let id):
                                GameDestination(id: id, model: model, library: library)
                            }
                        }
                }
            } else {
                VStack(spacing: 22) {
                    Wordmark()
                    if model.launchError {
                        Text("Couldn’t open the puzzle files.")
                        Button("Retry") { Task { await model.start() } }
                    } else {
                        ProgressView("Checking daily access…")
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.paper)
            }
        }
        // Keep the splash and home on the dark puzzle palette. Other screens follow the device.
        .preferredColorScheme(model.path.isEmpty ? .dark : nil)
        .alert(
            "Fragment 4", isPresented: Binding(get: { model.status != nil }, set: { if !$0 { model.status = nil } })
        ) {
            Button("OK") {}
        } message: {
            Text(model.status ?? "")
        }
    }
}

private struct GameDestination: View {
    let id: BoardID
    let model: AppModel
    let library: PuzzleLibrary
    @State
    private var puzzle: Puzzle?

    var body: some View {
        Group {
            if let puzzle {
                GameView(puzzle: puzzle, dictionary: library.dictionary, model: model)
                    .id(puzzle.id)
            } else {
                ProgressView()
            }
        }
        .task(id: id) {
            puzzle = model.board(id)
            if puzzle == nil { model.path = [] }
        }
    }
}
