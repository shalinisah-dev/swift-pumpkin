import Foundation

// MARK: - Entities
// The most boring, most stable code in the app. It knows nothing about screens,
// disks or networks, which is exactly why everything else can depend on it.

/// The pumpkin a thank-you note is decorated with.
public enum Pumpkin: String, CaseIterable, Codable, Sendable, Identifiable, Hashable {
  case jackOLantern
  case cinderella
  case casperWhite
  case jarrahdale

  /// Stable identifier, equal to the raw value.
  public var id: String { rawValue }

  /// Human-readable variety name.
  public var displayName: String {
    switch self {
    case .jackOLantern: "Jack-o'-lantern"
    case .cinderella: "Cinderella"
    case .casperWhite: "Casper White"
    case .jarrahdale: "Jarrahdale"
    }
  }

  /// Single emoji used to represent the pumpkin in compact UI.
  public var emoji: String {
    switch self {
    case .jackOLantern: "🎃"
    case .cinderella: "🧡"
    case .casperWhite: "🤍"
    case .jarrahdale: "💙"
    }
  }

  /// One-line description shown under the picker.
  public var blurb: String {
    switch self {
    case .jackOLantern: "The classic. Carve it, light it, thank someone."
    case .cinderella: "Flat, deep orange, fairy-tale coach energy."
    case .casperWhite: "Ghostly white and quietly elegant."
    case .jarrahdale: "Blue-grey, a little warty, deeply underrated."
    }
  }
}

/// A thank-you note: who it is for, what it says, and its pumpkin.
public struct ThankYouNote: Identifiable, Codable, Hashable, Sendable {
  /// Unique identity, used for upserts and RPC receipts.
  public let id: UUID
  /// Who the note thanks.
  public var recipient: String
  /// The note body.
  public var message: String
  /// The decorating pumpkin.
  public var pumpkin: Pumpkin
  /// When the note was written; lists sort newest first.
  public var createdAt: Date

  /// Creates a note. `id` and `createdAt` default to a new identity and now.
  public init(
    id: UUID = UUID(),
    recipient: String,
    message: String,
    pumpkin: Pumpkin,
    createdAt: Date = .now
  ) {
    self.id = id
    self.recipient = recipient
    self.message = message
    self.pumpkin = pumpkin
    self.createdAt = createdAt
  }
}

/// Proof from the server that a note was delivered.
public struct DeliveryReceipt: Codable, Hashable, Sendable {
  /// The delivered note's `id`.
  public let noteID: UUID
  /// The recipient the server delivered to.
  public let deliveredTo: String
  /// Server confirmation code, such as `PATCH-0001`.
  public let confirmation: String

  /// Creates a receipt.
  public init(noteID: UUID, deliveredTo: String, confirmation: String) {
    self.noteID = noteID
    self.deliveredTo = deliveredTo
    self.confirmation = confirmation
  }
}

// MARK: - Business rules
// One home for the rules, so every pattern in the app validates the same way.

/// Validation rules shared by every pattern, client and server.
public enum NoteRules {
  /// Shortest message, in characters after trimming, that can be saved.
  public static let minimumMessageLength = 3

  /// Whether a note with this recipient and message may be saved.
  public static func canSave(recipient: String, message: String) -> Bool {
    !recipient.trimmingCharacters(in: .whitespaces).isEmpty
      && message.trimmingCharacters(in: .whitespaces).count >= minimumMessageLength
  }
}

// MARK: - Ports (protocols the outer layers implement)
// These protocols are why the arrows point INTO the domain.
// Storage and RPC conform to them; the UI only ever sees these.

/// Port for persisting notes. Implemented by `ThanksVault` in PumpkinStorage.
public protocol NoteStoring: Sendable {
  /// Inserts the note, or replaces the one with the same `id`.
  func save(_ note: ThankYouNote) async throws
  /// All saved notes, newest first.
  func all() async throws -> [ThankYouNote]
  /// Removes every saved note.
  func deleteAll() async throws
}

/// Port for the pumpkins the server currently offers.
public protocol PumpkinCatalogProviding: Sendable {
  /// Pumpkins available to pick right now.
  func availablePumpkins() async throws -> [Pumpkin]
}

/// Port for delivering a note to its recipient through the server.
public protocol ThanksSending: Sendable {
  /// Delivers the note and returns the server's receipt.
  func send(_ note: ThankYouNote) async throws -> DeliveryReceipt
}
