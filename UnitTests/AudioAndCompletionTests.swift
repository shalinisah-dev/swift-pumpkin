import Foundation
import Testing

@testable import SwiftPumpkin

@Suite("Audio script")
struct AudioScriptTests {
  @Test("Every lesson reads cleanly aloud", arguments: PatternID.allCases)
  func lessonIsSpeakable(pattern: PatternID) {
    let segments = AudioScript.lesson(for: pattern)
    #expect(segments.count >= 4)
    #expect(Set(segments.map(\.id)).count == segments.count, "segment ids must be unique")
    for segment in segments {
      #expect(!segment.text.contains("`"), "\(segment.title) still has backticks")
      #expect(!segment.text.contains("**"), "\(segment.title) still has markdown")
      #expect(!segment.text.isEmpty)
    }
  }

  @Test("Acronyms are spelled out for the voice")
  func pronunciations() {
    #expect(AudioScript.speakable("MVVM beats MVC in UIKit") == "M V V M beats M V C in U I Kit")
    #expect(AudioScript.speakable("Use `some P`") == "Use some P")
  }

  @Test("Q&A pauses after each question so you can answer in your head")
  func questionPause() throws {
    let items = PatternID.mvc.deck.prefix(2).map { DeckItem(pattern: .mvc, card: $0) }
    let segments = AudioScript.questionAndAnswer(Array(items), thinkTime: 5)
    #expect(segments.count == 4)
    #expect(segments[0].pauseAfter == 5)
    #expect(try #require(segments.first).text.hasPrefix("Question 1"))
  }
}

@Suite("Topic completion")
@MainActor
struct CompletionTests {
  @Test("Marking complete toggles and counts")
  func toggles() {
    let store = ProgressStore(fileURL: nil)
    store.toggleComplete(.mvc)
    #expect(store.isComplete(.mvc))
    #expect(store.completedCount == 1)
    store.toggleComplete(.mvc)
    #expect(!store.isComplete(.mvc))
  }

  @Test("Completion survives a relaunch, and older progress files still load")
  func persistsAndMigrates() throws {
    let url = FileManager.default.temporaryDirectory.appending(path: "progress-\(UUID()).json")
    defer { try? FileManager.default.removeItem(at: url) }
    // A file written before completion existed:
    try Data(#"{"entries":{},"practiceDays":["2026-11-28"]}"#.utf8).write(to: url)
    let old = ProgressStore(fileURL: url)
    #expect(old.practiceDays.contains("2026-11-28"))
    old.toggleComplete(.viper)
    #expect(ProgressStore(fileURL: url).isComplete(.viper))
  }
}

@Suite("Voice style")
struct VoiceStyleTests {
  @Test("SSML adds breaths between sentences and escapes XML")
  func ssml() {
    let ssml = VoiceStyle.ssml("Use A & B. Then C? Done!")
    #expect(ssml.hasPrefix("<speak>") && ssml.hasSuffix("</speak>"))
    #expect(ssml.contains("&amp;"))
    #expect(ssml.components(separatedBy: "<break").count == 3)
  }
}
