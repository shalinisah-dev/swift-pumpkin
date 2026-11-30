import Foundation

/// The follow-up an interviewer asks after your 30-second answer:
/// "Okay, and what bites you in practice?"
extension PatternID {
  var goDeeper: String {
    switch self {
    case .mvc:
      "How should view controllers talk to each other? The parent configures the child going down, and the child reports intent going up through a delegate or closure. Nobody reaches into another controller's views or state. `prepare(for:sender:)` breaks this because the source has to know its destination's type. That's exactly the coupling that later forces a coordinator."
    case .mvvm:
      "I expose display-ready state from the view model, like `var saveButtonTitle: String`, instead of the raw `Note`, so the view has no formatting decisions left to get wrong. Bindings don't need Combine, because an `@Observable` class or a closure is enough. I'd only bring in Combine when user input chains into debounced, cancellable network calls."
    case .mvp:
      "I'd make the view so passive it never updates itself: the presenter calls `view.setSaveEnabled(false)`, and the view only executes. That lets a fake view record every command, so tests cover display decisions without UIKit. The cost is a chatty protocol, so once it keeps growing I'd collapse related commands into one `render(_:)` call that takes a state struct."
    case .vip:
      "Each hop gets its own plain struct, `Request`, `Response` and `ViewModel`, which makes every stage a pure input-to-output test. I define them per use case, so each struct carries only what that action needs. The cost is struct count, so for purely visual actions I'd let the view controller handle them locally instead of creating three near-empty types."
    case .unidirectional:
      "I test the reducer directly: send an action and assert the exact new state. TCA's `TestStore` is exhaustive by default, so it fails if any state change or received action goes unasserted. Effects feed results back as actions instead of mutating state, which makes async work testable too. The cost is longer tests, so I'd keep exhaustive mode for feature tests and turn it off for broad integration tests."
    case .viper:
      "VIPER's weak spot shows when business workflows nest, because app state still follows the view tree. When login, onboarding and session each need their own scoped lifecycle, I'd route on business state instead: a tree of interactors where the view is optional and dependencies are scoped per node, and children report up through listener protocols. That's the RIBs approach, and I'd only take on its ceremony when those hierarchical workflows actually exist."
    case .coordinator:
      "Parents keep child coordinators in an array and remove them when the child reports that it's finished. Forget that and the child leaks, or it dies early if nobody retains it. Back-swipe skips your finish callback, so I'd watch `navigationController(_:didShow:animated:)` and release the child whose root was popped. Modeling each coordinator as a small state machine also makes a deep link a matter of setting state, then starting."
    case .dependencyInjection:
      "Default arguments make init injection nearly free: `init(fileManager: FileManager = .default)` lets production call `Loader()` while tests pass a fake. The catch is that the default ties the type to the live implementation, and call sites stop showing what they use. I use defaults for stable system types. I pass app services explicitly from the composition root, so the dependency graph stays readable in one place."
    case .protocolOriented:
      "I default to `some P` or generics in hot code, because the concrete type is known at compile time and the optimizer can specialize the calls. I use `any P` when the type genuinely varies at runtime, like mixed values in one array or a dependency swapped in tests. For an injected store doing disk or network work, the existential box is small next to the I/O it wraps, so I wouldn't make every view model generic over it."
    case .facadeModules:
      "A facade only holds while nothing reaches past it. Inside one target, `internal` can't stop a feature from calling the transport directly, so the boundary depends on review. I'd start with the logical facade, and move the subsystem into its own package once I see bypasses in review or more teams depend on it, because then only the facade is `public` and the compiler enforces it."
    case .repository:
      "I decide the source of truth first. For offline-first, I write locally, return success, then queue the change for sync. A failed sync stays in a durable queue and retries, so a user's save never fails just because the network did. That means each change needs an ID the server can deduplicate, because retries will send some changes twice. Callers still only see `notes()` and `save(_:)`."
    case .factoryBuilder:
      "I have `make()` return a new instance each time, and keep the truly shared pieces, like an image cache or `URLSession`, as stored properties of the factory. Sharing then becomes a decision visible in one place, instead of an accident of handing out one object. In Swift I reach for default arguments before a builder, and use a builder only for multi-step input or a public API."
    case .serviceVsSingleton:
      "Retrofit a singleton without a rewrite: define a small protocol (`protocol LogOutService`), conform with `extension UserManager: LogOutService {}`, and inject the protocol. Scope user data to a per-user object graph so logout drops it, rather than clearing a global cache that races with background saves."
    case .decoupledLayers:
      "Convert at the boundary. The storage layer maps managed objects or DTOs into plain domain structs, so the domain never imports a framework. If a Core Data type shows up in a view model, the layer already leaked."
    case .featureModules:
      "What bites is the interface module growing. Every type a feature exposes there becomes something other features compile against, so a careless change rebuilds them all and couples them again. I keep interfaces to protocols, IDs and small value types, and import implementations only at the composition root. I'd also check the dependency graph in CI, because one feature importing another's implementation quietly erodes the build-time win."
    case .delegate:
      "In Swift 6 the delegate bug that bites is isolation. A `@MainActor` view controller can't satisfy a nonisolated protocol requirement, so the conformance fails to compile. For my own UI protocols I mark the protocol `@MainActor`, which makes main-actor delivery part of the contract. Swift 6.2 also lets me write an isolated conformance, `extension Screen: @MainActor PickerDelegate`. For an SDK protocol that isn't annotated, a `@preconcurrency` conformance adds a runtime check that traps if the SDK calls off the main actor. I'd avoid sprinkling `MainActor.assumeIsolated` through every method."
    case .pubSub:
      "`NotificationCenter` calls observers synchronously on the posting thread. In Swift 6 the block observer is a `@Sendable` closure, so touching main-actor UI inside it won't compile, even with `queue: .main`. On iOS 26 I'd move to typed `NotificationCenter.MainActorMessage` types, which carry isolation and a typed payload. Before that, I'd iterate `notifications(named:)` inside a `.task`, so the subscription ends with the view. Block observers return a token, and the center keeps the block alive until you remove it."
    case .completionHandler:
      "Every path must call `completion` exactly once. Add `return` after each call, or use `defer` with a single result variable. A missed call is a stuck spinner and a double call is duplicate work. In plain callback code neither crashes, so both ship unnoticed. Bridge it through a checked continuation and a double call traps instead."
    case .promisesAsync:
      "A continuation knows nothing about cancellation. If the task is cancelled, the wrapped callback API keeps running, and the caller waits until it finishes. When the underlying API can be cancelled, I wrap the continuation in `withTaskCancellationHandler` and cancel the request from `onCancel`. That handler can run concurrently with the operation, so the request handle needs safe access, like a lock or a `Mutex`. I'd stay on checked continuations unless profiling proves the check matters."
    case .concurrency:
      "Reentrancy is the one that bites. An actor runs one job at a time, but at each `await` it can start another call, so a read-await-write can act on stale state. I keep the check and the mutation in one synchronous stretch, or store the in-flight `Task` so a second caller awaits it instead of starting a duplicate. With Swift 6.2 approachable concurrency, a nonisolated async function runs on the caller's actor. Heavy work called from the main actor stays there, so I'd mark it `@concurrent`."
    case .declarative:
      "`body` can run many times per change, so I keep it pure: no network calls, no sorting large arrays, no side effects. Async work goes in `.task`, which SwiftUI cancels when the view disappears. When the work depends on a value, I use `.task(id:)`, so a new value cancels the old task and starts a fresh one. Identity is the quieter bug, because each branch of an `if` has its own identity. An `.id(UUID())` makes a new one every render, which resets `@State` and restarts tasks."
    case .stateManagement:
      "`@Observable` records which properties a view reads during `body`, so only those changes invalidate it. `ObservableObject` fires `objectWillChange` for any `@Published` change, so every observing view re-evaluates. The catch is that only reads inside `body` are tracked, not reads in a closure or a `.task`. Outside SwiftUI, `withObservationTracking` calls `onChange` once, before the change, so you must re-register. On iOS 26, UIKit tracks reads in methods like `layoutSubviews` and updates automatically."
    }
  }
}
