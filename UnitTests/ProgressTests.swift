import Foundation
import Testing

@testable import SwiftPumpkin

@Suite("Progress and pumpkins")
@MainActor
struct ProgressTests {
  @Test(
    "Stage grows with the share of nailed cards",
    arguments: [
      (0, 6, PumpkinStage.seed), (1, 6, .sprout), (2, 6, .ripe), (4, 6, .carving),
      (6, 6, .lantern),
    ])
  func stages(nailed: Int, total: Int, expected: PumpkinStage) {
    #expect(PumpkinStage(nailed: nailed, total: total) == expected)
  }

  @Test("Nailing every card in a deck carves the lantern")
  func carvesLantern() {
    let store = ProgressStore(fileURL: nil)
    for card in PatternID.mvc.deck { store.rate(.nailed, pattern: .mvc, question: card.question) }
    #expect(store.stage(for: .mvc) == .lantern)
    #expect(store.carvedCount == 1)
  }

  @Test("A daily drill mixes patterns when nothing is rated yet")
  func drillMixesPatterns() {
    let drill = ProgressStore(fileURL: nil).dailyDrill(count: 5)
    #expect(drill.count == 5)
    #expect(Set(drill.map(\.pattern)).count == 5)
  }

  @Test("Shaky cards come back first, oldest first")
  func shakyFirst() throws {
    let store = ProgressStore(fileURL: nil)
    let mvvm = try #require(PatternID.mvvm.deck.first { $0.kind == .indirect })
    let viper = try #require(PatternID.viper.deck.first { $0.kind == .indirect })
    store.rate(.shaky, pattern: .viper, question: viper.question, at: .now)
    store.rate(.shaky, pattern: .mvvm, question: mvvm.question, at: .now.addingTimeInterval(-3600))
    let drill = store.dailyDrill(count: 3)
    #expect(drill.prefix(2).map(\.card.question) == [mvvm.question, viper.question])
  }

  @Test("Progress survives a relaunch")
  func persists() throws {
    let url = FileManager.default.temporaryDirectory.appending(path: "progress-\(UUID()).json")
    defer { try? FileManager.default.removeItem(at: url) }
    let card = try #require(PatternID.mvc.deck.first)
    ProgressStore(fileURL: url).rate(.nailed, pattern: .mvc, question: card.question)
    let reloaded = ProgressStore(fileURL: url)
    #expect(reloaded.rating(for: .mvc, question: card.question) == .nailed)
    #expect(reloaded.lastSevenDays().last?.practiced == true)
  }
}
