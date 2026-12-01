<p align="center"><img src="App/Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="128" alt="SwiftPumpkin icon: a pumpkin carved with { }"></p>

# SwiftPumpkin 🎃

**Learn it on the web:** [swiftpumpkin.swadharma.ai](https://swiftpumpkin.swadharma.ai) · A [Swadharma Labs](https://swadharmalabs.ai) project.

**A Swift design-patterns refresher you can run.** One tiny feature, *write a thank-you note and pick a pumpkin*, is built 20 ways: MVC, MVVM, VIPER, Coordinator, DI, protocols, facades, repository, factory, builder, services vs singletons, decoupled layers, feature modules, delegates, pub/sub, completion handlers, promises → async/await, Swift concurrency, declarative UI (with UIKit/SwiftUI interop), and state management.

Every lesson pairs a **diagram using real iOS types** with **Before/After Swift 6 code**, what the pattern costs, and when to skip it—useful for specs, design reviews, refactors, or interview prep. One tap in the app opens a **self-playing deck of cards** to practice explaining trade-offs out loud.

## Run it (≈1 minute)

Requirements: Xcode 16+ (tested on Xcode 26.2), iOS 17+ simulator.

```bash
git clone https://github.com/shalinisah-dev/swift-pumpkin.git
cd swift-pumpkin
open SwiftPumpkin.xcodeproj
```

Pick any iPhone simulator and press **⌘R**. There's no signing, no network and no dependencies to install.

### Verify it yourself

```bash
# 13 unit tests across domain, storage, RPC, and feature modules (macOS, no simulator)
cd Packages/PumpkinKit && swift test
```

```bash
# UI tests: opens all 20 pattern screens and their diagrams, flips an interview card, saves a note, reproduces the double-callback bug
xcodebuild test -project SwiftPumpkin.xcodeproj -scheme SwiftPumpkin \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

(Use any simulator name from `xcrun simctl list devices`.)

## The one question behind every pattern

> **Which way does the arrow point?**

Every pattern here decides who is allowed to know about whom. Stable things (your model and your rules) shouldn't depend on volatile things (screens, disks, networks). When an arrow points the wrong way, flip it with a protocol and pass the dependency in.

## Map: pattern → code

| # | Pattern | Where | Try this in the app |
|---|---|---|---|
| **UI** ||||
| 1 | MVC | [`MVCNoteViewController.swift`](App/Patterns/UI/MVC/MVCNoteViewController.swift) | One class does it all, and at this size that's the right trade |
| 2 | MVVM | [`NoteViewModel.swift`](App/Patterns/UI/MVVM/NoteViewModel.swift) · [`MVVMNoteViewController.swift`](App/Patterns/UI/MVVM/MVVMNoteViewController.swift) | The view model never imports UIKit |
| 3 | VIPER | [`NoteVIPER.swift`](App/Patterns/UI/VIPER/NoteVIPER.swift) | Save, and the *Router* shows the alert |
| 4 | Coordinator | [`ThanksFlowCoordinator.swift`](App/Patterns/UI/Coordinator/ThanksFlowCoordinator.swift) | 3-step flow; screens never push each other |
| **System architecture** ||||
| 5 | Protocol-oriented | [`ProtocolOrientedDemo.swift`](App/Patterns/System/ProtocolOrientedDemo.swift) | 3 formatters, 1 protocol extension |
| 6 | Dependency injection | [`DependencyInjectionDemo.swift`](App/Patterns/System/DependencyInjectionDemo.swift) · [`AppContainer.swift`](App/Shared/AppContainer.swift) | Swap disk ↔ in-memory store live |
| 7 | Facade & modules | [`ThanksVault.swift`](Packages/PumpkinKit/Sources/PumpkinStorage/ThanksVault.swift) · [`PumpkinPatchClient.swift`](Packages/PumpkinKit/Sources/PumpkinRPC/PumpkinPatchClient.swift) | See the JSON the RPC facade hides |
| 8 | Repository | [`RepositoryDemo.swift`](App/Patterns/System/RepositoryDemo.swift) | Load twice: disk, then cache. Writes go disk → cache → remote |
| 9 | Factory | [`FactoryDemo.swift`](App/Patterns/System/FactoryDemo.swift) | Switch MVC/MVVM; the caller never names a type |
| 10 | Builder | [`BuilderDemo.swift`](App/Patterns/System/BuilderDemo.swift) | Chain a note; build() returns it or nil |
| 11 | Services vs singletons | [`ServiceVsSingletonDemo.swift`](App/Patterns/System/ServiceVsSingletonDemo.swift) | Run the "test" twice and watch the singleton fail |
| 12 | Decoupled layers | [`Package.swift`](Packages/PumpkinKit/Package.swift) · [`Domain.swift`](Packages/PumpkinKit/Sources/PumpkinDomain/Domain.swift) | Every arrow points at the domain |
| 13 | Feature modules | [`ThanksHistoryInterface`](Packages/PumpkinKit/Sources/ThanksHistoryInterface/ThanksHistoryProviding.swift) · [`ThanksHistory`](Packages/PumpkinKit/Sources/ThanksHistory/ThanksHistoryModule.swift) | Screens import the interface; only `AppContainer` imports the implementation |
| **Callbacks and concurrency** ||||
| 14 | Delegate | [`DelegateDemo.swift`](App/Patterns/Callbacks/DelegateDemo.swift) | `weak var delegate` and why |
| 15 | Pub/sub | [`PubSubDemo.swift`](App/Patterns/Callbacks/PubSubDemo.swift) | 1 publish → 3 subscribers |
| 16 | Completion handlers | [`CompletionHandlerDemo.swift`](App/Patterns/Callbacks/CompletionHandlerDemo.swift) | Forget a `return`, get 2 rows |
| 17 | Promises → async/await | [`PromisesAsyncDemo.swift`](App/Patterns/Callbacks/PromisesAsyncDemo.swift) | A checked continuation traps on a double resume (crashes on purpose) |
| 18 | Swift concurrency | [`ConcurrencyDemo.swift`](App/Patterns/Callbacks/ConcurrencyDemo.swift) | Type "pumpkin" fast with cancellation off and watch a stale search win |
| **Bonus: SwiftUI** ||||
| 19 | Declarative UI | [`DeclarativeDemo.swift`](App/Patterns/SwiftUI/DeclarativeDemo.swift) | UI = f(state), no `label.text =` |
| 20 | State management | [`StateManagementDemo.swift`](App/Patterns/SwiftUI/StateManagementDemo.swift) | @State, @Binding, @Environment, @Observable |

## Architecture: storage and RPC behind facades

```
SwiftPumpkin (App, UI)  ──▶  PumpkinDomain  ◀──  PumpkinStorage   public: ThanksVault
                                   ▲              (JSON file / in-memory actors: internal)
                                   └───────────  PumpkinRPC       public: PumpkinPatchClient
                                                  (envelopes, transports, fake server: internal)

ThanksHistory (feature impl) ──▶ ThanksHistoryInterface (contract) ◀── app screens
       ▲ imported only by AppContainer
```

- **`PumpkinDomain`** holds `ThankYouNote`, `Pumpkin`, `NoteRules` and the ports (`NoteStoring`, `PumpkinCatalogProviding`, `ThanksSending`). It imports only Foundation.
- **`PumpkinStorage`** exposes one public type, `ThanksVault` (`.onDisk()` / `.inMemory()`). The backends are actors, so concurrent saves can't corrupt the file.
- **`PumpkinRPC`** exposes one public type, `PumpkinPatchClient` (`.local()` / `.http(baseURL:)`). `.local()` does a real JSON-RPC-style round trip against an in-process server, so the app works offline. Try writing `RPCRequest` in the app target and it won't compile, which is the point.
- **`AppContainer`** is the composition root. It is the only place concrete types are created.

## Inspired by

- [RIBs](https://github.com/uber/RIBs): where VIPER goes when dozens of teams share one app.
- [The Coordinator](https://khanlou.com/2015/01/the-coordinator/): the child-coordinator lifecycle in `ThanksFlowCoordinator`.
- [The Composable Architecture](https://github.com/pointfreeco/swift-composable-architecture) and [isowords](https://github.com/pointfreeco/isowords): the interface/implementation feature modules.

## Contributing

Issues and PRs are welcome—whether you spot a Swift 6 / UIKit edge case, a clearer diagram, or a trade-off you'd frame differently. Open an [issue](https://github.com/shalinisah-dev/swift-pumpkin/issues) or submit a pull request directly.

## License

See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for third-party notices (currently none) and run `python3 scripts/licenses.py --check` before adding a dependency.

- **Code: MIT.** Fork it, break it and pick your pumpkin.
- **Lessons and interview content: [CC BY-NC 4.0](CONTENT-LICENSE.md).** Free to study, share and adapt for non-commercial use, with credit. Want to use the content commercially? [Get in touch](https://github.com/shalinisah-dev/swift-pumpkin/issues).
