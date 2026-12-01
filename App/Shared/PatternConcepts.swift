import SwiftUI

// The textbook architecture of every pattern, shown before how this app implements it.
// Layout: positions are fractions of a 1.2:1 canvas. Columns at x 0.21 / 0.5 / 0.79,
// rows at y 0.14 / 0.5 / 0.86. Solid arrows tell or call; dashed arrows report back.

private typealias N = ConceptDiagram.Node
private typealias E = ConceptDiagram.Edge
private typealias R = ConceptDiagram.Role

private func node(
  _ id: String, _ title: String, _ subtitle: String, _ x: Double, _ y: Double,
  _ tint: Color = .gray
) -> N {
  N(id: id, title: title, subtitle: subtitle, x: x, y: y, tint: tint)
}

private func call(
  _ from: String, _ to: String, _ label: String, at: (Double, Double), offset: Double = 0
) -> E {
  E(from: from, to: to, label: label, style: .command, offset: offset, labelAt: at)
}

private func reply(
  _ from: String, _ to: String, _ label: String, at: (Double, Double), offset: Double = 0
) -> E {
  E(from: from, to: to, label: label, style: .response, offset: offset, labelAt: at)
}

private func role(_ component: String, _ responsibility: String, _ examples: String) -> R {
  R(component: component, responsibility: responsibility, examples: examples)
}

extension PatternID {
  var concept: ConceptDiagram? {
    switch self {
    case .mvc:
      ConceptDiagram(
        nodes: [
          node("c", "Controller", "Coordinates everything", 0.5, 0.14),
          node("m", "Model", "Data + business logic", 0.21, 0.84, .blue),
          node("v", "View", "UI + rendering", 0.79, 0.84, .green),
        ],
        edges: [
          call("c", "m", "Updates", at: (0.13, 0.47), offset: 10),
          reply("m", "c", "Data", at: (0.42, 0.58), offset: 10),
          reply("v", "c", "Events", at: (0.58, 0.58), offset: -10),
          call("c", "v", "Renders", at: (0.87, 0.47), offset: -10),
        ],
        forbidden: [("m", "v")],
        caption: "In UIKit MVC, the Model and View don't communicate directly.",
        roles: [
          role(
            "Model", "Data, state, domain logic",
            "Structs, plus stores or services that load and save them"),
          role(
            "View", "Display information and capture interactions", "UIView, UILabel, UIButton"),
          role("Controller", "Handle events, coordinate model and view", "UIViewController"),
        ])

    case .mvvm:
      ConceptDiagram(
        nodes: [
          node("vc", "View + VC", "Lifecycle, binding", 0.21, 0.14, .green),
          node("vm", "ViewModel", "Presentation logic", 0.79, 0.14, .orange),
          node("r", "Router", "Navigation", 0.21, 0.86, .purple),
          node("m", "Model", "Domain + services", 0.79, 0.86, .blue),
        ],
        edges: [
          call("vc", "vm", "User actions", at: (0.5, 0.05), offset: -9),
          reply("vm", "vc", "State", at: (0.5, 0.25), offset: -9),
          call("vm", "m", "Calls", at: (0.9, 0.5), offset: -9),
          reply("m", "vm", "Data", at: (0.66, 0.5), offset: -9),
          call("vm", "r", "Route", at: (0.38, 0.55)),
        ],
        caption:
          "MVVM with a Router (MVVM-R): the view controller binds and forwards, the ViewModel decides, the Router navigates. Exact router ownership varies by codebase.",
        roles: [
          role(
            "Entity / Model", "Domain objects, data and domain behavior", "Structs, domain services"
          ),
          role(
            "ViewModel",
            "Presentation logic, state transformations, user actions, coordination with domain services",
            "@MainActor class, no UIKit"),
          role("View", "Layout, rendering and UI interactions", "UIView subclasses, SwiftUI View"),
          role(
            "ViewController", "UIKit lifecycle, bindings, event forwarding and view composition",
            "UIViewController"),
          role(
            "Router", "Navigation, screen construction and transitions",
            "Holds weak view controller"),
        ])

    case .viper:
      ConceptDiagram(
        nodes: [
          node("v", "View", "Displays, forwards", 0.21, 0.14, .green),
          node("p", "Presenter", "Formats, decides", 0.79, 0.14, .orange),
          node("r", "Router", "Navigation", 0.21, 0.86, .purple),
          node("i", "Interactor", "Use cases + Entities", 0.79, 0.86, .blue),
        ],
        edges: [
          reply("v", "p", "Events", at: (0.5, 0.05), offset: -9),
          call("p", "v", "Display", at: (0.5, 0.25), offset: -9),
          call("p", "i", "Use case", at: (0.95, 0.5), offset: -9),
          reply("i", "p", "Results", at: (0.62, 0.5), offset: -9),
          call("p", "r", "Navigate", at: (0.36, 0.55)),
        ],
        caption:
          "Every arrow is a protocol. Each module is assembled by a builder; back-references are weak.",
        roles: [
          role(
            "View", "Rendering, UIKit lifecycle, forwarding user interactions", "UIViewController"),
          role(
            "Interactor", "Business logic, use cases, coordinating domain services",
            "Class behind a protocol"),
          role(
            "Presenter", "Presentation logic, formatting, interpreting user actions",
            "Class, weak view"),
          role("Entity", "Domain models independent of presentation", "Structs"),
          role(
            "Router", "Navigation, transitions, screen construction", "Weak navigation controller"),
        ])

    case .coordinator:
      ConceptDiagram(
        nodes: [
          node("c", "CheckoutCoordinator", "Owns flow + nav stack", 0.5, 0.14, .purple),
          node("a", "CartVC", "Reports onCheckout", 0.20, 0.84, .green),
          node("b", "PaymentVC", "Reports onPaid", 0.80, 0.84, .green),
        ],
        edges: [
          call("c", "a", "builds, pushes", at: (0.12, 0.47), offset: 10),
          reply("a", "c", "onCheckout()", at: (0.42, 0.58), offset: 10),
          call("c", "b", "builds, pushes", at: (0.88, 0.47), offset: -10),
          reply("b", "c", "onPaid()", at: (0.58, 0.58), offset: -10),
        ],
        forbidden: [("a", "b")],
        caption:
          "CartVC never constructs or pushes PaymentVC, so CartVC needs none of PaymentVC's dependencies and can be reused in any flow.",
        roles: [
          role(
            "CheckoutCoordinator", "Builds screens, owns flow state and navigation transitions",
            "Holds UINavigationController + PresentationQueue"),
          role(
            "CartVC / PaymentVC", "Display UI and emit intent closures only",
            "onCheckout: () -> Void"),
          role(
            "Child coordinators", "Sub-flows retained by parent and released on pop/finish",
            "children: [ObjectIdentifier: AnyObject]"),
        ])

    case .dependencyInjection:
      ConceptDiagram(
        nodes: [
          node("root", "AppContainer", "Composition root", 0.20, 0.14, .purple),
          node("prod", "AnalyticsSDK", "Real service (prod)", 0.80, 0.14, .gray),
          node("proto", "AnalyticsTracking", "protocol track(_:)", 0.50, 0.50, .blue),
          node("use", "CheckoutVM", "init(analytics:)", 0.20, 0.86, .green),
          node("fake", "SpyAnalytics", "Fake (unit tests)", 0.80, 0.86, .orange),
        ],
        edges: [
          call("root", "prod", "creates", at: (0.50, 0.06)),
          call("root", "use", "injects via init", at: (0.14, 0.50)),
          call("use", "proto", "depends only on", at: (0.35, 0.72)),
          reply("prod", "proto", "conforms", at: (0.72, 0.30)),
          reply("fake", "proto", "conforms", at: (0.72, 0.72)),
        ],
        caption:
          "CheckoutVM only knows the AnalyticsTracking protocol, never the concrete SDK. AppContainer injects AnalyticsSDK in production, while unit tests pass SpyAnalytics with zero network calls.",
        roles: [
          role(
            "AppContainer", "Creates concrete services and passes them into init",
            "AppContainer, test setup"),
          role(
            "CheckoutVM", "Declares needs in init; never imports the SDK",
            "init(analytics: any AnalyticsTracking)"),
          role(
            "AnalyticsTracking", "The seam that lets prod and tests swap implementations",
            "protocol AnalyticsTracking: Sendable"),
          role(
            "Real vs. fake", "Swap AnalyticsSDK for SpyAnalytics without touching CheckoutVM",
            "AnalyticsSDK, SpyAnalytics"),
        ])

    case .protocolOriented:
      ConceptDiagram(
        nodes: [
          node("p", "RetryPolicy", "protocol + default impl", 0.5, 0.14, .blue),
          node("a", "ExponentialBackoff", "struct (uses default)", 0.20, 0.86, .green),
          node("b", "FixedDelay", "struct (overrides)", 0.80, 0.86, .green),
        ],
        edges: [
          reply("a", "p", "conforms", at: (0.18, 0.5)),
          reply("b", "p", "conforms", at: (0.82, 0.5)),
        ],
        caption:
          "Value types share behavior through RetryPolicy extensions without a base class. Call sites take `some RetryPolicy` for static dispatch.",
        roles: [
          role(
            "RetryPolicy", "Declares required methods for dynamic dispatch",
            "protocol RetryPolicy: Sendable"),
          role("Extension", "Shared default behavior for conformers", "extension RetryPolicy"),
          role(
            "Conformers", "Value types adopting or overriding behavior",
            "struct ExponentialBackoff, FixedDelay"),
          role(
            "Call site", "Prefer `some` (specialized) over `any` (existential box)",
            "func send(policy: some RetryPolicy)"
          ),
        ])

    case .facadeModules:
      ConceptDiagram(
        nodes: [
          node("c", "ChatFeature", "Imports ContactsModule", 0.5, 0.14, .green),
          node("f", "ContactsFacade", "public search(_:)", 0.5, 0.5, .orange),
          node("a", "CNContactStore", "internal framework", 0.20, 0.86, .gray),
          node("b", "SQLiteCache", "internal storage", 0.80, 0.86, .gray),
        ],
        edges: [
          call("c", "f", "search(query)", at: (0.74, 0.32)),
          call("f", "a", "fetches", at: (0.19, 0.62)),
          call("f", "b", "caches", at: (0.81, 0.62)),
        ],
        caption:
          "ContactsModule exports only ContactsFacade and domain errors. The compiler blocks ChatFeature from touching CNContactStore or SQLiteCache directly.",
        roles: [
          role(
            "ContactsFacade", "The single public API surface of the module",
            "public protocol ContactsFacade"),
          role(
            "CNContactStore / SQLiteCache", "Internal details free to change or swap",
            "internal types in ContactsModule"),
          role(
            "SwiftPM module", "Turns the boundary into a compile error", "ContactsModule target"),
        ])

    case .repository:
      ConceptDiagram(
        nodes: [
          node("c", "ChatVM", "Observes messages", 0.5, 0.14, .green),
          node("r", "MessageRepository", "actor · truth policy", 0.5, 0.5, .orange),
          node("l", "SQLiteStore", "Messages + outbox tx", 0.20, 0.86, .blue),
          node("rm", "ChatAPI", "Remote sync", 0.80, 0.86, .purple),
        ],
        edges: [
          call("c", "r", "messages() / send()", at: (0.78, 0.32)),
          call("r", "l", "atomic write", at: (0.18, 0.62)),
          call("r", "rm", "sync / pull", at: (0.82, 0.62)),
        ],
        caption:
          "ChatVM never knows whether data comes from SQLite or the network. MessageRepository owns atomic local+outbox writes and sync policy.",
        roles: [
          role(
            "MessageRepository", "Collection-like API + offline/online policy",
            "actor MessageRepository: MessageStoring"),
          role(
            "SQLiteStore", "Source of truth for fast reads and durable outbox",
            "WAL SQLite / GRDB / FMDB"),
          role("ChatAPI", "Remote transport mapped to domain structs", "URLSession / gRPC client"),
        ])

    case .factory:
      ConceptDiagram(
        nodes: [
          node("c", "LoginVC", "Passes raw text", 0.20, 0.14, .green),
          node("f", "UserIdentifierFactory", "Parses + normalizes", 0.80, 0.14, .orange),
          node("s", "AccountService", "lookup(any UserIdentifier)", 0.20, 0.86, .purple),
          node("k", "Email / Phone / Username", "Internal to Accounts", 0.80, 0.86, .blue),
        ],
        edges: [
          call("c", "f", "make(from:)", at: (0.5, 0.06)),
          call("f", "k", "picks the kind", at: (0.68, 0.5)),
          call("c", "s", "lookup(id)", at: (0.32, 0.5)),
        ],
        caption:
          "LoginVC passes raw text and gets back an any UserIdentifier. Only the Accounts module knows the concrete kinds, so adding one never touches a screen.",
        roles: [
          role(
            "UserIdentifierFactory", "Parses, normalizes and picks the concrete kind",
            "make(from:) -> any UserIdentifier"),
          role(
            "CheckoutFactory", "Holds shared services and builds fresh screens",
            "makeCheckout(cartID:) -> UIViewController"),
          role(
            "Static factory", "Named constructors for clear intent",
            "NoteStore.onDisk(), .inMemory()"),
        ])

    case .builder:
      ConceptDiagram(
        nodes: [
          node("v", "CheckoutVM", "placeOrder()", 0.20, 0.14, .green),
          node("b", "RequestBuilder", "Collects settings", 0.80, 0.14, .purple),
          node("e", "BuildError", "missingAuth / key", 0.20, 0.86, .red),
          node("r", "URLRequest", "Auth + key present", 0.80, 0.86, .blue),
        ],
        edges: [
          call("v", "b", ".post().auth()", at: (0.5, 0.06)),
          call("b", "r", "build()", at: (0.86, 0.5)),
          call("b", "e", "throws", at: (0.5, 0.5)),
        ],
        caption:
          "CheckoutVM chains what the request needs. build() returns a URLRequest only when auth is set and a POST carries an idempotency key; otherwise it throws.",
        roles: [
          role(
            "RequestBuilder", "Collects settings as modified copies of a struct",
            "RequestBuilder(\"orders\").post(order).auth(token)"),
          role(
            "build()", "The one place rules that span settings run",
            "func build(baseURL:) throws -> URLRequest"),
          role(
            "Struct with defaults", "The default when there are no cross-field rules",
            "Request(path: \"orders\", method: .post)"),
        ])

    case .serviceVsSingleton:
      ConceptDiagram(
        nodes: [
          node("a", "CheckoutVM", "Hidden dependency", 0.20, 0.14, .red),
          node("s", "DraftCache.shared", "Process-long (leaks)", 0.20, 0.86, .red),
          node("b", "CheckoutVM", "init(drafts:)", 0.80, 0.14, .green),
          node("p", "UserSession", "Owns DraftStoring", 0.80, 0.86, .green),
        ],
        edges: [
          call("a", "s", ".shared (global)", at: (0.33, 0.5)),
          call("b", "p", "injected (dropped on logout)", at: (0.67, 0.5)),
        ],
        caption:
          "One instance per user is fine; global .shared access is the bug. Scoping DraftStoring to UserSession drops all user state cleanly on logout.",
        roles: [
          role(
            "DraftCache.shared", "Global mutable state that breaks parallel tests and logout",
            "static let shared"),
          role(
            "DraftStoring", "Protocol boundary injected into init",
            "protocol DraftStoring: Sendable"),
          role(
            "UserSession", "Owns per-user services; released as a unit on logout",
            "App, session, or screen scope"),
        ])

    case .decoupledLayers:
      ConceptDiagram(
        nodes: [
          node("feat", "Feature Layer", "Chat, Feed, Checkout", 0.20, 0.14, .green),
          node("root", "CompositionRoot", "Wires DI + scopes", 0.80, 0.14, .purple),
          node("prod", "ProductPlatform", "Models, UI Kit, Ports", 0.50, 0.50, .blue),
          node("infra", "Platform / Infra", "Net, DB, Analytics", 0.50, 0.86, .gray),
        ],
        edges: [
          call("feat", "prod", "imports ports", at: (0.24, 0.34)),
          reply("infra", "prod", "implements ports", at: (0.71, 0.68)),
          call("root", "feat", "injects", at: (0.50, 0.06)),
          call("root", "infra", "builds adapters", at: (0.85, 0.50)),
        ],
        forbidden: [("feat", "infra")],
        caption:
          "Dependencies flow strictly downward: Features import ProductPlatform protocols only, Platform/Infra implements them with zero product knowledge, and CompositionRoot wires both via DI.",
        roles: [
          role(
            "Feature Layer", "Self-contained screens and flows; never imports Infra directly",
            "ChatFeature, FeedFeature, CheckoutFeature"),
          role(
            "ProductPlatform", "Shared product models, design system, and service protocols/facades",
            "AnalyticsTracking, MessageStoring, DesignSystem"),
          role(
            "Platform / Infra", "Zero product knowledge: networking, SQLite, analytics SDKs, logging",
            "URLSessionClient, SQLiteStore, AnalyticsSDK"),
          role(
            "CompositionRoot", "The only target importing both Features and Infra to wire DI scopes",
            "AppContainer, UserSession"),
        ])

    case .featureModules:
      ConceptDiagram(
        nodes: [
          node("root", "CompositionRoot", "Wires all Impls", 0.20, 0.14, .purple),
          node("impl", "ProfileImpl", "internal VCs + VM", 0.80, 0.14, .gray),
          node("a", "FeedImpl", "Needs Profile screen", 0.20, 0.86, .green),
          node("iface", "ProfileInterface", "ProfileBuilding only", 0.80, 0.86, .blue),
        ],
        edges: [
          call("root", "impl", "imports, builds", at: (0.5, 0.06)),
          call("root", "a", "injects builder", at: (0.35, 0.5)),
          call("a", "iface", "imports only", at: (0.5, 0.78)),
          reply("impl", "iface", "conforms", at: (0.67, 0.5)),
        ],
        caption:
          "FeedImpl imports ProfileInterface—never ProfileImpl—so editing ProfileImpl does not recompile FeedImpl. Only AppCompositionRoot wires both.",
        roles: [
          role(
            "ProfileInterface", "Tiny, stable public protocol module",
            "public protocol ProfileBuilding"),
          role(
            "ProfileImpl", "Internal screens and logic; fast incremental rebuilds",
            "ProfileBuilderImpl"),
          role(
            "AppCompositionRoot", "Wires concrete implementations at app launch", "AppContainer"),
        ])

    case .delegate:
      ConceptDiagram(
        nodes: [
          node("o", "NewChatVC", "Conforms to delegate", 0.5, 0.14, .green),
          node("d", "ContactPickerVC", "weak var delegate", 0.20, 0.86, .orange),
          node("p", "PickerDelegate", "AnyObject protocol", 0.80, 0.86, .blue),
        ],
        edges: [
          call("o", "d", "picker.delegate = self", at: (0.14, 0.47), offset: 10),
          reply("d", "o", "picker(_:didPick:)", at: (0.43, 0.58), offset: 10),
          reply("o", "p", "conforms", at: (0.80, 0.42)),
        ],
        caption:
          "ContactPickerVC holds NewChatVC through a weak AnyObject delegate protocol, preventing a retain cycle while supporting multiple related callbacks.",
        roles: [
          role(
            "ContactPickerVC", "Reports user actions through weak var delegate",
            "weak var delegate: (any ContactPickerDelegate)?"),
          role(
            "ContactPickerDelegate", "AnyObject protocol with sender-first methods",
            "picker(_:didPick:), pickerDidCancel(_:)"),
          role(
            "NewChatVC", "Conforms and handles picker outcomes",
            "Parent view controller or coordinator"),
        ])

    case .pubSub:
      ConceptDiagram(
        nodes: [
          node("pub", "AuthSession", "Emits .didLogout", 0.5, 0.14, .orange),
          node("ch", "AsyncStream", "Typed broadcast", 0.5, 0.5, .gray),
          node("s1", "CacheStore", "Wipes disk cache", 0.20, 0.86, .green),
          node("s2", "RootCoordinator", "Shows LoginVC", 0.80, 0.86, .green),
        ],
        edges: [
          call("pub", "ch", "yield(.didLogout)", at: (0.76, 0.32)),
          reply("ch", "s1", "delivers", at: (0.18, 0.62)),
          reply("ch", "s2", "delivers (@MainActor)", at: (0.82, 0.62)),
        ],
        caption:
          "AuthSession broadcasts .didLogout without knowing about CacheStore or RootCoordinator. UI subscribers hop to @MainActor and cancel on teardown.",
        roles: [
          role(
            "AuthSession", "Emits app-wide events without knowing listeners",
            "continuation.yield(.didLogout)"),
          role(
            "Channel", "Typed fan-out; prefer typed streams over userInfo dicts",
            "AsyncStream, MainActorMessage"),
          role(
            "Subscribers", "React independently and own their Task / token lifetime",
            "CacheStore, RootCoordinator"),
        ])

    case .completionHandler:
      ConceptDiagram(
        nodes: [
          node("c", "FeedVM", "Passes @escaping", 0.20, 0.5, .green),
          node("api", "LegacyImageAPI", "Calls completion once", 0.80, 0.5, .blue),
        ],
        edges: [
          call("c", "api", "fetch(url, completion:)", at: (0.5, 0.3), offset: -10),
          reply("api", "c", "Result<UIImage, Error>", at: (0.5, 0.7), offset: -10),
        ],
        caption:
          "LegacyImageAPI must invoke completion exactly once on every path—forgetting it hangs spinners, calling it twice corrupts state, and the compiler doesn't check.",
        roles: [
          role(
            "FeedVM", "Captures [weak self] and hops to @MainActor for UI",
            "api.fetch(url) { [weak self] result in }"),
          role(
            "LegacyImageAPI", "Documents callback queue and calls completion once",
            "@escaping (Result<UIImage, Error>) -> Void"),
        ])

    case .promisesAsync:
      ConceptDiagram(
        nodes: [
          node("c", "ProfileVM", "try await download()", 0.5, 0.14, .green),
          node("w", "Continuation", "Cancellation bridge", 0.5, 0.5, .orange),
          node("l", "URLSessionDataTask", "Legacy callback API", 0.5, 0.86, .blue),
        ],
        edges: [
          call("c", "w", "await / cancel", at: (0.24, 0.32), offset: 10),
          reply("w", "c", "returns or throws", at: (0.78, 0.32), offset: 10),
          call("w", "l", "resume() / cancel()", at: (0.24, 0.68), offset: 10),
          reply("l", "w", "resume(with:)", at: (0.77, 0.68), offset: 10),
        ],
        caption:
          "CheckedContinuation bridges legacy callbacks into async/await (trapping on double-resume), while withTaskCancellationHandler forwards cancellation to URLSessionDataTask.",
        roles: [
          role(
            "ProfileVM", "Calls async throws inside structured Task / async let",
            "try await download(from: url)"),
          role(
            "CheckedContinuation", "Enforces exactly-once resume and forwards cancellation",
            "withCheckedThrowingContinuation"),
          role(
            "URLSessionDataTask", "Underlying callback work cancelled on Task cancel",
            "task.cancel() in onCancel"),
        ])

    case .concurrency:
      ConceptDiagram(
        nodes: [
          node("main", "SearchVM", "@MainActor + Task", 0.20, 0.14, .green),
          node("actor", "actor ImageCache", "In-flight [URL: Task]", 0.80, 0.14, .blue),
          node("task", "Search Task", "Cancelled on keystroke", 0.20, 0.86, .orange),
          node("val", "Sendable DTO", "Immutable value type", 0.80, 0.86, .purple),
        ],
        edges: [
          call("main", "actor", "await image(for:)", at: (0.5, 0.05), offset: -9),
          reply("actor", "main", "Sendable result", at: (0.5, 0.25), offset: -9),
          call("main", "task", "starts / cancels", at: (0.38, 0.5)),
          reply("val", "actor", "crosses domains", at: (0.64, 0.5)),
        ],
        caption:
          "SearchVM owns UI state on @MainActor and cancels stale tasks; ImageCache isolates shared state in an actor; only Sendable values cross domains.",
        roles: [
          role(
            "@MainActor SearchVM", "UI state and anything touching UIKit or SwiftUI",
            "@MainActor @Observable"),
          role("actor ImageCache", "Shared mutable state off the main thread", "actor ImageCache"),
          role(
            "Sendable DTO", "Values safe to share across isolation domains",
            "value types, immutable final classes"),
          role(
            "Structured tasks", "Child work cancelled automatically with its parent",
            "async let, TaskGroup, .task"),
          role(
            "Unstructured Task", "Bridge from sync code; store handle and cancel",
            "task?.cancel(); task = Task { }"),
        ])

    case .declarative:
      ConceptDiagram(
        nodes: [
          node("s", "FeedModel", "@Observable state", 0.5, 0.14, .blue),
          node("b", "FeedView.body", "Pure function of state", 0.80, 0.86, .orange),
          node("ui", "Rendered List", "Diffed by item.id", 0.20, 0.86, .green),
        ],
        edges: [
          call("s", "b", "recomputes read props", at: (0.85, 0.45)),
          call("b", "ui", "diffs by identity", at: (0.5, 0.78)),
          reply("ui", "s", "tap mutates model", at: (0.15, 0.45)),
        ],
        caption:
          "FeedView.body is a pure description of FeedModel. Mutate state and SwiftUI diffs by structural and explicit identity—unstable IDs wipe @State.",
        roles: [
          role(
            "@Observable FeedModel", "Single source of truth you mutate",
            "@MainActor @Observable class"),
          role(
            "FeedView.body", "Cheap value recomputed often; keep I/O out", "struct FeedView: View"),
          role(
            "Identity", "What SwiftUI diffs to preserve @State and animate",
            "ForEach(posts, id: \\.id)"),
        ])

    case .stateManagement:
      ConceptDiagram(
        nodes: [
          node("p", "NoteEditorScreen", "@State owns model", 0.5, 0.14, .green),
          node("c", "NoteFormView", "@Bindable edits", 0.20, 0.86, .green),
          node("m", "NoteEditorModel", "@MainActor @Observable", 0.80, 0.86, .blue),
        ],
        edges: [
          call("p", "c", "passes model", at: (0.14, 0.47), offset: 10),
          reply("c", "p", "$model.message", at: (0.43, 0.58), offset: 10),
          call("p", "m", "@State owns lifetime", at: (0.82, 0.4)),
        ],
        caption:
          "NoteEditorScreen owns NoteEditorModel once with @State (cheap init) and passes it to NoteFormView via @Bindable or plain let—never duplicate @State in children.",
        roles: [
          role(
            "@State", "Owns view-local value or @Observable model lifetime",
            "@State private var model = NoteEditorModel()"),
          role(
            "@Binding / @Bindable", "Borrows read-write access from parent or model",
            "@Bindable var model: NoteEditorModel"),
          role(
            "@Environment", "Injects shared dependencies down a subtree",
            "@Environment(AppContainer.self)"),
          role(
            "@Observable", "Tracks stored var getters actually executed at runtime",
            "@MainActor @Observable class"),
        ])
    }
  }
}
