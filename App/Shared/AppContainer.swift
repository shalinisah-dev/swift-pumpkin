import Foundation
import Observation
import PumpkinDomain
import PumpkinStorage
import PumpkinRPC
import ThanksHistoryInterface
import ThanksHistory   // the ONLY file that imports a feature's implementation

/// Holds the app's services. Created once in `SwiftPumpkinApp` and passed down.
///
/// Screens see only domain protocols (`NoteStoring`, `ThanksSending`,
/// `PumpkinCatalogProviding`), never `ThanksVault` internals or RPC envelopes.
@MainActor
@Observable
final class AppContainer {
    let notes: any NoteStoring
    let catalog: any PumpkinCatalogProviding
    let sender: any ThanksSending
    let history: any ThanksHistoryProviding

    /// Bumped whenever any screen saves, so lists elsewhere can refresh.
    private(set) var revision = 0

    init(notes: any NoteStoring, catalog: any PumpkinCatalogProviding, sender: any ThanksSending) {
        self.notes = notes
        self.catalog = catalog
        self.sender = sender
        self.history = ThanksHistoryModule(notes: notes)
    }

    static func live() -> AppContainer {
        let patch = PumpkinPatchClient.local()
        return AppContainer(notes: ThanksVault.onDisk(), catalog: patch, sender: patch)
    }

    static func preview() -> AppContainer {
        let patch = PumpkinPatchClient.local(latency: .zero)
        return AppContainer(notes: ThanksVault.inMemory(), catalog: patch, sender: patch)
    }

    func didSave() { revision += 1 }
}
