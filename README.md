<p align="center"><img src="App/Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="128" alt="SwiftPumpkin icon: a pumpkin carved with { }"></p>

# SwiftPumpkin 🎃

**Learn it on the web:** [swiftpumpkin.swadharma.ai](https://swiftpumpkin.swadharma.ai) · A [Swadharma Labs](https://swadharmalabs.ai) project.

**A Swift design-patterns refresher you can run.** One tiny Thanksgiving feature, *write a thank-you note and pick a pumpkin*, is built 21 ways: MVC, MVVM, MVP, VIPER, Clean Swift VIP, Coordinator, unidirectional (TCA-style), DI, protocols, facades, repository, factory and builder, services vs singletons, layers, feature modules, delegates, pub/sub, completion handlers, async/await, and SwiftUI state.

Every screen opens with a **diagram of how that pattern is wired in this app**, using real type names and files you can jump to. One tap opens a **self-playing deck of interview cards**: your 30-second answer, questions asked *directly* and *indirectly* in Swift, iOS coding and mobile system design rounds, and the staff-level follow-up. Answers are written the way you'd say them in the room.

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
# 10 unit tests for the storage + RPC layers (macOS, no simulator)
cd Packages/PumpkinKit && swift test
```

```bash
# UI tests: opens all 21 pattern screens and their diagrams, flips an interview card, saves a note, reproduces the double-callback bug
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
| 3 | MVP (Passive View) | [`MVPNote.swift`](App/Patterns/UI/MVP/MVPNote.swift) | The view has no `if`; the presenter pushes commands |
| 4 | VIPER | [`NoteVIPER.swift`](App/Patterns/UI/VIPER/NoteVIPER.swift) | Save, and the *Router* shows the alert |
| 5 | Clean Swift (VIP) | [`NoteVIP.swift`](App/Patterns/UI/VIP/NoteVIP.swift) | Request → Response → ViewModel, one way round |
| 6 | Coordinator | [`ThanksFlowCoordinator.swift`](App/Patterns/UI/Coordinator/ThanksFlowCoordinator.swift) | 3-step flow; screens never push each other |
| 7 | Unidirectional (TCA-style) | [`NoteFeature.swift`](App/Patterns/UI/Unidirectional/NoteFeature.swift) | Watch the action log; only the reducer changes state |
| **System architecture** ||||
| 8 | Dependency injection | [`DependencyInjectionDemo.swift`](App/Patterns/System/DependencyInjectionDemo.swift) · [`AppContainer.swift`](App/Shared/AppContainer.swift) | Swap disk ↔ in-memory store live |
| 9 | Protocol-oriented | [`ProtocolOrientedDemo.swift`](App/Patterns/System/ProtocolOrientedDemo.swift) | 3 formatters, 1 protocol extension |
| 10 | Facade & modules | [`ThanksVault.swift`](Packages/PumpkinKit/Sources/PumpkinStorage/ThanksVault.swift) · [`PumpkinPatchClient.swift`](Packages/PumpkinKit/Sources/PumpkinRPC/PumpkinPatchClient.swift) | See the JSON the RPC facade hides |
| 11 | Repository | [`RepositoryDemo.swift`](App/Patterns/System/RepositoryDemo.swift) | Load twice: disk, then cache. Writes go disk → cache → remote |
| 12 | Factory & Builder | [`FactoryBuilderDemo.swift`](App/Patterns/System/FactoryBuilderDemo.swift) | Switch MVC/MVVM/MVP; the caller never names a type |
| 13 | Services vs singletons | [`ServiceVsSingletonDemo.swift`](App/Patterns/System/ServiceVsSingletonDemo.swift) | Run the "test" twice and watch the singleton fail |
| 14 | Decoupled layers | [`Package.swift`](Packages/PumpkinKit/Package.swift) · [`Domain.swift`](Packages/PumpkinKit/Sources/PumpkinDomain/Domain.swift) | Every arrow points at the domain |
| 15 | Feature modules | [`ThanksHistoryInterface`](Packages/PumpkinKit/Sources/ThanksHistoryInterface/ThanksHistoryProviding.swift) · [`ThanksHistory`](Packages/PumpkinKit/Sources/ThanksHistory/ThanksHistoryModule.swift) | Screens import the interface; only `AppContainer` imports the implementation |
| **Callbacks** ||||
| 16 | Delegate | [`DelegateDemo.swift`](App/Patterns/Callbacks/DelegateDemo.swift) | `weak var delegate` and why |
| 17 | Pub/sub | [`PubSubDemo.swift`](App/Patterns/Callbacks/PubSubDemo.swift) | 1 publish → 3 subscribers |
| 18 | Completion handlers | [`CompletionHandlerDemo.swift`](App/Patterns/Callbacks/CompletionHandlerDemo.swift) | Forget a `return`, get 2 rows |
| 19 | Promises → async/await | [`PromisesAsyncDemo.swift`](App/Patterns/Callbacks/PromisesAsyncDemo.swift) | A checked continuation traps on a double resume (crashes on purpose) |
| **Bonus: SwiftUI** ||||
| 20 | Declarative UI | [`DeclarativeDemo.swift`](App/Patterns/SwiftUI/DeclarativeDemo.swift) | UI = f(state), no `label.text =` |
| 21 | State management | [`StateManagementDemo.swift`](App/Patterns/SwiftUI/StateManagementDemo.swift) | @State, @Binding, @Environment, @Observable |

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
- [The Composable Architecture](https://github.com/pointfreeco/swift-composable-architecture) and [isowords](https://github.com/pointfreeco/isowords): the reducer/effect store and the interface/implementation feature modules.

## License

- **Code: MIT.** Fork it, break it and pick your pumpkin.
- **Lessons and interview content: [CC BY-NC 4.0](CONTENT-LICENSE.md).** Free to study, share and adapt for non-commercial use, with credit. Want to use the content commercially? [Get in touch](https://github.com/shalinisah-dev/swift-pumpkin/issues).
