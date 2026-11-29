import Foundation

/// One spoken chunk: a lesson section, a question, an answer.
struct AudioSegment: Identifiable, Hashable {
  let id: Int
  let title: String
  let text: String
  /// Silence after this segment, e.g. thinking time after a question.
  var pauseAfter: Double = 0.6
}

/// Turns lessons and interview cards into something that sounds right read aloud:
/// tables become sentences, code becomes a pointer to the app, acronyms are spelled out.
enum AudioScript {
  static func lesson(for pattern: PatternID) -> [AudioSegment] {
    let lesson = pattern.lesson
    var parts: [(String, String, Double)] = []
    parts.append(
      ("What it is", "\(pattern.info.title). \(lesson.definition) \(pattern.info.whatItIs)", 0.8))

    if let concept = pattern.concept {
      let roles = concept.roles.map { "\($0.component): \($0.responsibility)." }
      parts.append(
        ("Architecture", "The roles. " + roles.joined(separator: " ") + " " + concept.caption, 0.8))
    }
    if let example = lesson.example {
      let notes = example.parts.map { "\($0.heading). \($0.note)" }.joined(separator: " ")
      parts.append(
        (
          example.title,
          "There's a code example in the app: \(example.title). \(example.intro) \(notes)", 0.8
        ))
    }
    for flow in lesson.executionFlows {
      let steps = flow.steps.enumerated().map {
        "Step \($0.offset + 1), \($0.element.component): \($0.element.action)"
      }
      parts.append(("Execution flow", "\(flow.title). " + steps.joined(separator: " "), 0.8))
    }
    for comparison in [lesson.comparison].compactMap({ $0 }) + lesson.moreComparisons {
      parts.append((comparison.title, spoken(comparison), 0.8))
    }
    parts.append((lesson.scaleTitle, lesson.scaleBody.joined(separator: " "), 0.8))
    let when = lesson.whenBullets.map { "\($0.situation): \($0.choice)" }.joined(separator: " ")
    parts.append((lesson.whenTitle, when + " " + lesson.closing.joined(separator: " "), 1.0))

    var segments = parts.enumerated().map { index, part in
      AudioSegment(id: index, title: part.0, text: speakable(part.1), pauseAfter: part.2)
    }
    segments += questionAndAnswer(
      pattern.deck.map { DeckItem(pattern: pattern, card: $0) }, startingAt: segments.count)
    return segments
  }

  /// Question, a pause to answer in your head, then the answer.
  static func questionAndAnswer(
    _ items: [DeckItem], startingAt start: Int = 0, thinkTime: Double = 5
  )
    -> [AudioSegment]
  {
    var segments: [AudioSegment] = []
    for (index, item) in items.enumerated() {
      let number = index + 1
      segments.append(
        AudioSegment(
          id: start + index * 2, title: "Question \(number)",
          text: speakable("Question \(number). \(item.card.question)"), pauseAfter: thinkTime))
      segments.append(
        AudioSegment(
          id: start + index * 2 + 1, title: "Answer \(number)",
          text: speakable("Answer. \(item.card.answer)"), pauseAfter: 1.2))
    }
    return segments
  }

  /// Tables don't read aloud; rows do. "Boilerplate: MVC, low. MVVM, moderate."
  static func spoken(_ comparison: PatternLesson.Comparison) -> String {
    let rows = comparison.rows.map { row in
      let cells = zip(comparison.columns, row.values).map { "\($0.name), \($1)" }
      return "\(row.label): " + cells.joined(separator: ". ") + "."
    }
    return "\(comparison.title). " + rows.joined(separator: " ")
  }

  /// Read-aloud cleanup: strip markdown, expand symbols, spell out acronyms.
  static func speakable(_ text: String) -> String {
    var result = text
    for (symbol, words) in [
      ("`", ""), ("**", ""), ("→", " to "), ("↔", " and "), ("≥", " at least "),
      ("e.g.", "for example"),
      (" vs ", " versus "), ("@", ""), ("&", " and "),
    ] {
      result = result.replacing(symbol, with: words)
    }
    for (pattern, words) in pronunciations {
      result = result.replacing(pattern, with: words)
    }
    return result.replacing(/\s{2,}/, with: " ")
  }

  /// Whole-word acronyms a speech voice mangles. Computed, because `Regex` isn't Sendable
  /// and can't live in shared static storage under Swift 6.
  private static var pronunciations: [(Regex<Substring>, String)] {
    [
      (/\bMVVM-R\b/, "M V V M with a router"),
      (/\bMVVM\b/, "M V V M"),
      (/\bMVC\b/, "M V C"),
      (/\bMVP\b/, "M V P"),
      (/\bVIP\b/, "V I P"),
      (/\bTCA\b/, "T C A"),
      (/\bUIKit\b/, "U I Kit"),
      (/\bUI\b/, "U I"),
      (/\bAPI\b/, "A P I"),
      (/\bAPIs\b/, "A P Is"),
      (/\bSPM\b/, "S P M"),
      (/\bDI\b/, "D I"),
      (/\bP0\b/, "P zero"),
      (/\bP1\b/, "P one"),
      (/\bVC\b/, "view controller"),
    ]
  }
}
