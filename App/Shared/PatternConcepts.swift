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

    case .mvp:
      ConceptDiagram(
        nodes: [
          node("v", "View (passive)", "Displays, forwards events", 0.5, 0.14, .green),
          node("p", "Presenter", "All presentation logic", 0.5, 0.5, .orange),
          node("m", "Model", "Data + domain logic", 0.5, 0.86, .blue),
        ],
        edges: [
          reply("v", "p", "Events", at: (0.2, 0.32), offset: 10),
          call("p", "v", "Display commands", at: (0.81, 0.32), offset: 10),
          call("p", "m", "Calls", at: (0.27, 0.68), offset: 10),
          reply("m", "p", "Results", at: (0.73, 0.68), offset: 10),
        ],
        caption:
          "The presenter pushes commands through a view protocol. The view holds no state of its own.",
        roles: [
          role(
            "View", "Forward events, execute display commands",
            "UIViewController: NoteView protocol"),
          role(
            "Presenter", "Decide what to show, hold weak view", "Plain class, no UIKit"),
          role("Model", "Domain data, rules, services", "Structs, services"),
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

    case .vip:
      ConceptDiagram(
        nodes: [
          node("v", "View", "Sends Request", 0.5, 0.14, .green),
          node("i", "Interactor", "Business logic", 0.79, 0.86, .blue),
          node("p", "Presenter", "Formats output", 0.21, 0.86, .orange),
        ],
        edges: [
          call("v", "i", "Request", at: (0.85, 0.45)),
          call("i", "p", "Response", at: (0.5, 0.78)),
          call("p", "v", "ViewModel", at: (0.13, 0.45)),
        ],
        caption:
          "Data travels one way round the cycle, as plain structs. A Router handles navigation separately.",
        roles: [
          role("View", "Build Request from input, display ViewModel", "UIViewController"),
          role("Interactor", "Run business logic, emit Response", "Class + worker objects"),
          role("Presenter", "Turn Response into display-ready ViewModel", "Class"),
          role("Models", "One struct per hop", "Request, Response, ViewModel"),
        ])

    case .coordinator:
      ConceptDiagram(
        nodes: [
          node("c", "Coordinator", "Owns the flow", 0.5, 0.14, .purple),
          node("a", "Screen A", "Reports intent", 0.21, 0.84, .green),
          node("b", "Screen B", "Reports intent", 0.79, 0.84, .green),
        ],
        edges: [
          call("c", "a", "Creates, pushes", at: (0.11, 0.47), offset: 10),
          reply("a", "c", "onNext", at: (0.43, 0.58), offset: 10),
          call("c", "b", "Creates, pushes", at: (0.89, 0.47), offset: -10),
          reply("b", "c", "onFinish", at: (0.58, 0.58), offset: -10),
        ],
        forbidden: [("a", "b")],
        caption:
          "Screens never create or push each other. The coordinator decides what comes next.",
        roles: [
          role(
            "Coordinator", "Create screens, decide flow, own navigation",
            "Class holding UINavigationController"),
          role("Screen", "Display and report intent", "UIViewController with closures"),
          role("Child coordinators", "Sub-flows with their own lifetime", "Array in parent"),
        ])

    case .unidirectional:
      ConceptDiagram(
        nodes: [
          node("v", "View", "Renders State", 0.21, 0.14, .green),
          node("s", "Store", "Holds State", 0.79, 0.14, .orange),
          node("e", "Effect", "Async work", 0.21, 0.86, .purple),
          node("r", "Reducer", "(State, Action) → State", 0.79, 0.86, .blue),
        ],
        edges: [
          call("v", "s", "send(Action)", at: (0.5, 0.05), offset: -9),
          reply("s", "v", "State", at: (0.5, 0.25), offset: -9),
          call("s", "r", "reduce", at: (0.89, 0.5)),
          call("r", "e", "Effect", at: (0.5, 0.78)),
          reply("e", "s", "Action", at: (0.42, 0.5)),
        ],
        caption:
          "State changes in exactly one place. Side effects come back as actions, so every change is traceable.",
        roles: [
          role("State", "Single value describing the screen", "Struct, Equatable"),
          role("Action", "Everything that can happen", "Enum"),
          role("Reducer", "Pure function: state + action → new state", "static func reduce"),
          role("Effect", "Async work that emits actions", "async closure, TCA Effect"),
          role("Store", "Runs reducer, publishes state", "@Observable class"),
        ])

    case .dependencyInjection:
      ConceptDiagram(
        nodes: [
          node("root", "Composition root", "Builds the graph", 0.21, 0.14, .purple),
          node("impl", "Implementation", "Concrete type", 0.79, 0.14, .gray),
          node("use", "Consumer", "Uses an abstraction", 0.21, 0.86, .green),
          node("proto", "Protocol", "The contract", 0.79, 0.86, .blue),
        ],
        edges: [
          call("root", "impl", "Creates", at: (0.5, 0.06)),
          call("root", "use", "Injects via init", at: (0.4, 0.5)),
          call("use", "proto", "Uses", at: (0.5, 0.78)),
          reply("impl", "proto", "Conforms", at: (0.65, 0.5)),
        ],
        caption:
          "Only the composition root knows concrete types. Everything else receives what it needs.",
        roles: [
          role("Composition root", "Create and wire concrete objects", "AppContainer, App init"),
          role(
            "Consumer", "Declare needs in init, never reach out", "init(store: any NoteStoring)"),
          role("Protocol", "The seam tests and features swap", "protocol NoteStoring"),
          role("Implementation", "Real or fake behavior", "ThanksVault, InMemoryStore"),
        ])

    case .protocolOriented:
      ConceptDiagram(
        nodes: [
          node("p", "Protocol", "Requirements + default impls", 0.5, 0.14, .blue),
          node("a", "struct Card", "Conforms", 0.21, 0.86, .green),
          node("b", "struct Poem", "Conforms, overrides", 0.79, 0.86, .green),
        ],
        edges: [
          reply("a", "p", "Conforms", at: (0.18, 0.5)),
          reply("b", "p", "Conforms", at: (0.82, 0.5)),
        ],
        caption:
          "Behavior comes from protocol extensions, not a base class. Value types stay value types.",
        roles: [
          role("Protocol", "Declare requirements", "protocol ThanksFormatter"),
          role("Extension", "Default implementations", "extension ThanksFormatter"),
          role("Conformers", "Value types adopting behavior", "struct, enum"),
          role(
            "Generic use", "Static dispatch at call sites", "func render(_ f: some ThanksFormatter)"
          ),
        ])

    case .facadeModules:
      ConceptDiagram(
        nodes: [
          node("c", "App code", "Calls one API", 0.5, 0.14, .green),
          node("f", "Facade", "Public, small", 0.5, 0.5, .orange),
          node("a", "Subsystem A", "internal", 0.21, 0.86, .gray),
          node("b", "Subsystem B", "internal", 0.79, 0.86, .gray),
        ],
        edges: [
          call("c", "f", "send(note)", at: (0.73, 0.32)),
          call("f", "a", "Encodes", at: (0.2, 0.62)),
          call("f", "b", "Transports", at: (0.81, 0.62)),
        ],
        caption:
          "The module exports only the facade. The compiler stops anyone reaching the internals.",
        roles: [
          role("Facade", "The only public entry point", "PumpkinPatchClient, ThanksVault"),
          role("Subsystem", "Complex internals, free to change", "internal types in the package"),
          role("Module", "Enforces the boundary", "Swift package target"),
        ])

    case .repository:
      ConceptDiagram(
        nodes: [
          node("c", "Caller", "Asks for data", 0.5, 0.14, .green),
          node("r", "Repository", "Decides the source", 0.5, 0.5, .orange),
          node("l", "Local store", "Cache + disk", 0.21, 0.86, .blue),
          node("rm", "Remote API", "Sync", 0.79, 0.86, .purple),
        ],
        edges: [
          call("c", "r", "notes() / save()", at: (0.77, 0.32)),
          call("r", "l", "Read / write", at: (0.18, 0.62)),
          call("r", "rm", "Sync", at: (0.82, 0.62)),
        ],
        caption:
          "Callers never learn where data lives. The repository owns the source-of-truth policy.",
        roles: [
          role(
            "Repository", "Collection-like API, source-of-truth policy", "actor ThanksRepository"),
          role("Local store", "Fast reads, offline", "Memory cache, file, Core Data"),
          role("Remote", "Server of record or sync target", "RPC / HTTP client"),
        ])

    case .factoryBuilder:
      ConceptDiagram(
        nodes: [
          node("c", "Caller", "Wants an object", 0.21, 0.14, .green),
          node("f", "Factory", "Picks + wires type", 0.79, 0.14, .orange),
          node("b", "Builder", "Assembles step by step", 0.21, 0.86, .purple),
          node("o", "Product", "Returned as abstraction", 0.79, 0.86, .blue),
        ],
        edges: [
          call("c", "f", "make(.mvvm)", at: (0.5, 0.06)),
          call("f", "o", "Creates", at: (0.66, 0.5)),
          call("c", "b", ".to().saying()", at: (0.38, 0.5)),
          call("b", "o", "build()", at: (0.5, 0.78)),
        ],
        caption: "Callers never name concrete types or know the dependencies they need.",
        roles: [
          role("Factory", "Choose and assemble the concrete type", "NoteScreenFactory.make(_:)"),
          role("Builder", "Stepwise construction, validate once", "ThankYouNoteBuilder"),
          role("Static factory", "Named constructors", "ThanksVault.onDisk(), .inMemory()"),
        ])

    case .serviceVsSingleton:
      ConceptDiagram(
        nodes: [
          node("a", "Consumer", "Hidden dependency", 0.21, 0.14, .red),
          node("s", "Singleton", ".shared, global state", 0.21, 0.86, .red),
          node("b", "Consumer", "Declared dependency", 0.79, 0.14, .green),
          node("p", "Service protocol", "Injected instance", 0.79, 0.86, .green),
        ],
        edges: [
          call("a", "s", ".shared", at: (0.32, 0.5)),
          call("b", "p", "Injected", at: (0.68, 0.5)),
        ],
        caption:
          "One instance is fine. Reaching for it globally is the problem: hidden coupling and shared test state.",
        roles: [
          role("Singleton", "One global instance", "static let shared"),
          role("Service", "Capability behind a protocol", "protocol ThanksCounting"),
          role("Scope", "Who owns the instance's lifetime", "App, user session, screen"),
        ])

    case .decoupledLayers:
      ConceptDiagram(
        nodes: [
          node("ui", "UI layer", "Screens", 0.21, 0.14, .green),
          node("data", "Data layer", "Disk, network", 0.79, 0.14, .purple),
          node("d", "Domain", "Models, rules, ports", 0.5, 0.86, .blue),
        ],
        edges: [
          call("ui", "d", "Depends on", at: (0.18, 0.55)),
          reply("data", "d", "Implements ports", at: (0.84, 0.55)),
        ],
        forbidden: [("ui", "data")],
        caption: "Every arrow points at the domain. The domain imports nothing but Foundation.",
        roles: [
          role("Domain", "Entities, rules, protocols (ports)", "PumpkinDomain"),
          role("Data", "Adapters implementing ports", "PumpkinStorage, PumpkinRPC"),
          role("UI", "Screens talking to ports only", "App target"),
        ])

    case .featureModules:
      ConceptDiagram(
        nodes: [
          node("root", "App / root", "Wires everything", 0.21, 0.14, .purple),
          node("impl", "Feature B", "Implementation", 0.79, 0.14, .gray),
          node("a", "Feature A", "Uses B", 0.21, 0.86, .green),
          node("iface", "B Interface", "Protocol only", 0.79, 0.86, .blue),
        ],
        edges: [
          call("root", "impl", "Imports, builds", at: (0.5, 0.06)),
          call("root", "a", "Injects B", at: (0.36, 0.5)),
          call("a", "iface", "Imports", at: (0.5, 0.78)),
          reply("impl", "iface", "Conforms", at: (0.65, 0.5)),
        ],
        caption:
          "Features depend on each other's interfaces, never implementations. Only the root sees both.",
        roles: [
          role("Interface module", "Tiny, stable contract", "ThanksHistoryInterface"),
          role("Implementation module", "Screens and logic, internal", "ThanksHistory"),
          role("Composition root", "The one place implementations meet", "AppContainer"),
        ])

    case .delegate:
      ConceptDiagram(
        nodes: [
          node("o", "Owner", "Conforms to protocol", 0.5, 0.14, .green),
          node("d", "Delegating object", "weak var delegate", 0.21, 0.86, .orange),
          node("p", "Delegate protocol", "AnyObject", 0.79, 0.86, .blue),
        ],
        edges: [
          call("o", "d", "Sets delegate", at: (0.13, 0.47), offset: 10),
          reply("d", "o", "didPick(_:)", at: (0.43, 0.58), offset: 10),
          reply("o", "p", "Conforms", at: (0.8, 0.42)),
        ],
        caption: "One-to-one callbacks through a protocol, held weakly to avoid a retain cycle.",
        roles: [
          role("Delegating object", "Ask or tell its delegate", "weak var delegate"),
          role(
            "Protocol", "The conversation's contract", "protocol PumpkinPickerDelegate: AnyObject"),
          role("Owner", "Conforms and answers", "Parent view controller"),
        ])

    case .pubSub:
      ConceptDiagram(
        nodes: [
          node("pub", "Publisher", "Emits events", 0.5, 0.14, .orange),
          node("ch", "Channel", "Subject / center", 0.5, 0.5, .gray),
          node("s1", "Subscriber", "Reacts", 0.21, 0.86, .green),
          node("s2", "Subscriber", "Reacts", 0.79, 0.86, .green),
        ],
        edges: [
          call("pub", "ch", "send(event)", at: (0.75, 0.32)),
          reply("ch", "s1", "Delivers", at: (0.18, 0.62)),
          reply("ch", "s2", "Delivers", at: (0.82, 0.62)),
        ],
        caption: "The publisher never knows who is listening, or how many.",
        roles: [
          role("Publisher", "Emit events", "subject.send(_:), post(name:)"),
          role("Channel", "Fan out to subscribers", "PassthroughSubject, NotificationCenter"),
          role("Subscriber", "React, own its subscription", "sink + AnyCancellable, for await"),
        ])

    case .completionHandler:
      ConceptDiagram(
        nodes: [
          node("c", "Caller", "Continues later", 0.21, 0.5, .green),
          node("api", "Async API", "Does work", 0.79, 0.5, .blue),
        ],
        edges: [
          call("c", "api", "send(_:completion:)", at: (0.5, 0.3), offset: -10),
          reply("api", "c", "completion(Result)", at: (0.5, 0.7), offset: -10),
        ],
        caption: "The contract is \"exactly once, on every path\", and nothing enforces it.",
        roles: [
          role("Caller", "Pass a closure, continue inside it", "API call with trailing closure"),
          role("Callee", "Call completion exactly once", "@escaping (Result<T, Error>) -> Void"),
        ])

    case .promisesAsync:
      ConceptDiagram(
        nodes: [
          node("c", "Caller", "try await", 0.5, 0.14, .green),
          node("w", "Continuation", "Bridges callback", 0.5, 0.5, .orange),
          node("l", "Legacy API", "Completion handler", 0.5, 0.86, .blue),
        ],
        edges: [
          call("c", "w", "await", at: (0.25, 0.32), offset: 10),
          reply("w", "c", "returns / throws", at: (0.79, 0.32), offset: 10),
          call("w", "l", "Calls", at: (0.27, 0.68), offset: 10),
          reply("l", "w", "resume(with:)", at: (0.76, 0.68), offset: 10),
        ],
        caption:
          "The compiler guarantees an async function returns once. The continuation enforces it at the bridge.",
        roles: [
          role("async function", "Returns or throws exactly once", "func send() async throws"),
          role("Continuation", "Wrap a callback API", "withCheckedThrowingContinuation"),
          role("Future", "One-shot value object (Combine)", "Future<Output, Failure>"),
        ])

    case .concurrency:
      ConceptDiagram(
        nodes: [
          node("main", "Main actor", "UI state", 0.21, 0.14, .green),
          node("actor", "Actor", "Isolated state", 0.79, 0.14, .blue),
          node("task", "Task tree", "Cancellable work", 0.21, 0.86, .orange),
          node("val", "Sendable values", "Cross boundaries", 0.79, 0.86, .purple),
        ],
        edges: [
          call("main", "actor", "await call", at: (0.5, 0.05), offset: -9),
          reply("actor", "main", "result", at: (0.5, 0.25), offset: -9),
          call("main", "task", "starts, cancels", at: (0.4, 0.5)),
          reply("val", "actor", "only Sendable", at: (0.62, 0.5)),
        ],
        caption:
          "Each piece of state has one isolation domain. Crossing domains takes an await and a Sendable value, checked at compile time.",
        roles: [
          role(
            "@MainActor", "UI state and anything touching UIKit or SwiftUI",
            "@MainActor @Observable"),
          role("actor", "Shared mutable state off the main thread", "actor ThanksRepository"),
          role("Sendable", "Values safe to share across domains", "value types, immutable final classes"),
          role(
            "Structured tasks", "Child work that's cancelled with its parent",
            "async let, TaskGroup, .task"),
          role(
            "Unstructured Task", "Bridge from sync code; you own cancellation",
            "Task { }, stored handle"),
        ])

    case .declarative:
      ConceptDiagram(
        nodes: [
          node("s", "State", "Source of truth", 0.5, 0.14, .blue),
          node("b", "body", "UI = f(state)", 0.79, 0.86, .orange),
          node("ui", "Rendered UI", "Diffed by SwiftUI", 0.21, 0.86, .green),
        ],
        edges: [
          call("s", "b", "Recompute", at: (0.85, 0.45)),
          call("b", "ui", "Render", at: (0.5, 0.78)),
          reply("ui", "s", "Events mutate state", at: (0.15, 0.45)),
        ],
        caption:
          "You never update views. You change state, and the framework works out what to redraw.",
        roles: [
          role("State", "The only thing you mutate", "@State, @Observable"),
          role("View value", "Cheap description, recomputed often", "struct: View"),
          role("Identity", "What SwiftUI diffs against", "Structural identity, .id(_:)"),
        ])

    case .stateManagement:
      ConceptDiagram(
        nodes: [
          node("p", "Parent view", "@State owns", 0.5, 0.14, .green),
          node("c", "Child view", "@Binding borrows", 0.21, 0.86, .green),
          node("m", "Model", "@Observable, shared", 0.79, 0.86, .blue),
        ],
        edges: [
          call("p", "c", "$value", at: (0.12, 0.47), offset: 10),
          reply("c", "p", "Writes back", at: (0.42, 0.58), offset: 10),
          call("p", "m", "Owns, passes down", at: (0.82, 0.4)),
        ],
        caption: "Every piece of state has exactly one owner. Everyone else borrows it.",
        roles: [
          role("@State", "View-owned value or model lifetime", "@State private var draft"),
          role("@Binding", "Read-write borrow from a parent", "@Binding var selection"),
          role("@Environment", "Handed down the tree", "@Environment(AppContainer.self)"),
          role(
            "@Observable", "Shared model, per-property tracking", "@MainActor @Observable class"),
        ])
    }
  }
}
