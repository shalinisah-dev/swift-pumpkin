import Foundation
import Observation

/// How you rated yourself on a card after seeing the answer.
enum CardRating: String, Codable, Sendable {
  case nailed
  case shaky
}

/// Growth stages of a pattern's pumpkin, from nothing learned to fully carved.
enum PumpkinStage: Int, Comparable, Sendable {
  case seed, sprout, ripe, carving, lantern

  static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }

  init(nailed: Int, total: Int) {
    guard total > 0, nailed > 0 else {
      self = .seed
      return
    }
    let fraction = Double(nailed) / Double(total)
    self =
      switch fraction {
      case 1...: .lantern
      case 0.66...: .carving
      case 0.33...: .ripe
      default: .sprout
      }
  }

  var label: String {
    switch self {
    case .seed: "Not started"
    case .sprout: "Sprouting"
    case .ripe: "Ripening"
    case .carving: "Almost carved"
    case .lantern: "Carved"
    }
  }
}

/// Your learning progress. Stored only on this device, in the app's own folder.
@MainActor
@Observable
final class ProgressStore {
  struct Entry: Codable, Equatable {
    var rating: CardRating
    var ratedAt: Date
  }

  private struct Snapshot: Codable {
    var entries: [String: Entry] = [:]
    var practiceDays: Set<String> = []
    var completed: Set<String> = []

    init(entries: [String: Entry], practiceDays: Set<String>, completed: Set<String>) {
      self.entries = entries
      self.practiceDays = practiceDays
      self.completed = completed
    }

    /// Tolerates files saved before a field existed, so upgrades keep your progress.
    init(from decoder: any Decoder) throws {
      let container = try decoder.container(keyedBy: CodingKeys.self)
      entries = try container.decodeIfPresent([String: Entry].self, forKey: .entries) ?? [:]
      practiceDays = try container.decodeIfPresent(Set<String>.self, forKey: .practiceDays) ?? []
      completed = try container.decodeIfPresent(Set<String>.self, forKey: .completed) ?? []
    }
  }

  private(set) var entries: [String: Entry] = [:]
  private(set) var practiceDays: Set<String> = []
  /// Topics you've marked complete yourself, separate from card mastery.
  private(set) var completed: Set<String> = []
  private let fileURL: URL?

  /// `fileURL == nil` keeps progress in memory only (tests and previews).
  init(fileURL: URL?) {
    self.fileURL = fileURL
    if let fileURL, let data = try? Data(contentsOf: fileURL),
      let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data)
    {
      entries = snapshot.entries
      practiceDays = snapshot.practiceDays
      completed = snapshot.completed
    }
  }

  static func onDisk() -> ProgressStore {
    let folder = URL.applicationSupportDirectory.appending(path: "SwiftPumpkin")
    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    return ProgressStore(fileURL: folder.appending(path: "progress.json"))
  }

  // MARK: Reading

  static func key(pattern: PatternID, question: String) -> String {
    "\(pattern.rawValue)|\(question)"
  }

  func rating(for pattern: PatternID, question: String) -> CardRating? {
    entries[Self.key(pattern: pattern, question: question)]?.rating
  }

  func nailedCount(for pattern: PatternID) -> Int {
    pattern.deck.count(where: { rating(for: pattern, question: $0.question) == .nailed })
  }

  func stage(for pattern: PatternID) -> PumpkinStage {
    PumpkinStage(nailed: nailedCount(for: pattern), total: pattern.deck.count)
  }

  var carvedCount: Int { PatternID.allCases.count(where: { stage(for: $0) == .lantern }) }

  func isComplete(_ pattern: PatternID) -> Bool { completed.contains(pattern.rawValue) }

  var completedCount: Int { PatternID.allCases.count(where: isComplete) }

  /// One day in the "this week" row.
  struct Day: Identifiable, Equatable {
    let id: String
    let practiced: Bool
  }

  /// The last seven days, oldest first, and whether you practiced. No streak to lose.
  func lastSevenDays(endingOn today: Date = .now) -> [Day] {
    (0..<7).reversed().map { offset in
      let day = Calendar.current.date(byAdding: .day, value: -offset, to: today) ?? today
      let key = Self.dayKey(day)
      return Day(id: key, practiced: practiceDays.contains(key))
    }
  }

  // MARK: Writing

  func rate(_ rating: CardRating, pattern: PatternID, question: String, at date: Date = .now) {
    entries[Self.key(pattern: pattern, question: question)] = Entry(rating: rating, ratedAt: date)
    practiceDays.insert(Self.dayKey(date))
    save()
  }

  /// Marks a topic complete, or undoes it. Your call, independent of card ratings.
  func toggleComplete(_ pattern: PatternID) {
    if completed.contains(pattern.rawValue) {
      completed.remove(pattern.rawValue)
    } else {
      completed.insert(pattern.rawValue)
    }
    save()
  }

  func resetAll() {
    entries = [:]
    practiceDays = []
    completed = []
    save()
  }

  // MARK: Daily drill

  /// Today's cards: shaky ones first (oldest first), then ones you haven't rated,
  /// then nailed ones you haven't seen in the longest time.
  func dailyDrill(count: Int = 5) -> [DeckItem] {
    var all: [DeckItem] = []
    for pattern in PatternID.allCases {
      for card in pattern.deck where card.kind == .direct || card.kind == .indirect {
        all.append(DeckItem(pattern: pattern, card: card))
      }
    }
    let byAge: (DeckItem, DeckItem) -> Bool = { lhs, rhs in
      (self.entry(lhs)?.ratedAt ?? .distantPast) < (self.entry(rhs)?.ratedAt ?? .distantPast)
    }
    let shaky = all.filter { entry($0)?.rating == .shaky }.sorted(by: byAge)
    let unseen = Self.interleavedByPattern(all.filter { entry($0) == nil })
    let nailed = all.filter { entry($0)?.rating == .nailed }.sorted(by: byAge)
    return Array((shaky + unseen + nailed).prefix(count))
  }

  /// Round-robin across patterns so a drill mixes topics instead of draining one.
  static func interleavedByPattern(_ items: [DeckItem]) -> [DeckItem] {
    var queues: [PatternID: [DeckItem]] = Dictionary(grouping: items, by: \.pattern)
    var result: [DeckItem] = []
    while result.count < items.count {
      for pattern in PatternID.allCases {
        if var queue = queues[pattern], !queue.isEmpty {
          result.append(queue.removeFirst())
          queues[pattern] = queue
        }
      }
    }
    return result
  }

  private func entry(_ item: DeckItem) -> Entry? {
    entries[Self.key(pattern: item.pattern, question: item.card.question)]
  }

  // MARK: Private

  private static func dayKey(_ date: Date) -> String {
    date.formatted(.iso8601.year().month().day())
  }

  private func save() {
    guard let fileURL else { return }
    let snapshot = Snapshot(entries: entries, practiceDays: practiceDays, completed: completed)
    if let data = try? JSONEncoder().encode(snapshot) {
      try? data.write(to: fileURL, options: .atomic)
    }
  }
}
