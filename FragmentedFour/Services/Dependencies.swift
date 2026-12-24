import Foundation
import Swinject

@MainActor
final class Dependencies {
    private let assembler: Assembler
    private let container: Container

    init(overrides: [Assembly] = []) {
        let container = Container()
        self.container = container
        assembler = Assembler([AppAssembly()] + overrides, container: container)
    }

    func resolve<Service>(_ type: Service.Type = Service.self) -> Service {
        guard let service = container.resolve(type) else {
            preconditionFailure("Missing dependency \(type)")
        }
        return service
    }

    func makeApp() -> AppModel {
        AppModel(progress: resolve(), store: resolve(), sound: resolve())
    }
}

@MainActor
private final class AppAssembly: @preconcurrency Assembly {
    func assemble(container: Container) {
        container.register(ProgressStoring.self) { _ in ProgressStore() }.inObjectScope(.container)
        container.register(DailyProviding.self) { _ in DailyStore() }.inObjectScope(.container)
        container.register(PlayingSounds.self) { _ in SoundPlayer() }.inObjectScope(.container)
    }
}

#if DEBUG
    @MainActor
    struct UITestAssembly: @preconcurrency Assembly {
        let suite: String

        func assemble(container: Container) {
            container.register(ProgressStoring.self) { _ in
                ProgressStore(defaults: UserDefaults(suiteName: "ui-tests." + suite) ?? .standard)
            }.inObjectScope(.container)
        }
    }
#endif
