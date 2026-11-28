import SwiftUI

/// A box-and-arrow picture of how ONE pattern is wired in this app.
/// Every box is a real type you can search for in the codebase.
struct DiagramNode: Hashable {
    let type: String
    let role: String
}

enum DiagramStep: Hashable {
    case boxes([DiagramNode])
    /// Text between two rows of boxes; write the arrow direction into the label ("↓ calls").
    case arrow(String)
}

struct PatternDiagramView: View {
    let steps: [DiagramStep]

    var body: some View {
        VStack(spacing: 4) {
            ForEach(Array(steps.enumerated()), id: \.offset) { _, step in
                switch step {
                case .boxes(let nodes):
                    HStack(spacing: 6) {
                        ForEach(nodes, id: \.self) { NodeBox(node: $0) }
                    }
                case .arrow(let label):
                    Text(label)
                        .font(.caption2.monospaced())
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("pattern.diagram")
    }
}

private struct NodeBox: View {
    let node: DiagramNode

    var body: some View {
        VStack(spacing: 1) {
            Text(node.type)
                .font(.caption.monospaced().weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.55)
            Text(node.role)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.vertical, 5)
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity)
        .background(.background, in: RoundedRectangle(cornerRadius: 6))
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.orange.opacity(0.6), lineWidth: 1))
    }
}

private func row(_ nodes: (String, String)...) -> DiagramStep {
    .boxes(nodes.map { DiagramNode(type: $0.0, role: $0.1) })
}

extension PatternID {
    /// How this pattern is actually built in SwiftPumpkin. Keep in sync with the code.
    var diagram: [DiagramStep] {
        switch self {
        case .mvc: [
            row(("NoteFormView", "View · UIKit form")),
            .arrow("↓ target-action    ↑ sets label.text"),
            row(("MVCNoteViewController", "Controller · validates, saves, formats")),
            .arrow("↓ calls"),
            row(("ThankYouNote", "Model"), ("NoteStoring", "Model · store")),
        ]
        case .mvvm: [
            row(("MVVMNoteViewController", "View · the only UIKit code")),
            .arrow("↓ sets inputs    ↑ onChange()"),
            row(("NoteViewModel", "ViewModel · no UIKit import")),
            .arrow("↓ calls"),
            row(("NoteRules", "Model · rules"), ("NoteStoring", "Model · store")),
        ]
        case .mvp: [
            row(("MVPNoteViewController", "Passive view · MVPNoteView")),
            .arrow("↓ userEdited / saveTapped    ↑ show(status:) (weak view)"),
            row(("MVPNotePresenter", "Presenter · all the logic")),
            .arrow("↓ calls"),
            row(("NoteRules", "Model · rules"), ("NoteStoring", "Model · store")),
        ]
        case .viper: [
            row(("NoteVIPERViewController", "View")),
            .arrow("↓ NoteViewOutput    ↑ NoteViewInput (weak)"),
            row(("NotePresenter", "Presenter")),
            .arrow("↓ protocols"),
            row(("NoteInteractor", "Interactor · saves"), ("NoteRouter", "Router · shows alert")),
            .arrow("↓ creates"),
            row(("ThankYouNote", "Entity")),
        ]
        case .vip: [
            row(("VIPNoteViewController", "View · sends Request")),
            .arrow("↓ save(SaveNote.Request)"),
            row(("VIPNoteInteractor", "Interactor · business logic")),
            .arrow("↓ present(SaveNote.Response)"),
            row(("VIPNotePresenter", "Presenter · formats")),
            .arrow("↓ display(SaveNote.ViewModel)  → back to the View (weak)"),
        ]
        case .coordinator: [
            row(("ThanksFlowCoordinator", "Coordinator · owns navigation")),
            .arrow("↓ pushes    ↑ onNext / onPick / onSave"),
            row(("WriteStepViewController", "Step 1"), ("PumpkinStepViewController", "Step 2"), ("ReviewStepViewController", "Step 3")),
            .arrow("↓ coordinator saves"),
            row(("NoteStoring", "store")),
        ]
        case .unidirectional: [
            row(("NoteFeatureView", "View · renders State")),
            .arrow("↓ store.send(Action)"),
            row(("NoteStore", "Store · the one place state changes")),
            .arrow("↓ NoteFeature.reduce(&state, action)"),
            row(("NoteFeature.State", "new State"), ("Effect", "async work → Action")),
            .arrow("↑ new State re-renders the View"),
        ]
        case .dependencyInjection: [
            row(("AppContainer", "Composition root · builds concrete types")),
            .arrow("↓ init(notes:)  injects"),
            row(("ComposerModel", "knows only the protocol")),
            .arrow("↓ depends on"),
            row(("any NoteStoring", "port (protocol)")),
            .arrow("↑ conforms"),
            row(("ThanksVault.onDisk()", "real"), ("ThanksVault.inMemory()", "test / preview")),
        ]
        case .protocolOriented: [
            row(("ThanksFormatter", "protocol + extension defaults")),
            .arrow("↑ conforms (value types, no base class)"),
            row(("CardFormatter", "struct"), ("TextMessageFormatter", "struct · overrides"), ("PoemFormatter", "struct")),
        ]
        case .facadeModules: [
            row(("FacadeDemo", "App code")),
            .arrow("↓ public API only"),
            row(("ThanksVault", "storage facade"), ("PumpkinPatchClient", "RPC facade")),
            .arrow("↓ internal (can't import these)"),
            row(("JSONFileBackend", "actor"), ("RPCRequest · Transport", "wire")),
        ]
        case .repository: [
            row(("RepositoryDemo", "App code")),
            .arrow("↓ notes() / save(_:)"),
            row(("ThanksRepository", "one API, hides where data lives")),
            .arrow("↓ 1. cache  2. disk  3. remote"),
            row(("memory cache", "[ThankYouNote]"), ("NoteStoring", "disk"), ("ThanksSending", "RPC")),
        ]
        case .factoryBuilder: [
            row(("FactoryBuilderDemo", "App code")),
            .arrow("↓ make(.mvc / .mvvm / .mvp)    ↓ builder chain"),
            row(("NoteScreenFactory", "Factory · picks concrete VC"), ("ThankYouNoteBuilder", "Builder · step by step")),
            .arrow("↓ returns"),
            row(("UIViewController", "caller never names the type"), ("ThankYouNote", "valid or nil")),
        ]
        case .serviceVsSingleton: [
            row(("SingletonGratitudeTracker", "hidden dependency"), ("InjectedGratitudeTracker", "dependency in init")),
            .arrow("↓ .shared                ↓ counter:"),
            row(("LegacyThanksCounter.shared", "one global, leaks"), ("any ThanksCounting", "fresh per test")),
        ]
        case .decoupledLayers: [
            row(("SwiftPumpkin app", "UI"), ("PumpkinStorage", "disk"), ("PumpkinRPC", "network")),
            .arrow("↓ every arrow points at the domain"),
            row(("PumpkinDomain", "models · rules · ports, imports only Foundation")),
        ]
        case .featureModules: [
            row(("AppContainer", "composition root")),
            .arrow("↓ the only place that imports the implementation"),
            row(("ThanksHistoryModule", "ThanksHistory · implementation")),
            .arrow("↓ conforms to"),
            row(("ThanksHistoryProviding", "ThanksHistoryInterface · contract")),
            .arrow("↑ the rest of the app depends only on this"),
            row(("FeatureModulesDemo", "App code")),
        ]
        case .delegate: [
            row(("DelegateHostViewController", "owner")),
            .arrow("↓ conforms to"),
            row(("PumpkinPickerDelegate", "protocol: AnyObject")),
            .arrow("↑ weak var delegate  · didPick(_:)"),
            row(("PumpkinPickerViewController", "knows only the protocol")),
        ]
        case .pubSub: [
            row(("PubSubDemo", "publisher · Save")),
            .arrow("↓ saved.send(note)"),
            row(("NoteEvents", "PassthroughSubject")),
            .arrow("↓ sink  (none know about each other)"),
            row(("CountSubscriber", "count"), ("LatestPumpkinSubscriber", "pumpkin"), ("RecipientsSubscriber", "names")),
        ]
        case .completionHandler: [
            row(("CompletionHandlerDemo", "caller")),
            .arrow("↓ send(_:buggy:completion:)    ↑ completion(result)"),
            row(("LegacyThanksSender", "buggy mode forgets a return → fires twice")),
        ]
        case .promisesAsync: [
            row(("PromisesAsyncDemo", "caller")),
            .arrow("↓ sendFuture(_:)          ↓ await sendAsync(_:)"),
            row(("Future", "Combine · first value wins"), ("withCheckedThrowingContinuation", "traps on 2nd resume")),
            .arrow("↓ both wrap"),
            row(("LegacyThanksSender", "the same completion API")),
        ]
        case .declarative: [
            row(("@State recipient · pumpkin · big", "the truth")),
            .arrow("↓ body = f(state)    ↑ user edits state"),
            row(("DeclarativeDemo.body", "UI, rebuilt by SwiftUI")),
        ]
        case .stateManagement: [
            row(("AppContainer", "@Environment")),
            .arrow("↓ handed down the tree"),
            row(("StateManagementDemo", "@State model: NotesModel")),
            .arrow("↓ passes model"),
            row(("StateManagementContent", "@State draft")),
            .arrow("↓ $pumpkin  (@Binding)"),
            row(("PumpkinChoice", "borrows, doesn't own")),
        ]
        }
    }
}
