import SwiftUI

enum PatternSection: String, CaseIterable, Identifiable {
  case ui = "1 · UI patterns"
  case system = "2 · System architecture"
  case callbacks = "3 · Callbacks and concurrency"
  case swiftUI = "4 · SwiftUI architecture"
  var id: String { rawValue }
}

/// Every pattern in the app, plus its 30-second interview answer.
enum PatternID: String, CaseIterable, Identifiable, Hashable {
  case mvc, mvvm, mvp, viper, vip, coordinator, unidirectional
  case dependencyInjection, protocolOriented, facadeModules, repository, factoryBuilder,
    serviceVsSingleton, decoupledLayers, featureModules
  case delegate, pubSub, completionHandler, promisesAsync, concurrency
  case declarative, stateManagement

  var id: String { rawValue }

  var section: PatternSection {
    switch self {
    case .mvc, .mvvm, .mvp, .viper, .vip, .coordinator, .unidirectional: .ui
    case .dependencyInjection, .protocolOriented, .facadeModules, .repository, .factoryBuilder,
      .serviceVsSingleton, .decoupledLayers, .featureModules:
      .system
    case .delegate, .pubSub, .completionHandler, .promisesAsync, .concurrency: .callbacks
    case .declarative, .stateManagement: .swiftUI
    }
  }

  var info: PatternInfo {
    switch self {
    case .mvc:
      PatternInfo(
        title: "MVC", symbol: "rectangle.stack",
        oneLiner:
          "MVC (Model–View–Controller) is an architectural pattern that separates an application's data, presentation, and coordination logic. It is the traditional architectural pattern in UIKit-based iOS development.",
        whatItIs:
          "Views send actions to the controller (target-action, delegate). The model notifies the controller when it changes, and the controller updates the views. Views and models never talk directly.",
        whenToUse:
          "It's the starting pattern: UIKit's native shape and the baseline every other pattern refines. Keep it for simple screens with little state; once a screen has real presentation logic or flow, grow it into MVVM with a router.",
        tradeoff:
          "UIViewController also owns the view lifecycle, so logic drifts into it. Without a real model layer and a single source of truth, screens drift out of sync.",
        interviewLine:
          "In UIKit MVC the controller mediates between model and view, and UIViewController also owns the lifecycle, so responsibilities pile up there. A massive view controller means the model layer is missing. I move state and rules into model objects that screens observe and pull navigation into a router. At scale, that's MVVM with a router.",
        files: ["App/Patterns/UI/MVC/MVCNoteViewController.swift"])
    case .mvvm:
      PatternInfo(
        title: "MVVM (+ Router)", symbol: "square.split.2x1",
        oneLiner:
          "Move logic into a view model that never imports UIKit, then bind the view to it.",
        whatItIs:
          "ViewModel: state and decisions. Router: navigation. View controller: binding only.",
        whenToUse:
          "Screens with real rules (validation, formatting, loading states) that you want to unit test.",
        tradeoff:
          "In UIKit, bind with withObservationTracking (iOS 17+); on iOS 26 UIKit tracks @Observable automatically. Overkill for trivial screens.",
        interviewLine:
          "The test for MVVM: can I test canSave without a simulator? If yes, the arrow points the right way.",
        files: [
          "App/Patterns/UI/MVVM/NoteViewModel.swift",
          "App/Patterns/UI/MVVM/MVVMNoteViewController.swift",
          "App/Patterns/UI/MVVM/MVVMNoteRouter.swift",
        ])
    case .mvp:
      PatternInfo(
        title: "MVP (Passive View)", symbol: "rectangle.portrait.and.arrow.right",
        oneLiner:
          "The view is passive: it forwards events and obeys commands. The presenter holds all the logic.",
        whatItIs:
          "View ↔ Presenter through a protocol (MVPNoteView). The presenter pushes commands like setSaveEnabled into the view.",
        whenToUse:
          "UIKit screens where you want presenter tests with a fake view and no binding framework.",
        tradeoff:
          "Chatty view protocols that grow with every label. MVVM binds state instead of pushing commands.",
        interviewLine:
          "MVP pushes commands into a dumb view, and MVVM exposes state the view binds to. Both make logic testable without UIKit.",
        files: ["App/Patterns/UI/MVP/MVPNote.swift"])
    case .viper:
      PatternInfo(
        title: "VIPER", symbol: "square.grid.3x2",
        oneLiner:
          "Split one screen into View, Interactor, Presenter, Entity and Router, each talking through protocols.",
        whatItIs:
          "View renders. Presenter formats. Interactor runs business rules. Entity is data. Router navigates.",
        whenToUse:
          "Large teams on long-lived, complex screens where explicit boundaries prevent collisions.",
        tradeoff: "Many files and protocols per screen. Slow to change for small features.",
        interviewLine:
          "VIPER buys explicit boundaries with boilerplate. I usually get most of the value from MVVM plus a coordinator.",
        files: ["App/Patterns/UI/VIPER/NoteVIPER.swift"])
    case .vip:
      PatternInfo(
        title: "Clean Swift (VIP)", symbol: "arrow.triangle.2.circlepath",
        oneLiner:
          "View → Interactor → Presenter → View: data goes one way round a loop, as plain Request/Response/ViewModel structs.",
        whatItIs:
          "The View sends a Request to the Interactor (business logic), which passes a Response to the Presenter, which displays a ViewModel back on the View.",
        whenToUse:
          "Teams wanting VIPER-level boundaries with a one-way flow that's easy to test hop by hop.",
        tradeoff: "Three structs and three protocols per use case. Heavy for small screens.",
        interviewLine:
          "VIPER's view and presenter talk both ways. VIP makes it a one-way cycle, so each hop is a pure input-output test.",
        files: ["App/Patterns/UI/VIP/NoteVIP.swift"])
    case .coordinator:
      PatternInfo(
        title: "Coordinator / Routing", symbol: "arrow.triangle.branch",
        oneLiner:
          "Pull navigation out of view controllers. Screens report events and the coordinator decides what's next.",
        whatItIs:
          "A coordinator owns a UINavigationController and the flow. Each screen exposes callbacks like onNext instead of pushing other screens.",
        whenToUse:
          "Multi-step flows (onboarding, checkout, this thank-you wizard), deep links, A/B-tested flow orders.",
        tradeoff:
          "More objects to keep alive. You must manage child coordinators and their lifetimes.",
        interviewLine:
          "Screens shouldn't know what comes after them. The coordinator does, so I can reorder a flow without touching a screen.",
        files: ["App/Patterns/UI/Coordinator/ThanksFlowCoordinator.swift"])
    case .unidirectional:
      PatternInfo(
        title: "Unidirectional (TCA / Redux)", symbol: "arrow.right.circle",
        oneLiner:
          "State changes in exactly one place: a reducer that takes the current state and an action.",
        whatItIs:
          "The View sends Actions to a Store, which runs reduce(&state, action). Async work comes back as Effects that emit more Actions.",
        whenToUse:
          "Complex screens with many events and async work, where you want every state change traceable and testable.",
        tradeoff:
          "Ceremony for every event. Large app-wide stores need scoping, or every change re-renders too much.",
        interviewLine:
          "If every change goes through one reducer, I can replay a bug from its action log and test it without a UI.",
        files: ["App/Patterns/UI/Unidirectional/NoteFeature.swift"])
    case .dependencyInjection:
      PatternInfo(
        title: "Dependency Injection", symbol: "syringe",
        oneLiner: "Pass dependencies in, preferably through init, instead of reaching for .shared.",
        whatItIs:
          "An object receives what it needs from outside. Init injection makes it impossible to build the object without them.",
        whenToUse: "Always, for anything with side effects: storage, network, clock, analytics.",
        tradeoff:
          "Long initializers and plumbing. Solve that with a composition root, not a global.",
        interviewLine:
          "I inject through init at a single composition root. Tests pass a fake, and the app passes the real one.",
        files: [
          "App/Patterns/System/DependencyInjectionDemo.swift", "App/Shared/AppContainer.swift",
        ])
    case .protocolOriented:
      PatternInfo(
        title: "Protocol-Oriented Programming", symbol: "puzzlepiece.extension",
        oneLiner:
          "Define behavior as protocols with default implementations, then compose instead of subclassing.",
        whatItIs:
          "Protocols plus extensions give shared behavior to structs and enums. Generics (some P) keep it fast and type-safe.",
        whenToUse:
          "Shared behavior across unrelated types, and swappable dependencies for testing.",
        tradeoff:
          "Protocols with associated types and existentials (any P) add complexity and some runtime cost.",
        interviewLine:
          "Protocols flip the arrow. Both sides depend on the abstraction, and extensions give me defaults without a base class.",
        files: ["App/Patterns/System/ProtocolOrientedDemo.swift"])
    case .facadeModules:
      PatternInfo(
        title: "Facade & Modules", symbol: "building.columns",
        oneLiner:
          "Hide a messy subsystem behind one small API, inside a module whose internals the compiler protects.",
        whatItIs:
          "ThanksVault fronts storage and PumpkinPatchClient fronts RPC. Envelopes, transports and file I/O are internal to their Swift packages.",
        whenToUse:
          "Any subsystem with more than one moving part: networking, persistence, analytics, payments.",
        tradeoff: "A facade can become a god object. Keep it small and split it by capability.",
        interviewLine:
          "I put subsystems in Swift packages with one public facade. Access control enforces the boundary, so it's more than a convention.",
        files: [
          "Packages/PumpkinKit/Sources/PumpkinStorage/ThanksVault.swift",
          "Packages/PumpkinKit/Sources/PumpkinRPC/PumpkinPatchClient.swift",
        ])
    case .repository:
      PatternInfo(
        title: "Repository", symbol: "tray.2",
        oneLiner:
          "One collection-like API for your models that hides whether data came from cache, disk or network.",
        whatItIs:
          "ThanksRepository reads cache → disk, and writes disk first, then cache, then syncs remote. Callers just call notes() and save(_:).",
        whenToUse: "Offline-first apps, or any feature that reads from more than one source.",
        tradeoff:
          "Easy to grow into a god object. Cache invalidation and conflict rules still need explicit design.",
        interviewLine:
          "The repository decides the source of truth. For offline-first, local is the truth and the network is just sync.",
        files: ["App/Patterns/System/RepositoryDemo.swift"])
    case .factoryBuilder:
      PatternInfo(
        title: "Factory & Builder", symbol: "hammer",
        oneLiner:
          "A factory picks and wires the concrete type. A builder assembles a value step by step and validates once.",
        whatItIs:
          "NoteScreenFactory.make(.mvvm) returns a UIViewController with its dependencies set. ThankYouNoteBuilder chains to/saying/with and builds a valid note or nil.",
        whenToUse:
          "Factory: screens or objects needing dependencies the caller shouldn't know. Builder: multi-step or user-driven construction.",
        tradeoff:
          "In Swift, default arguments often replace a builder. A factory with a giant switch becomes a dumping ground.",
        interviewLine:
          "A factory keeps construction and dependencies in one place, and returns a fresh instance so nothing is shared by accident.",
        files: ["App/Patterns/System/FactoryBuilderDemo.swift"])
    case .serviceVsSingleton:
      PatternInfo(
        title: "Services vs Singletons", symbol: "1.circle",
        oneLiner:
          "A singleton answers 'how many exist?'. A service answers 'what do I depend on?'. Keep one instance, but inject it.",
        whatItIs:
          "Singletons are global access to one instance. A service is a dependency behind a protocol, passed in.",
        whenToUse:
          "Singletons are OK for system-owned services at the app's edges. Inject services everywhere logic lives.",
        tradeoff: "Hidden global state leaks between tests and makes order-dependent bugs.",
        interviewLine:
          "One instance is fine. Reaching for .shared from deep inside logic is what makes code untestable.",
        files: ["App/Patterns/System/ServiceVsSingletonDemo.swift"])
    case .decoupledLayers:
      PatternInfo(
        title: "Decoupled Layers", symbol: "square.3.layers.3d",
        oneLiner:
          "UI → Domain ← Data. The domain depends on nothing, and outer layers implement its protocols.",
        whatItIs:
          "PumpkinDomain defines entities and ports. PumpkinStorage and PumpkinRPC implement them. The app only talks to ports.",
        whenToUse:
          "Apps that will outlive their first backend, persistence choice or UI framework.",
        tradeoff: "More modules and protocols up front. Don't layer a weekend prototype.",
        interviewLine:
          "My test: could I swap disk storage for CloudKit without touching a view? If yes, the layers are real.",
        files: [
          "Packages/PumpkinKit/Package.swift",
          "Packages/PumpkinKit/Sources/PumpkinDomain/Domain.swift",
        ])
    case .featureModules:
      PatternInfo(
        title: "Feature Modules", symbol: "shippingbox",
        oneLiner:
          "Split each feature into a tiny interface module and an implementation module, wired at one composition root.",
        whatItIs:
          "ThanksHistoryInterface holds the protocol. ThanksHistory implements it with internal screens. Only AppContainer imports the implementation.",
        whenToUse:
          "Growing apps and teams: faster incremental builds, isolated preview apps, clear ownership.",
        tradeoff:
          "More Package.swift plumbing, and a cross-feature change touches several modules.",
        interviewLine:
          "Features depend on each other's interfaces, never implementations. That's what keeps builds fast and ownership clear as the team grows.",
        files: [
          "Packages/PumpkinKit/Sources/ThanksHistoryInterface/ThanksHistoryProviding.swift",
          "Packages/PumpkinKit/Sources/ThanksHistory/ThanksHistoryModule.swift",
          "App/Patterns/System/FeatureModulesDemo.swift",
        ])
    case .delegate:
      PatternInfo(
        title: "Delegate", symbol: "person.2",
        oneLiner:
          "One-to-one callback through a protocol, held weakly so parent and child don't retain each other.",
        whatItIs:
          "The picker defines PumpkinPickerDelegate. Its owner conforms and receives didPick. The picker never knows its owner's type.",
        whenToUse: "One listener with a few well-named events (UITableViewDelegate style).",
        tradeoff: "Boilerplate protocol. Only one listener. Forgetting weak causes a retain cycle.",
        interviewLine:
          "Delegates are for conversations: one listener and a clear contract. I always mark them weak.",
        files: ["App/Patterns/Callbacks/DelegateDemo.swift"])
    case .pubSub:
      PatternInfo(
        title: "Pub/Sub", symbol: "dot.radiowaves.left.and.right",
        oneLiner:
          "Publish an event once and any number of subscribers react, without the publisher knowing them.",
        whatItIs:
          "Combine subjects/publishers or NotificationCenter. Here, one 'note saved' event updates three independent widgets.",
        whenToUse:
          "Broadcasts: many listeners, loose coupling (sign-out, settings changed, note saved).",
        tradeoff:
          "You can't tell who's listening by reading code. Debugging and ordering get harder.",
        interviewLine: "Pub/sub for broadcasts, delegates for conversations.",
        files: ["App/Patterns/Callbacks/PubSubDemo.swift"])
    case .completionHandler:
      PatternInfo(
        title: "Completion Handlers", symbol: "arrow.uturn.backward",
        oneLiner:
          "\"Call me back when you're done.\" The rule is exactly once on every path, and nothing enforces it.",
        whatItIs: "An @escaping closure parameter called with a Result when async work finishes.",
        whenToUse: "Legacy and Objective-C APIs. Prefer async/await in new Swift code.",
        tradeoff:
          "Easy to call twice (duplicate work) or never (stuck spinner). Nesting becomes a pyramid.",
        interviewLine:
          "A completion handler is a promise with no enforcement. Forget a return and it fires twice.",
        files: ["App/Patterns/Callbacks/CompletionHandlerDemo.swift"])
    case .promisesAsync:
      PatternInfo(
        title: "Promises → async/await", symbol: "hourglass",
        oneLiner:
          "Futures made the callback contract an object, and async/await made it the language.",
        whatItIs:
          "Combine's Future is a one-shot promise. async functions return or throw exactly once. withCheckedThrowingContinuation bridges old callbacks.",
        whenToUse:
          "async/await for new code. Checked continuations to wrap callback APIs you can't rewrite.",
        tradeoff:
          "Continuations must resume exactly once. Checked ones trap on a double resume, and Unsafe ones are undefined behavior.",
        interviewLine:
          "I wrap legacy callbacks in withCheckedThrowingContinuation, so a double resume crashes in development instead of silently duplicating.",
        files: ["App/Patterns/Callbacks/PromisesAsyncDemo.swift"])
    case .concurrency:
      PatternInfo(
        title: "Swift 6 Concurrency", symbol: "bolt.horizontal",
        oneLiner:
          "Isolation instead of locks: actors and the main actor own state, Sendable values cross between them, and tasks form a cancellable tree.",
        whatItIs:
          "Every piece of mutable state belongs to one isolation domain (the main actor, an actor, or a single task). Crossing domains needs an await and a Sendable value, and the compiler checks it in Swift 6 language mode.",
        whenToUse:
          "All new async code. Use structured tasks (async let, task groups, .task) by default and unstructured Task {} only to bridge from synchronous code.",
        tradeoff:
          "Strict checking makes migrations noisy. Actor reentrancy means state can change across any await, and cancellation is cooperative, so you must check for it.",
        interviewLine:
          "Swift 6 turns data races into compile errors: state lives in one isolation domain, and only Sendable values cross. The bugs that remain are logical: reentrancy across awaits and forgotten cancellation. So I keep UI state on the main actor, cancel superseded work, and re-check invariants after every await.",
        files: ["App/Patterns/Callbacks/ConcurrencyDemo.swift"])
    case .declarative:
      PatternInfo(
        title: "Declarative UI (React lineage)", symbol: "function",
        oneLiner: "UI = f(state). Change the state and the framework works out what to redraw.",
        whatItIs:
          "Like React, SwiftUI views are cheap value descriptions recomputed from state. There's no imperative label.text = ...",
        whenToUse:
          "New UI on iOS 16/17+. Drop to UIKit via representables where SwiftUI falls short.",
        tradeoff:
          "Less control over exact update timing. Identity and state ownership mistakes cause subtle bugs.",
        interviewLine:
          "In SwiftUI I don't update views, I update state. The framework replaces the bindings I'd hand-write in UIKit.",
        files: ["App/Patterns/SwiftUI/DeclarativeDemo.swift"])
    case .stateManagement:
      PatternInfo(
        title: "State Management", symbol: "drop",
        oneLiner:
          "Every piece of state has one owner: @State, @Binding, @Environment or an @Observable model.",
        whatItIs:
          "@State is owned by this view. @Binding borrows from a parent. @Environment is handed down. An @Observable model holds shared app data.",
        whenToUse: "Ask 'who owns this?' before choosing a property wrapper.",
        tradeoff:
          "Duplicated sources of truth drift. Big global stores re-render too much without fine-grained observation.",
        interviewLine:
          "My first question is who owns this state. One source of truth, and everyone else borrows it.",
        files: ["App/Patterns/SwiftUI/StateManagementDemo.swift"])
    }
  }

  @MainActor @ViewBuilder
  func demo(container: AppContainer) -> some View {
    switch self {
    case .mvc:
      UIKitScreen { MVCNoteViewController(notes: container.notes, onSaved: container.didSave) }
    case .mvvm:
      UIKitScreen { MVVMModule.build(notes: container.notes, onSaved: container.didSave) }
    case .mvp:
      UIKitScreen {
        MVPNoteViewController(
          presenter: MVPNotePresenter(notes: container.notes, onSaved: container.didSave))
      }
    case .viper:
      UIKitScreen { NoteModule.build(notes: container.notes, onSaved: container.didSave) }
    case .vip:
      UIKitScreen {
        VIPNoteViewController.build(notes: container.notes, onSaved: container.didSave)
      }
    case .coordinator: CoordinatorDemoView()
    case .unidirectional: NoteFeatureView()
    case .dependencyInjection: DependencyInjectionDemo()
    case .protocolOriented: ProtocolOrientedDemo()
    case .facadeModules: FacadeDemo()
    case .repository: RepositoryDemo()
    case .factoryBuilder: FactoryBuilderDemo()
    case .serviceVsSingleton: ServiceVsSingletonDemo()
    case .decoupledLayers: DecoupledLayersDemo()
    case .featureModules: FeatureModulesDemo()
    case .delegate: UIKitScreen { DelegateHostViewController() }
    case .pubSub: PubSubDemo()
    case .completionHandler: CompletionHandlerDemo()
    case .promisesAsync: PromisesAsyncDemo()
    case .concurrency: ConcurrencyDemo()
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

/// Screens reachable from the home list that aren't a single pattern.
enum ExtraScreen: Hashable {
  case mvvmVsViper
  case walkthrough(DesignWalkthrough)
  case dailyDrill
  case interviewPrep
  case uiComparison
  case savedNotes
}

// MARK: - Home

struct PatternCatalogView: View {
  @Environment(AppContainer.self) private var container

  var body: some View {
    NavigationStack {
      PumpkinPatchView()
        .navigationTitle("SwiftPumpkin 🎃")
        // Keep the title crisp while the path scrolls under it.
        .legibleTitleBar()
        .reservesMiniPlayerSpace()
        .navigationDestination(for: PatternID.self) {
          PatternScreen(pattern: $0).reservesMiniPlayerSpace()
        }
        .navigationDestination(for: ExtraScreen.self) { screen in
          Group {
            switch screen {
            case .walkthrough(let walkthrough): WalkthroughScreen(walkthrough: walkthrough)
            case .dailyDrill: DailyDrillScreen()
            case .mvvmVsViper:
              ComparisonScreen(comparisons: [.mvvmRVsViper, .viperSplitsViewModel, .mvvmVsViper])
            case .interviewPrep: InterviewPrepScreen()
            case .uiComparison:
              ComparisonScreen(comparisons: [.uiPatterns, .drivers, .byTeamShape, .progression])
            case .savedNotes: SavedNotesView()
            }
          }
          .reservesMiniPlayerSpace()
        }
    }
    // The mini player floats above every screen while something is playing.
    .overlay(alignment: .bottom) {
      if container.audio.isActive {
        MiniPlayer(player: container.audio)
          .padding(.horizontal)
          .padding(.bottom, 4)
          .transition(.move(edge: .bottom).combined(with: .opacity))
      }
    }
    .animation(.snappy, value: container.audio.isActive)
    .tint(.orange)
  }
}

/// Reserves room at the bottom while the mini player is showing, so it never covers
/// content: scroll views, forms and UIKit-hosted demos all respect the extra safe area.
private struct MiniPlayerSpace: ViewModifier {
  @Environment(AppContainer.self) private var container

  func body(content: Content) -> some View {
    content.safeAreaPadding(.bottom, container.audio.isActive ? 72 : 0)
  }
}

/// iOS 26 replaces solid bars with a scroll-edge effect; a hard edge keeps the title
/// legible over busy content. Earlier systems get a solid bar background.
private struct LegibleTitleBar: ViewModifier {
  func body(content: Content) -> some View {
    if #available(iOS 26, *) {
      content.scrollEdgeEffectStyle(.hard, for: .top)
    } else {
      content.toolbarBackground(.visible, for: .navigationBar)
    }
  }
}

extension View {
  func reservesMiniPlayerSpace() -> some View { modifier(MiniPlayerSpace()) }
  func legibleTitleBar() -> some View { modifier(LegibleTitleBar()) }
}

struct PatternScreen: View {
  enum Tab: String, CaseIterable, Identifiable {
    case learn = "Learn"
    case inThisApp = "In this app"
    case interview = "Interview Q&A"
    var id: Self { self }
  }

  let pattern: PatternID
  @Environment(AppContainer.self) private var container
  @State private var tab: Tab = .learn

  var body: some View {
    VStack(spacing: 0) {
      Picker("Section", selection: $tab) {
        ForEach(Tab.allCases) { Text($0.rawValue).tag($0) }
      }
      .pickerStyle(.segmented)
      .padding(.horizontal)
      .padding(.bottom, 8)
      .accessibilityIdentifier("pattern.tabs")
      Divider()
      switch tab {
      case .learn:
        PatternLearnView(pattern: pattern) { withAnimation(.snappy) { tab = .inThisApp } }
      case .inThisApp:
        InThisAppView(pattern: pattern, demo: pattern.demo(container: container))
      case .interview:
        InterviewDeck(items: pattern.deck.map { DeckItem(pattern: pattern, card: $0) })
          .padding()
      }
    }
    .navigationTitle(pattern.info.title)
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItemGroup(placement: .topBarTrailing) {
        // Text plus icon: icons alone don't say what they do.
        Button("Listen", systemImage: "headphones", action: listen)
          .accessibilityIdentifier("listen.pattern")
        let isComplete = container.progress.isComplete(pattern)
        Button(
          isComplete ? "Mark not complete" : "Mark complete",
          systemImage: isComplete ? "checkmark.circle.fill" : "checkmark.circle",
          action: toggleComplete
        )
        .accessibilityIdentifier("complete.toggle")
      }
    }
    .labelStyle(.titleAndIcon)
    .sensoryFeedback(.success, trigger: container.progress.isComplete(pattern)) { _, new in new }
  }

  private func listen() {
    container.audio.play(AudioScript.lesson(for: pattern), title: "\(pattern.info.title) lesson")
  }

  private func toggleComplete() {
    withAnimation(.bouncy) { container.progress.toggleComplete(pattern) }
  }
}
