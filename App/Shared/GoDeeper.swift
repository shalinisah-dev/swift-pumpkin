import Foundation

/// One non-obvious, practitioner-sourced point per pattern, credited.
/// These are the follow-up answers that separate "knows the acronym" from "has shipped it".
extension PatternID {
  var goDeeper: (point: String, source: String) {
    switch self {
    case .mvc:
      (
        "The deeper MVC problem isn't size. A list controller that builds and presents its own detail screen has to know its context, and prepareForSegue has the same flaw. Patterns that leave UIKit's conventions pay extra on every OS release.",
        "Dave DeLong, \"A Better MVC\" (2017)"
      )
    case .mvvm:
      (
        "A view model exposes UI state, not domain data. Combine isn't required for bindings; it earns its keep when you chain UI input down to network calls.",
        "Rui Peres, \"MVVM with Combine\", Kodeco (2019)"
      )
    case .mvp:
      (
        "Passive View strips the widgets of logic, even of updating themselves, so the presenter can be tested without the UI framework. The price is a presenter that does all the populating by hand.",
        "Martin Fowler, \"Passive View\" (2006)"
      )
    case .vip:
      (
        "Clean Swift applies Uncle Bob's Clean Architecture to iOS one use case at a time. The CleanStore sample builds a whole create-order flow through the cycle, so read it to see where routing and data passing go.",
        "Clean-Swift, CleanStore sample app (GitHub)"
      )
    case .unidirectional:
      (
        "TCA models a feature as state, actions, a reducer and effects, and its TestStore makes you assert every state change an action causes. Missed changes fail the test.",
        "Point-Free, The Composable Architecture (GitHub); objc.io, App Architecture (2018)"
      )
    case .viper:
      (
        "Keep persistence types out of interactors: a data manager converts NSManagedObject into plain structs at the boundary. The letters aren't a build order either, so start from the Entity.",
        "Gilbert & Stoll, objc.io #13 (2014); Michael Katz, Kodeco (2020)"
      )
    case .coordinator:
      (
        "Parents keep child coordinators in an array and remove them when the child reports it finished. That callback is the whole lifecycle. Each coordinator maps neatly onto a state machine.",
        "Soroush Khanlou, \"The Coordinator\" (2015)"
      )
    case .dependencyInjection:
      (
        "Default arguments give you init injection with zero ceremony: FileLoader() in production, FileLoader(fileManager: mock) in tests. Use property injection only where you don't own init, as with storyboard view controllers.",
        "John Sundell, \"Different flavors of DI in Swift\" (2017)"
      )
    case .protocolOriented:
      (
        "`some P` is resolved at compile time (static dispatch). A heterogeneous [any P] needs an existential box. Reach for `some` by default and `any` when you truly need mixed types.",
        "WWDC 2015 #408; WWDC 2022 \"Embrace Swift generics\""
      )
    case .facadeModules:
      (
        "A facade is only a boundary if the compiler enforces it. Put the subsystem in its own Swift package so its internals are `internal`. Otherwise it's a suggestion.",
        "Swift Package Manager docs; see PumpkinKit in this repo"
      )
    case .repository:
      (
        "A repository mediates between the domain and data mapping, behaving like an in-memory collection of domain objects. Query logic lives behind it, not in callers.",
        "Hieatt & Mee, \"Repository\", in Fowler's PoEAA catalog (2003)"
      )
    case .factoryBuilder:
      (
        "Make a factory return a new instance per operation instead of reusing one shared object. That removes a whole class of shared-mutable-state bugs between requests.",
        "John Sundell, \"Using the factory pattern to avoid shared state\" (2017); Kodeco, Design Patterns by Tutorials"
      )
    case .serviceVsSingleton:
      (
        "You can retrofit a singleton without a rewrite: define a small protocol (e.g. LogOutService), add `extension UserManager: LogOutService {}`, and inject the protocol. An optional currentUser is often a symptom of global state.",
        "John Sundell, \"Avoiding singletons in Swift\" (2017)"
      )
    case .decoupledLayers:
      (
        "Convert at the boundary: outer layers translate their types (managed objects, DTOs) into domain structs, so the domain never imports a framework.",
        "Gilbert & Stoll, objc.io #13 (2014)"
      )
    case .featureModules:
      (
        "isowords splits client and server into 86 modules. The payoff is faster builds, stable SwiftUI previews and an App Clip small enough to ship, plus preview apps that build one feature alone.",
        "Point-Free, isowords README (GitHub)"
      )
    case .delegate:
      (
        "An optional delegate creates an ambiguous 'nobody's listening' state. If a decision is required, take a closure in init instead. Convention: prefix methods with the delegating type and pass the delegator first.",
        "John Sundell, \"Delegation in Swift\" (2018)"
      )
    case .pubSub:
      (
        "NotificationCenter delivers synchronously on the posting thread, so a UI observer may need to hop to main. Block observers return a token you must keep and remove.",
        "Mattt, NSHipster \"NSNotification & NSNotificationCenter\""
      )
    case .completionHandler:
      (
        "Unsafe continuations make a double resume undefined behavior. A never-resumed continuation leaks the suspended task. Checked continuations catch both.",
        "SE-0300, Continuations"
      )
    case .promisesAsync:
      (
        "CheckedContinuation traps on a second resume and logs if one leaks. Prefer it over Unsafe* unless profiling proves the check matters.",
        "SE-0300; Apple docs, CheckedContinuation"
      )
    case .declarative:
      (
        "Views are cheap value descriptions, so body runs often. Keep it pure and move side effects to .task / .onChange.",
        "WWDC 2019 \"Introducing SwiftUI\"; react.dev \"Thinking in React\""
      )
    case .stateManagement:
      (
        "@Observable tracks the properties each view actually reads during body, so unrelated changes don't re-render it. That's a real difference from ObservableObject's whole-object objectWillChange.",
        "SE-0395 Observation; WWDC 2023 \"Discover Observation in SwiftUI\""
      )
    }
  }
}
