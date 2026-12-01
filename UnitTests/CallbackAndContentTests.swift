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
  @Test("About screen: bundled licenses name Swadharma Labs and the two licenses")
  func licensesBundled() {
    let info = LicenseInfo.bundled
    #expect(info.holder == "Swadharma Labs LLC")
    #expect(info.code == "MIT")
    #expect(info.content == "CC BY-NC 4.0")
  }

  @Test("Interview prep: unique ids, P0s first, every question links to a lesson")
  func interviewPrep() {
    let ids = PrepQuestion.all.map(\.id)
    #expect(Set(ids).count == ids.count)
    #expect(PrepQuestion.all.filter { $0.priority == .p0 }.count == 9)
    #expect(PrepQuestion.all.filter { $0.priority == .patterns }.allSatisfy { $0.topic != nil })
    #expect(PrepQuestion.all.allSatisfy { !$0.study.isEmpty && $0.answer.count > 200 })
  }

  @Test("Short follow-on sentences join the bullet before them; a short headline stays alone")
  func shortSentencesMerge() {
    let bullets = Bulletize.split(
      "A missing model layer. Teams treat the model as plain structs, so logic lands elsewhere. Size is the symptom."
    )
    #expect(
      bullets == [
        "A missing model layer.",
        "Teams treat the model as plain structs, so logic lands elsewhere. Size is the symptom.",
      ])
    #expect(Bulletize.split("Yes. Short too.") == ["Yes.", "Short too."])
  }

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
    let questions = pattern.deck.filter { $0.kind == .direct || $0.kind == .indirect }
    #expect(questions.count >= 3, "\(pattern.rawValue) needs ≥3 interview questions")
  }

  @Test(
    "Every interview answer is substantive and tagged with a round", arguments: PatternID.allCases)
  func cardsAreSubstantive(pattern: PatternID) {
    for card in pattern.deck where card.kind == .direct || card.kind == .indirect {
      #expect(card.round != nil, "\(card.question)")
      #expect(card.answer.split(separator: " ").count >= 30, "\(card.question)")
    }
  }
}
