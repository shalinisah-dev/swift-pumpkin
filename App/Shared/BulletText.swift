import SwiftUI

/// Scannable text: one idea per line. Long prose is split into sentence bullets,
/// "＋" lines get a green plus and "－" lines a red minus, so trade-offs read at a glance.
struct BulletList: View {
  let lines: [String]
  var font: Font = .callout

  /// Authored points: each one stays a single bullet.
  init(_ lines: [String], font: Font = .callout) {
    self.lines = lines
    self.font = font
  }

  /// A long answer: split into sentence bullets so it scans.
  init(paragraph: String, font: Font = .callout) {
    self.lines = Bulletize.split(paragraph)
    self.font = font
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 7) {
      // `lines` is fixed for the life of the view, so indices are stable identity.
      ForEach(lines.indices, id: \.self) { index in
        BulletRow(line: lines[index], font: font)
      }
    }
  }
}

private struct BulletRow: View {
  let line: String
  let font: Font

  var body: some View {
    let marker = Bulletize.marker(for: line)
    HStack(alignment: .firstTextBaseline, spacing: 8) {
      Image(systemName: marker.symbol)
        .font(.caption2.bold())
        .foregroundStyle(marker.color)
        .accessibilityLabel(marker.spoken)
      Text(Bulletize.markdown(marker.text)).font(font)
        .fixedSize(horizontal: false, vertical: true)
    }
  }
}

enum Bulletize {
  struct Marker {
    let symbol: String
    let color: Color
    let spoken: String
    let text: String
  }

  static func marker(for line: String) -> Marker {
    if line.hasPrefix("＋") {
      return Marker(symbol: "plus", color: .green, spoken: "Pro", text: trimmed(line.dropFirst()))
    }
    if line.hasPrefix("－") {
      return Marker(symbol: "minus", color: .red, spoken: "Con", text: trimmed(line.dropFirst()))
    }
    return Marker(symbol: "circle.fill", color: .orange, spoken: "", text: line)
  }

  /// Sentence bullets, plus separate lines for each "＋"/"－" clause. Keeps code spans,
  /// decimals and abbreviations intact by only splitting at ". " before an uppercase start.
  static func split(_ text: String) -> [String] {
    var pieces: [String] = []
    for chunk in splitProsCons(text) {
      pieces += splitSentences(chunk)
    }
    return pieces.filter { !$0.isEmpty }
  }

  private static func splitProsCons(_ text: String) -> [String] {
    var result: [String] = []
    var current = ""
    for character in text {
      if character == "＋" || character == "－", !current.trimmingCharacters(in: .whitespaces).isEmpty
      {
        result.append(trimmed(current[...]))
        current = ""
      }
      current.append(character)
    }
    result.append(trimmed(current[...]))
    return result
  }

  private static func splitSentences(_ text: String) -> [String] {
    // Keep pros/cons lines whole: they're already one idea.
    if text.hasPrefix("＋") || text.hasPrefix("－") { return [text] }
    let chars = Array(text)
    var sentences: [String] = []
    var start = 0
    var inCode = false
    var index = 0
    while index < chars.count {
      if chars[index] == "`" { inCode.toggle() }
      let isEnd = !inCode && [".", "?", "!"].contains(chars[index])
      if isEnd, index + 2 < chars.count, chars[index + 1] == " ",
        chars[index + 2].isUppercase || chars[index + 2] == "`"
      {
        sentences.append(trimmed(chars[start...index].map(String.init).joined()[...]))
        start = index + 2
        index += 2
        continue
      }
      index += 1
    }
    if start < chars.count { sentences.append(trimmed(String(chars[start...])[...])) }
    return mergeShortFollowers(sentences)
  }

  /// A short sentence that follows another ("Size is the symptom.") reads as a stray
  /// fragment on its own line, so it joins the bullet before it. A short first sentence
  /// stays alone: it's usually the headline answer.
  static let shortSentenceWords = 6

  static func mergeShortFollowers(_ sentences: [String]) -> [String] {
    let isShort = { (text: String) in text.split(separator: " ").count <= shortSentenceWords }
    var merged: [String] = []
    for sentence in sentences {
      // Join the previous bullet, unless that bullet is itself a short headline answer.
      if isShort(sentence), let last = merged.last, !(merged.count == 1 && isShort(last)) {
        merged[merged.count - 1] = last + " " + sentence
      } else {
        merged.append(sentence)
      }
    }
    return merged
  }

  private static func trimmed(_ text: Substring) -> String {
    text.trimmingCharacters(in: .whitespaces)
  }

  /// Inline markdown: `code` and **bold**.
  static func markdown(_ text: String) -> AttributedString {
    (try? AttributedString(
      markdown: text, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)))
      ?? AttributedString(text)
  }
}
