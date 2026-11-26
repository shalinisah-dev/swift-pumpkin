import Foundation

// MARK: - Entities
// The most boring, most stable code in the app. It knows nothing about screens,
// disks or networks, which is exactly why everything else can depend on it.

public enum Pumpkin: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
    case jackOLantern
    case cinderella
    case casperWhite
    case jarrahdale

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .jackOLantern: "Jack-o'-lantern"
        case .cinderella: "Cinderella"
        case .casperWhite: "Casper White"
        case .jarrahdale: "Jarrahdale"
        }
    }

    public var emoji: String {
        switch self {
        case .jackOLantern: "🎃"
        case .cinderella: "🧡"
        case .casperWhite: "🤍"
        case .jarrahdale: "💙"
        }
    }

    public var blurb: String {
        switch self {
        case .jackOLantern: "The classic. Carve it, light it, thank someone."
        case .cinderella: "Flat, deep orange, fairy-tale coach energy."
        case .casperWhite: "Ghostly white and quietly elegant."
        case .jarrahdale: "Blue-grey, a little warty, deeply underrated."
        }
    }
}

public struct ThankYouNote: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public var recipient: String
    public var message: String
    public var pumpkin: Pumpkin
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        recipient: String,
        message: String,
        pumpkin: Pumpkin,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.recipient = recipient
        self.message = message
        self.pumpkin = pumpkin
        self.createdAt = createdAt
    }
}

public struct DeliveryReceipt: Codable, Hashable, Sendable {
    public let noteID: UUID
    public let deliveredTo: String
    public let confirmation: String

    public init(noteID: UUID, deliveredTo: String, confirmation: String) {
        self.noteID = noteID
        self.deliveredTo = deliveredTo
        self.confirmation = confirmation
    }
}

// MARK: - Business rules
// One home for the rules, so every pattern in the app validates the same way.

public enum NoteRules {
    public static let minimumMessageLength = 3

    public static func canSave(recipient: String, message: String) -> Bool {
        !recipient.trimmingCharacters(in: .whitespaces).isEmpty
            && message.trimmingCharacters(in: .whitespaces).count >= minimumMessageLength
    }
}

// MARK: - Ports (protocols the outer layers implement)
// These protocols are why the arrows point INTO the domain.
// Storage and RPC conform to them; the UI only ever sees these.

public protocol NoteStoring: Sendable {
    func save(_ note: ThankYouNote) async throws
    func all() async throws -> [ThankYouNote]
    func deleteAll() async throws
}

public protocol PumpkinCatalogProviding: Sendable {
    func availablePumpkins() async throws -> [Pumpkin]
}

public protocol ThanksSending: Sendable {
    func send(_ note: ThankYouNote) async throws -> DeliveryReceipt
}
