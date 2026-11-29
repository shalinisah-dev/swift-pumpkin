import Foundation

/// The follow-up an interviewer asks after your 30-second answer:
/// "Okay, and what bites you in practice?"
extension PatternID {
  var goDeeper: String {
    switch self {
    case .mvc:
      "How should view controllers talk to each other? The parent configures the child going down, and the child reports intent going up through a delegate or closure. Nobody reaches into another controller's views or state. `prepare(for:sender:)` breaks this because the source has to know its destination's type. That's exactly the coupling that later forces a coordinator."
    case .mvvm:
      "Expose UI state from the view model, not raw models: `var saveButtonTitle: String`, not `var note: ThankYouNote`. You don't need Combine for bindings. A closure or `@Observable` does it. Reach for Combine when UI input chains into debounced network calls."
    case .mvp:
      "Make the view so passive it never updates itself: the presenter calls `view.setSaveEnabled(false)`. Then you test the presenter with a fake view and no UIKit. The cost is a chatty view protocol that grows with every label."
    case .vip:
      "Each hop gets its own plain struct: `Request`, `Response`, `ViewModel`. That makes every stage a pure input-output test. Do it per use case, not per screen, or the struct count explodes."
    case .unidirectional:
      "Test the reducer, not the view: send an action, assert the exact new state. TCA's `TestStore` fails the test if you miss any state change. Effects return actions instead of mutating state, so async work is testable too."
    case .viper:
      "With dozens of teams, VIPER's weak spot is that app state follows the view tree. Route on business state instead: a tree of interactors where the view is optional, dependencies are scoped per node, and children report up through listener protocols. That's the RIBs architecture."
    case .coordinator:
      "Parents keep child coordinators in an array and remove them when the child calls back \"I'm done\". Forget that and the child leaks or dies early. Model each coordinator as a small state machine and deep links become \"set state, then start\"."
    case .dependencyInjection:
      "Use default arguments for zero-ceremony init injection: `init(fileManager: FileManager = .default)`. Production calls `Loader()` and tests pass a fake. Use property injection only where you don't own `init`, as with storyboard view controllers."
    case .protocolOriented:
      "Default to `some P`: the concrete type is fixed at compile time, so the optimizer can specialize and devirtualize calls (unspecialized generic code still goes through witness tables). Use `any P` only when you need mixed types in one collection. It adds an existential box and always dispatches dynamically."
    case .facadeModules:
      "A facade is only a boundary if the compiler enforces it. Put the subsystem in its own Swift package and keep everything except the facade `internal`. Otherwise someone will import the transport directly on a deadline."
    case .repository:
      "Decide the source of truth first. For offline-first, write locally, update the cache, then sync, and treat a failed sync as \"retry later\", not a failed save. Callers should only see `notes()` and `save(_:)`."
    case .factoryBuilder:
      "Have `make()` return a new instance every time instead of handing out one shared object. That removes a whole class of state leaking between screens or requests. In Swift, reach for default arguments before a builder; a builder earns its place for multi-step input."
    case .serviceVsSingleton:
      "Retrofit a singleton without a rewrite: define a small protocol (`protocol LogOutService`), conform with `extension UserManager: LogOutService {}`, and inject the protocol. Scope user data to a per-user object graph so logout drops it, rather than clearing a global cache that races with background saves."
    case .decoupledLayers:
      "Convert at the boundary. The storage layer maps managed objects or DTOs into plain domain structs, so the domain never imports a framework. If a Core Data type shows up in a view model, the layer already leaked."
    case .featureModules:
      "Split each feature into an interface module and an implementation module, and import implementations only at the composition root. Because other features compile against the small interface, changing an implementation rebuilds only that module, which is where the faster builds and per-feature preview apps come from. You pay in `Package.swift` plumbing and cross-module refactors."
    case .delegate:
      "If an answer is required, take a closure in `init` instead of an optional delegate, which allows a silent \"nobody's listening\". Name methods like UIKit does: `picker(_ picker: PumpkinPicker, didPick pumpkin: Pumpkin)`. Always declare `weak var delegate`."
    case .pubSub:
      "`NotificationCenter` delivers synchronously on the posting thread, so a UI observer may need to hop to the main actor. Block-based observers return a token you must keep and remove. Use pub/sub for broadcasts and delegates for one-to-one conversations."
    case .completionHandler:
      "Every path must call `completion` exactly once. Add `return` after each call, or use `defer` with a single result variable. A missed call is a stuck spinner and a double call is duplicate work. In plain callback code neither crashes, so both ship unnoticed. Bridge it through a checked continuation and a double call traps instead."
    case .promisesAsync:
      "Wrap callback APIs with `withCheckedThrowingContinuation`: a double resume traps and a leaked continuation logs. Switch to the unsafe variant only if profiling proves the check matters, because then a double resume is undefined behavior."
    case .concurrency:
      "Actor reentrancy: an actor runs one job at a time, but while a method awaits, other calls can run and change its state. Check invariants after every await, or keep the critical section synchronous. And a Task {} inherits the current actor. Under Swift 6.2's default, a nonisolated async function also runs on the caller's actor; only @concurrent moves CPU work off. Awaiting never blocks the main thread, but synchronous work inside the task does."
    case .declarative:
      "`body` runs often, so keep it pure: no network calls, no sorting big arrays, no side effects. Put async work in `.task` (cancelled automatically when the view goes away) and reactions in `.onChange`."
    case .stateManagement:
      "`@Observable` tracks the properties each view actually reads in `body`, so unrelated changes don't re-render it. `ObservableObject` fires `objectWillChange` for the whole object. Ask \"who owns this state?\" before choosing `@State`, `@Binding` or `@Environment`."
    }
  }
}
