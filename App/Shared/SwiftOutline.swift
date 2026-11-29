import Foundation

/// Condenses a type's source into an outline: declaration, stored properties and member
/// signatures, with bodies collapsed to `{ … }`. Like the snippets on documentation sites.
enum SwiftOutline {
  /// The outline of the first type named `name` in `source`, or nil if it isn't declared there.
  static func outline(of name: String, in source: String, maxLines: Int = 40) -> String? {
    let lines = source.components(separatedBy: "\n")
    let declaration = try? Regex(
      #"^\s*(?:@\w+(?:\([^)]*\))?\s+)*(?:(?:public|private|fileprivate|internal|final|open|nonisolated)\s+)*(?:class|struct|enum|protocol|actor|extension)\s+"#
        + NSRegularExpression.escapedPattern(for: name) + #"\b"#)
    guard let declaration, let start = lines.firstIndex(where: { $0.contains(declaration) })
    else { return nil }

    var output: [String] = []
    // Keep attributes on the lines just above (e.g. @MainActor, @Observable).
    var attributeStart = start
    while attributeStart > 0,
      lines[attributeStart - 1].trimmingCharacters(in: .whitespaces).hasPrefix("@")
    {
      attributeStart -= 1
    }
    output += lines[attributeStart..<start]

    var depth = 0
    var pending: [String] = []  // a member signature spread over several lines
    var skipDepth: Int?  // inside a collapsed body: skip until depth returns here

    for index in start..<lines.count {
      let line = lines[index]
      let trimmed = line.trimmingCharacters(in: .whitespaces)
      let before = depth
      depth += braceDelta(line)

      if index == start {
        output.append(line)
        if depth <= 0 { break }  // one-line declaration
        continue
      }
      if let target = skipDepth {
        if depth <= target { skipDepth = nil }
        continue
      }
      if before == 1 && depth <= 0 {  // the type's closing brace
        output.append(line)
        break
      }
      guard before == 1 else { continue }

      if pending.isEmpty {
        if trimmed.isEmpty {
          if output.last?.trimmingCharacters(in: .whitespaces).isEmpty == false {
            output.append("")
          }
          continue
        }
        if trimmed.hasPrefix("//") && !trimmed.hasPrefix("// MARK") { continue }
      }

      let group = pending + [line]
      let text = group.joined(separator: "\n")
      if parenBalance(text) > 0 {
        pending = group  // signature continues on the next line
        continue
      }
      pending = []
      if depth > 1, let brace = text.lastIndex(of: "{") {
        // Member with a multi-line body: keep the signature, collapse the body.
        output.append(String(text[..<brace]).replacing(/\s+$/, with: "") + " { … }")
        skipDepth = 1
      } else {
        output += group  // stored property, requirement, or one-line member
      }
    }

    var result = Array(output.prefix(maxLines))
    if output.count > maxLines {
      result.append("  …")
      if let last = output.last { result.append(last) }
    }
    return result.joined(separator: "\n")
  }

  /// Open parentheses minus closed ones; > 0 means a signature continues.
  private static func parenBalance(_ text: String) -> Int {
    text.reduce(0) { $0 + ($1 == "(" ? 1 : $1 == ")" ? -1 : 0) }
  }

  /// Net `{` minus `}` on a line, ignoring braces inside string literals and comments.
  private static func braceDelta(_ line: String) -> Int {
    var delta = 0
    var inString = false
    var previous: Character = " "
    for character in line {
      if character == "\"" && previous != "\\" { inString.toggle() }
      if !inString {
        if character == "/" && previous == "/" { break }
        if character == "{" { delta += 1 }
        if character == "}" { delta -= 1 }
      }
      previous = character
    }
    return delta
  }
}

/// Finds which bundled source file declares a type.
enum SourceIndex {
  /// The first identifier in a diagram label: "ThanksVault.onDisk()" → "ThanksVault".
  static func typeName(from label: String) -> String? {
    label.split(whereSeparator: { !$0.isLetter && !$0.isNumber && $0 != "_" })
      .map(String.init)
      .first { $0.first?.isUppercase == true && $0 != "Task" }
  }

  /// The outline and file path for a type, searching all bundled sources.
  static func snippet(for name: String) -> (path: String, outline: String)? {
    guard let root = Bundle.main.resourceURL?.appending(path: "Source"),
      let files = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil)
    else { return nil }
    for case let url as URL in files where url.pathExtension == "swift" {
      guard let text = try? String(contentsOf: url, encoding: .utf8),
        let outline = SwiftOutline.outline(of: name, in: text)
      else { continue }
      let path = url.path().replacing(root.path() + "/", with: "")
      return (path, outline)
    }
    return nil
  }
}
