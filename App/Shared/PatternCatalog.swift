import SwiftUI

enum PatternSection: String, CaseIterable, Identifiable {
    case ui = "1 · UI patterns"
    case system = "2 · System architecture"
    case callbacks = "3 · Callbacks"
    case swiftUI = "Bonus · SwiftUI architecture"
    var id: String { rawValue }
}

/// Every pattern in the app, plus its 30-second interview answer.
enum PatternID: String, CaseIterable, Identifiable, Hashable {
    case mvc, mvvm, viper, coordinator
    case dependencyInjection, protocolOriented, facadeModules, serviceVsSingleton, decoupledLayers
    case delegate, pubSub, completionHandler, promisesAsync
    case declarative, stateManagement

    var id: String { rawValue }

    var section: PatternSection {
        switch self {
        case .mvc, .mvvm, .viper, .coordinator: .ui
        case .dependencyInjection, .protocolOriented, .facadeModules, .serviceVsSingleton, .decoupledLayers: .system
        case .delegate, .pubSub, .completionHandler, .promisesAsync: .callbacks
        case .declarative, .stateManagement: .swiftUI
        }
    }

    var info: PatternInfo {
        switch self {
        case .mvc:
            PatternInfo(
                title: "MVC", symbol: "rectangle.stack",
                oneLiner: "The controller sits between model and view, but in UIKit it also owns the view's lifecycle.",
                whatItIs: "Model holds data, View draws, Controller coordinates. UIKit's UIViewController fuses controller and view lifecycle.",
                whenToUse: "Small screens with almost no logic: settings, about, a simple picker.",
                tradeoff: "Logic piles into the view controller (\"Massive View Controller\") and is hard to unit test without UIKit.",
                interviewLine: "MVC is fine until the controller becomes the place every arrow points. Then I pull logic out into a view model.",
                files: ["App/Patterns/UI/MVC/MVCNoteViewController.swift"])
        case .mvvm:
            PatternInfo(
                title: "MVVM", symbol: "square.split.2x1",
                oneLiner: "Move logic into a view model that never imports UIKit, then bind the view to it.",
                whatItIs: "View → ViewModel → Model. The view model exposes display-ready state and actions. The view observes and renders.",
                whenToUse: "Screens with real rules (validation, formatting, loading states) that you want to unit test.",
                tradeoff: "In UIKit you hand-roll bindings (closures, Combine). Overkill for trivial screens.",
                interviewLine: "The test for MVVM: can I test canSave without a simulator? If yes, the arrow points the right way.",
                files: ["App/Patterns/UI/MVVM/NoteViewModel.swift", "App/Patterns/UI/MVVM/MVVMNoteViewController.swift"])
        case .viper:
            PatternInfo(
                title: "VIPER", symbol: "square.grid.3x2",
                oneLiner: "Split one screen into View, Interactor, Presenter, Entity and Router, each talking through protocols.",
                whatItIs: "View displays, Presenter formats, Interactor holds business rules, Entity is the model, Router navigates.",
                whenToUse: "Large teams on long-lived, complex screens where explicit boundaries prevent collisions.",
                tradeoff: "Many files and protocols per screen. Slow to change for small features.",
                interviewLine: "VIPER buys explicit boundaries with boilerplate. I usually get most of the value from MVVM plus a coordinator.",
                files: ["App/Patterns/UI/VIPER/NoteVIPER.swift"])
        case .coordinator:
            PatternInfo(
                title: "Coordinator / Routing", symbol: "arrow.triangle.branch",
                oneLiner: "Pull navigation out of view controllers. Screens report events and the coordinator decides what's next.",
                whatItIs: "A coordinator owns a UINavigationController and the flow. Each screen exposes callbacks like onNext instead of pushing other screens.",
                whenToUse: "Multi-step flows (onboarding, checkout, this thank-you wizard), deep links, A/B-tested flow orders.",
                tradeoff: "More objects to keep alive. You must manage child coordinators and their lifetimes.",
                interviewLine: "Screens shouldn't know what comes after them. The coordinator does, so I can reorder a flow without touching a screen.",
                files: ["App/Patterns/UI/Coordinator/ThanksFlowCoordinator.swift"])
        case .dependencyInjection:
            PatternInfo(
                title: "Dependency Injection", symbol: "syringe",
                oneLiner: "Pass dependencies in, preferably through init, instead of reaching for .shared.",
                whatItIs: "An object receives what it needs from outside. Init injection makes it impossible to build the object without them.",
                whenToUse: "Always, for anything with side effects: storage, network, clock, analytics.",
                tradeoff: "Long initializers and plumbing. Solve that with a composition root, not a global.",
                interviewLine: "I inject through init at a single composition root. Tests pass a fake, and the app passes the real one.",
                files: ["App/Patterns/System/DependencyInjectionDemo.swift", "App/Shared/AppContainer.swift"])
        case .protocolOriented:
            PatternInfo(
                title: "Protocol-Oriented Programming", symbol: "puzzlepiece.extension",
                oneLiner: "Define behavior as protocols with default implementations, then compose instead of subclassing.",
                whatItIs: "Protocols plus extensions give shared behavior to structs and enums. Generics (some P) keep it fast and type-safe.",
                whenToUse: "Shared behavior across unrelated types, and swappable dependencies for testing.",
                tradeoff: "Protocols with associated types and existentials (any P) add complexity and some runtime cost.",
                interviewLine: "Protocols flip the arrow. Both sides depend on the abstraction, and extensions give me defaults without a base class.",
                files: ["App/Patterns/System/ProtocolOrientedDemo.swift"])
        case .facadeModules:
            PatternInfo(
                title: "Facade & Modules", symbol: "building.columns",
                oneLiner: "Hide a messy subsystem behind one small API, inside a module whose internals the compiler protects.",
                whatItIs: "ThanksVault fronts storage and PumpkinPatchClient fronts RPC. Envelopes, transports and file I/O are internal to their Swift packages.",
                whenToUse: "Any subsystem with more than one moving part: networking, persistence, analytics, payments.",
                tradeoff: "A facade can become a god object. Keep it small and split it by capability.",
                interviewLine: "I put subsystems in Swift packages with one public facade. Access control enforces the boundary, so it's more than a convention.",
                files: ["Packages/PumpkinKit/Sources/PumpkinStorage/ThanksVault.swift", "Packages/PumpkinKit/Sources/PumpkinRPC/PumpkinPatchClient.swift"])
        case .serviceVsSingleton:
            PatternInfo(
                title: "Services vs Singletons", symbol: "1.circle",
                oneLiner: "A singleton answers 'how many exist?'. A service answers 'what do I depend on?'. Keep one instance, but inject it.",
                whatItIs: "Singletons are global access to one instance. A service is a dependency behind a protocol, passed in.",
                whenToUse: "Singletons are OK at the app's edges (URLSession.shared). Inject services everywhere logic lives.",
                tradeoff: "Hidden global state leaks between tests and makes order-dependent bugs.",
                interviewLine: "One instance is fine. Reaching for .shared from deep inside logic is what makes code untestable.",
                files: ["App/Patterns/System/ServiceVsSingletonDemo.swift"])
        case .decoupledLayers:
            PatternInfo(
                title: "Decoupled Layers", symbol: "square.3.layers.3d",
                oneLiner: "UI → Domain ← Data. The domain depends on nothing, and outer layers implement its protocols.",
                whatItIs: "PumpkinDomain defines entities and ports. PumpkinStorage and PumpkinRPC implement them. The app only talks to ports.",
                whenToUse: "Apps that will outlive their first backend, persistence choice or UI framework.",
                tradeoff: "More modules and protocols up front. Don't layer a weekend prototype.",
                interviewLine: "My test: could I swap disk storage for CloudKit without touching a view? If yes, the layers are real.",
                files: ["Packages/PumpkinKit/Package.swift", "Packages/PumpkinKit/Sources/PumpkinDomain/Domain.swift"])
        case .delegate:
            PatternInfo(
                title: "Delegate", symbol: "person.2",
                oneLiner: "One-to-one callback through a protocol, held weakly so parent and child don't retain each other.",
                whatItIs: "The picker defines PumpkinPickerDelegate. Its owner conforms and receives didPick. The picker never knows its owner's type.",
                whenToUse: "One listener with a few well-named events (UITableViewDelegate style).",
                tradeoff: "Boilerplate protocol. Only one listener. Forgetting weak causes a retain cycle.",
                interviewLine: "Delegates are for conversations: one listener and a clear contract. I always mark them weak.",
                files: ["App/Patterns/Callbacks/DelegateDemo.swift"])
        case .pubSub:
            PatternInfo(
                title: "Pub/Sub", symbol: "dot.radiowaves.left.and.right",
                oneLiner: "Publish an event once and any number of subscribers react, without the publisher knowing them.",
                whatItIs: "Combine subjects/publishers or NotificationCenter. Here, one 'note saved' event updates three independent widgets.",
                whenToUse: "Broadcasts: many listeners, loose coupling (sign-out, settings changed, note saved).",
                tradeoff: "You can't tell who's listening by reading code. Debugging and ordering get harder.",
                interviewLine: "Pub/sub for broadcasts, delegates for conversations.",
                files: ["App/Patterns/Callbacks/PubSubDemo.swift"])
        case .completionHandler:
            PatternInfo(
                title: "Completion Handlers", symbol: "arrow.uturn.backward",
                oneLiner: "\"Call me back when you're done.\" The rule is exactly once on every path, and nothing enforces it.",
                whatItIs: "An @escaping closure parameter called with a Result when async work finishes.",
                whenToUse: "Legacy and Objective-C APIs. Prefer async/await in new Swift code.",
                tradeoff: "Easy to call twice (duplicate work) or never (stuck spinner). Nesting becomes a pyramid.",
                interviewLine: "A completion handler is a promise with no enforcement. Forget a return and it fires twice.",
                files: ["App/Patterns/Callbacks/CompletionHandlerDemo.swift"])
        case .promisesAsync:
            PatternInfo(
                title: "Promises → async/await", symbol: "hourglass",
                oneLiner: "Futures made the callback contract an object, and async/await made it the language.",
                whatItIs: "Combine's Future is a one-shot promise. async functions return or throw exactly once. withCheckedThrowingContinuation bridges old callbacks.",
                whenToUse: "async/await for new code. Checked continuations to wrap callback APIs you can't rewrite.",
                tradeoff: "Continuations must resume exactly once. Checked ones trap on a double resume, and Unsafe ones are undefined behavior.",
                interviewLine: "I wrap legacy callbacks in withCheckedThrowingContinuation, so a double resume crashes in development instead of silently duplicating.",
                files: ["App/Patterns/Callbacks/PromisesAsyncDemo.swift"])
        case .declarative:
            PatternInfo(
                title: "Declarative UI (React lineage)", symbol: "function",
                oneLiner: "UI = f(state). Change the state and the framework works out what to redraw.",
                whatItIs: "Like React, SwiftUI views are cheap value descriptions recomputed from state. There's no imperative label.text = ...",
                whenToUse: "New UI on iOS 16/17+. Drop to UIKit via representables where SwiftUI falls short.",
                tradeoff: "Less control over exact update timing. Identity and state ownership mistakes cause subtle bugs.",
                interviewLine: "In SwiftUI I don't update views, I update state. The framework replaces the bindings I'd hand-write in UIKit.",
                files: ["App/Patterns/SwiftUI/DeclarativeDemo.swift"])
        case .stateManagement:
            PatternInfo(
                title: "State Management", symbol: "drop",
                oneLiner: "Every piece of state has one owner: @State, @Binding, @Environment or an @Observable model.",
                whatItIs: "@State is owned by this view. @Binding borrows from a parent. @Environment is handed down. An @Observable model holds shared app data.",
                whenToUse: "Ask 'who owns this?' before choosing a property wrapper.",
                tradeoff: "Duplicated sources of truth drift. Big global stores re-render too much without fine-grained observation.",
                interviewLine: "My first question is who owns this state. One source of truth, and everyone else borrows it.",
                files: ["App/Patterns/SwiftUI/StateManagementDemo.swift"])
        }
    }

    @MainActor @ViewBuilder
    func demo(container: AppContainer) -> some View {
        switch self {
        case .mvc: UIKitScreen { MVCNoteViewController(notes: container.notes, onSaved: container.didSave) }
        case .mvvm: UIKitScreen { MVVMNoteViewController(viewModel: NoteViewModel(notes: container.notes, onSaved: container.didSave)) }
        case .viper: UIKitScreen { NoteModule.build(notes: container.notes, onSaved: container.didSave) }
        case .coordinator: CoordinatorDemoView()
        case .dependencyInjection: DependencyInjectionDemo()
        case .protocolOriented: ProtocolOrientedDemo()
        case .facadeModules: FacadeDemo()
        case .serviceVsSingleton: ServiceVsSingletonDemo()
        case .decoupledLayers: DecoupledLayersDemo()
        case .delegate: UIKitScreen { DelegateHostViewController() }
        case .pubSub: PubSubDemo()
        case .completionHandler: CompletionHandlerDemo()
        case .promisesAsync: PromisesAsyncDemo()
        case .declarative: DeclarativeDemo()
        case .stateManagement: StateManagementDemo()
        }
    }
}

struct PatternInfo {
    let title: String
    let symbol: String
    let oneLiner: String
    let whatItIs: String
    let whenToUse: String
    let tradeoff: String
    let interviewLine: String
    let files: [String]
}

// MARK: - Home

struct PatternCatalogView: View {
    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Write a thank-you note, pick a pumpkin. The same tiny feature is built in every pattern, so you can compare them side by side. Each screen opens with a 30-second interview answer.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                ForEach(PatternSection.allCases) { section in
                    Section(section.rawValue) {
                        ForEach(PatternID.allCases.filter { $0.section == section }) { pattern in
                            NavigationLink(value: pattern) {
                                Label {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(pattern.info.title).font(.headline)
                                        Text(pattern.info.oneLiner)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(2)
                                    }
                                } icon: {
                                    Image(systemName: pattern.info.symbol).foregroundStyle(.orange)
                                }
                            }
                            .accessibilityIdentifier("pattern.\(pattern.rawValue)")
                        }
                    }
                }
                Section("Saved thanks") {
                    NavigationLink("All saved notes 🎃") { SavedNotesView() }
                }
            }
            .navigationTitle("SwiftPumpkin 🎃")
            .navigationDestination(for: PatternID.self) { PatternScreen(pattern: $0) }
        }
        .tint(.orange)
    }
}

struct PatternScreen: View {
    let pattern: PatternID
    @Environment(AppContainer.self) private var container

    var body: some View {
        VStack(spacing: 0) {
            AnswerCard(info: pattern.info, deeper: pattern.goDeeper)
            Divider()
            pattern.demo(container: container)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .navigationTitle(pattern.info.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
