import SwiftUI

/// Swift code on a dark, Xcode-style editor background with syntax colors,
/// so examples read like real code rather than plain text.
struct CodeBlock: View {
  let code: String
  var title: String? = nil

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      if let title {
        HStack(spacing: 6) {
          Image(systemName: "swift").foregroundStyle(.orange)
          Text(title).font(.caption.monospaced()).foregroundStyle(SwiftTheme.plain.opacity(0.7))
          Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(SwiftTheme.chrome)
      }
      // No soft wrap, so indentation holds. Scrolls sideways; the fade says there's more.
      ScrollView(.horizontal) {
        Text(SwiftHighlighter.highlight(code))
          .font(.caption2.monospaced())
          .lineSpacing(3)
          .textSelection(.enabled)
          .fixedSize(horizontal: true, vertical: false)
          .padding(12)
      }
      .scrollIndicators(.visible)
      .overlay(alignment: .trailing) {
        LinearGradient(
          colors: [SwiftTheme.background.opacity(0), SwiftTheme.background],
          startPoint: .leading, endPoint: .trailing
        )
        .frame(width: 20)
        .allowsHitTesting(false)
      }
    }
    .background(SwiftTheme.background, in: .rect(cornerRadius: 10))
    .clipShape(.rect(cornerRadius: 10))
    .environment(\.colorScheme, .dark)
  }
}

/// Colors modeled on Xcode's default dark theme. Fixed on purpose: code is always dark.
enum SwiftTheme {
  static let background = Color(red: 0.12, green: 0.12, blue: 0.14)
  static let chrome = Color(red: 0.17, green: 0.17, blue: 0.2)
  static let plain = Color(red: 0.87, green: 0.87, blue: 0.88)
  static let keyword = Color(red: 0.99, green: 0.37, blue: 0.64)
  static let type = Color(red: 0.36, green: 0.85, blue: 1.0)
  static let string = Color(red: 0.99, green: 0.42, blue: 0.36)
  static let comment = Color(red: 0.51, green: 0.55, blue: 0.6)
  static let number = Color(red: 0.82, green: 0.75, blue: 0.41)
  static let attribute = Color(red: 0.99, green: 0.56, blue: 0.25)
}

/// A small single-pass Swift tokenizer. Good enough for teaching snippets and the
/// app's own sources; not a compiler.
enum SwiftHighlighter {
  static let keywords: Set<String> = [
    "actor", "any", "as", "associatedtype", "async", "await", "break", "case", "catch", "class",
    "continue", "default", "defer", "deinit", "do", "else", "enum", "extension", "fallthrough",
    "false", "fileprivate", "final", "for", "func", "guard", "if", "import", "in", "init",
    "inout", "internal", "is", "isolated", "lazy", "let", "mutating", "nil", "nonisolated",
    "open", "operator", "override", "private", "protocol", "public", "repeat", "required",
    "rethrows", "return", "self", "Self", "some", "static", "struct", "subscript", "super",
    "switch", "throw", "throws", "true", "try", "typealias", "var", "weak", "where", "while",
    "consuming", "borrowing", "sending", "package",
  ]

  static func highlight(_ code: String) -> AttributedString {
    var result = AttributedString()
    let chars = Array(code)
    var i = 0

    func emit(_ text: String, _ color: Color) {
      var piece = AttributedString(text)
      piece.foregroundColor = color
      result += piece
    }

    while i < chars.count {
      let c = chars[i]
      let next: Character? = i + 1 < chars.count ? chars[i + 1] : nil

      if c == "/" && next == "/" {  // line comment
        var j = i
        while j < chars.count && chars[j] != "\n" { j += 1 }
        emit(String(chars[i..<j]), SwiftTheme.comment)
        i = j
      } else if c == "/" && next == "*" {  // block comment
        var j = i + 2
        while j + 1 < chars.count && !(chars[j] == "*" && chars[j + 1] == "/") { j += 1 }
        j = min(chars.count, j + 2)
        emit(String(chars[i..<j]), SwiftTheme.comment)
        i = j
      } else if c == "\"" {  // string literal, honoring escapes
        var j = i + 1
        while j < chars.count && chars[j] != "\"" && chars[j] != "\n" {
          j += chars[j] == "\\" ? 2 : 1
        }
        j = min(chars.count, j + 1)
        emit(String(chars[i..<j]), SwiftTheme.string)
        i = j
      } else if c == "@" || c == "#" {  // attributes and directives
        var j = i + 1
        while j < chars.count && (chars[j].isLetter || chars[j].isNumber || chars[j] == "_") {
          j += 1
        }
        emit(String(chars[i..<j]), SwiftTheme.attribute)
        i = j
      } else if c.isNumber {
        var j = i
        while j < chars.count && (chars[j].isNumber || chars[j] == "." || chars[j] == "_") {
          j += 1
        }
        emit(String(chars[i..<j]), SwiftTheme.number)
        i = j
      } else if c.isLetter || c == "_" {
        var j = i
        while j < chars.count && (chars[j].isLetter || chars[j].isNumber || chars[j] == "_") {
          j += 1
        }
        let word = String(chars[i..<j])
        let color: Color =
          keywords.contains(word)
          ? SwiftTheme.keyword
          : (word.first?.isUppercase == true ? SwiftTheme.type : SwiftTheme.plain)
        emit(word, color)
        i = j
      } else {
        emit(String(c), SwiftTheme.plain)
        i += 1
      }
    }
    return result
  }
}
