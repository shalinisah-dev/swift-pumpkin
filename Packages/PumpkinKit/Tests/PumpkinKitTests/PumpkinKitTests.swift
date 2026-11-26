import Foundation
import Testing
import PumpkinDomain
import PumpkinStorage
import PumpkinRPC

@Suite("Domain rules")
struct DomainTests {
    @Test func rejectsEmptyRecipient() {
        #expect(!NoteRules.canSave(recipient: "  ", message: "Thank you!"))
    }

    @Test func rejectsTinyMessage() {
        #expect(!NoteRules.canSave(recipient: "Mom", message: "ty"))
    }

    @Test func acceptsRealNote() {
        #expect(NoteRules.canSave(recipient: "Mom", message: "Thank you for the litti chokha"))
    }
}

@Suite("Storage facade")
struct StorageTests {
    @Test func inMemoryRoundTrip() async throws {
        let vault = ThanksVault.inMemory()
        try await vault.save(ThankYouNote(recipient: "Mom", message: "Thank you!", pumpkin: .jarrahdale))
        let notes = try await vault.all()
        #expect(notes.count == 1)
        #expect(notes.first?.pumpkin == .jarrahdale)
    }

    @Test func savingSameNoteTwiceIsIdempotent() async throws {
        let vault = ThanksVault.inMemory()
        let note = ThankYouNote(recipient: "Dad", message: "Thanks for the ride", pumpkin: .cinderella)
        try await vault.save(note)
        try await vault.save(note)
        #expect(try await vault.all().count == 1)
    }

    @Test func diskPersistsAcrossInstances() async throws {
        let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }

        try await ThanksVault.onDisk(directory: dir)
            .save(ThankYouNote(recipient: "Neighbor", message: "Thanks for the pie", pumpkin: .casperWhite))

        let reopened = try await ThanksVault.onDisk(directory: dir).all()
        #expect(reopened.map(\.recipient) == ["Neighbor"])
    }
}

@Suite("RPC facade")
struct RPCTests {
    @Test func listsPumpkins() async throws {
        let client = PumpkinPatchClient.local(latency: .zero)
        #expect(try await client.availablePumpkins() == Pumpkin.allCases)
    }

    @Test func sendReturnsReceipt() async throws {
        let client = PumpkinPatchClient.local(latency: .zero)
        let note = ThankYouNote(recipient: "Teacher", message: "Thank you for everything", pumpkin: .jackOLantern)
        let receipt = try await client.send(note)
        #expect(receipt.noteID == note.id)
        #expect(receipt.confirmation == "PATCH-0001")
    }

    @Test func serverRejectsInvalidNote() async throws {
        let client = PumpkinPatchClient.local(latency: .zero)
        await #expect(throws: PumpkinRPCError.self) {
            _ = try await client.send(ThankYouNote(recipient: "", message: "", pumpkin: .jackOLantern))
        }
    }

    @Test func wireLogShowsRealJSON() async throws {
        let lines = LockedLines()
        let client = PumpkinPatchClient.local(latency: .zero, wireLog: { lines.append($0) })
        _ = try await client.availablePumpkins()
        #expect(lines.all.count == 2)
        #expect(lines.all[0].contains("patch.availablePumpkins"))
    }
}

final class LockedLines: @unchecked Sendable {
    private let lock = NSLock()
    private var lines: [String] = []
    func append(_ line: String) { lock.withLock { lines.append(line) } }
    var all: [String] { lock.withLock { lines } }
}
