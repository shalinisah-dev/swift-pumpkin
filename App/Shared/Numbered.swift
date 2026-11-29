import Foundation

/// A value plus an identity allocated when it is stored, not derived from its position.
///
/// Lists in this app insert new lines at the top. With `id: \.offset`, every insert
/// shifts every row's identity, so SwiftUI rebuilds them all. The completion-handler
/// demo also stores the *same* note twice, so the note's own `id` would collide.
struct Numbered<Value>: Identifiable {
  let id: Int
  let value: Value
}

extension Numbered: Equatable where Value: Equatable {}

/// A line in an on-screen log.
typealias LogLine = Numbered<String>

extension Array {
  /// Inserts `value` at the top with the next unused identity.
  mutating func prepend<Value>(_ value: Value) where Element == Numbered<Value> {
    insert(Numbered(id: (map(\.id).max() ?? 0) + 1, value: value), at: 0)
  }

  /// Appends `value` with the next unused identity.
  mutating func appendNumbered<Value>(_ value: Value) where Element == Numbered<Value> {
    append(Numbered(id: (map(\.id).max() ?? 0) + 1, value: value))
  }
}
