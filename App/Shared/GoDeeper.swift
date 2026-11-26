import Foundation

/// One non-obvious, practitioner-sourced point per pattern, credited.
/// These are the follow-up answers that separate "knows the acronym" from "has shipped it".
extension PatternID {
    var goDeeper: (point: String, source: String) {
        switch self {
        case .mvc:
            ("The deeper MVC problem isn't size. A list controller that builds and presents its own detail screen has to know its context, and prepareForSegue has the same flaw. Patterns that leave UIKit's conventions pay extra on every OS release.",
             "Dave DeLong, \"A Better MVC\" (2017)")
        case .mvvm:
            ("A view model exposes UI state, not domain data. Combine isn't required for bindings; it earns its keep when you chain UI input down to network calls.",
             "Rui Peres, \"MVVM with Combine\", Kodeco (2019)")
        case .viper:
            ("Keep persistence types out of interactors: a data manager converts NSManagedObject into plain structs at the boundary. The letters aren't a build order either, so start from the Entity.",
             "Gilbert & Stoll, objc.io #13 (2014); Michael Katz, Kodeco (2020)")
        case .coordinator:
            ("Parents keep child coordinators in an array and remove them when the child reports it finished. That callback is the whole lifecycle. Each coordinator maps neatly onto a state machine.",
             "Soroush Khanlou, \"The Coordinator\" (2015)")
        case .dependencyInjection:
            ("Default arguments give you init injection with zero ceremony: FileLoader() in production, FileLoader(fileManager: mock) in tests. Use property injection only where you don't own init, as with storyboard view controllers.",
             "John Sundell, \"Different flavors of DI in Swift\" (2017)")
        case .protocolOriented:
            ("`some P` is resolved at compile time (static dispatch). A heterogeneous [any P] needs an existential box. Reach for `some` by default and `any` when you truly need mixed types.",
             "WWDC 2015 #408; WWDC 2022 \"Embrace Swift generics\"")
        case .facadeModules:
            ("A facade is only a boundary if the compiler enforces it. Put the subsystem in its own Swift package so its internals are `internal`. Otherwise it's a suggestion.",
             "Swift Package Manager docs; see PumpkinKit in this repo")
        case .serviceVsSingleton:
            ("You can retrofit a singleton without a rewrite: define a small protocol (e.g. LogOutService), add `extension UserManager: LogOutService {}`, and inject the protocol. An optional currentUser is often a symptom of global state.",
             "John Sundell, \"Avoiding singletons in Swift\" (2017)")
        case .decoupledLayers:
            ("Convert at the boundary: outer layers translate their types (managed objects, DTOs) into domain structs, so the domain never imports a framework.",
             "Gilbert & Stoll, objc.io #13 (2014)")
        case .delegate:
            ("An optional delegate creates an ambiguous 'nobody's listening' state. If a decision is required, take a closure in init instead. Convention: prefix methods with the delegating type and pass the delegator first.",
             "John Sundell, \"Delegation in Swift\" (2018)")
        case .pubSub:
            ("NotificationCenter delivers synchronously on the posting thread, so a UI observer may need to hop to main. Block observers return a token you must keep and remove.",
             "Mattt, NSHipster \"NSNotification & NSNotificationCenter\"")
        case .completionHandler:
            ("Unsafe continuations make a double resume undefined behavior. A never-resumed continuation leaks the suspended task. Checked continuations catch both.",
             "SE-0300, Continuations")
        case .promisesAsync:
            ("CheckedContinuation traps on a second resume and logs if one leaks. Prefer it over Unsafe* unless profiling proves the check matters.",
             "SE-0300; Apple docs, CheckedContinuation")
        case .declarative:
            ("Views are cheap value descriptions, so body runs often. Keep it pure and move side effects to .task / .onChange.",
             "WWDC 2019 \"Introducing SwiftUI\"; react.dev \"Thinking in React\"")
        case .stateManagement:
            ("@Observable tracks the properties each view actually reads during body, so unrelated changes don't re-render it. That's a real difference from ObservableObject's whole-object objectWillChange.",
             "SE-0395 Observation; WWDC 2023 \"Discover Observation in SwiftUI\"")
        }
    }
}
