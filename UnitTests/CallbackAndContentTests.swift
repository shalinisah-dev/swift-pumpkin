import Foundation
import PumpkinDomain
import Testing

@testable import SwiftPumpkin

@Suite("Callbacks", .tags(.callbacks))
struct CallbackTests {
  @Test("Completion handler: the correct API calls back exactly once")
  func callsBackOnce() async {
    await confirmation(expectedCount: 1) { calledBack in
      await withCheckedContinuation { done in
        LegacyThanksSender().send(validNote, buggy: false) { _ in
          calledBack()
          done.resume()
        }
      }
      try? await Task.sleep(for: .milliseconds(500))  // room for a (wrong) second call
    }
  }

  @Test("Completion handler: the buggy API calls back twice (the demo's bug)")
  func buggyCallsBackTwice() async {
    await confirmation(expectedCount: 2) { calledBack in
      LegacyThanksSender().send(validNote, buggy: true) { _ in calledBack() }
      try? await Task.sleep(for: .milliseconds(800))
    }
  }

  @Test("async wrapper over the correct API returns the note")
  func asyncWrapper() async throws {
    let sent = try await LegacyThanksSender().sendAsync(validNote, buggy: false)
    #expect(sent.id == validNote.id)
  }
}

@Suite("Content integrity", .tags(.content))
struct ContentTests {
  @Test("Numbered rows keep identity when new lines are prepended")
  func numberedIdentity() {
    var log: [LogLine] = []
    log.prepend("first")
    log.prepend("second")
    log.appendNumbered("third")
    #expect(log.map(\.id) == [2, 1, 3])
    #expect(log.map(\.value) == ["second", "first", "third"])
  }

  @Test(
    "Every pattern has a diagram, files, and a full interview deck", arguments: PatternID.allCases)
  func patternContent(pattern: PatternID) {
    #expect(!pattern.diagram.isEmpty)
    #expect(!pattern.info.files.isEmpty)
    let sourced = pattern.deck.filter { $0.kind == .direct || $0.kind == .indirect }
    #expect(sourced.count >= 3, "\(pattern.rawValue) needs ≥3 sourced interview cards")
  }

  @Test("Every interview card credits a real https source", arguments: PatternID.allCases)
  func cardsAreSourced(pattern: PatternID) throws {
    for card in pattern.deck where card.kind == .direct || card.kind == .indirect {
      #expect(card.round != nil, "\(card.question)")
      #expect(!(card.source ?? "").isEmpty, "\(card.question)")
      let url = try #require(card.url.flatMap(URL.init(string:)), "\(card.question)")
      #expect(url.scheme == "https")
    }
  }
}
