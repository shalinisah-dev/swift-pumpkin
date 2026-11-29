import SwiftUI

// FEATURE MODULE — INTERFACE half.
// Tiny and stable: just the contract. Other features depend on THIS module,
// so they compile without the implementation and don't rebuild when it changes.
// (Point-Free's isowords splits its app into dozens of modules this way, and runs
// "preview apps" that build one feature in isolation.)

/// Contract for the thanks-history feature. Screens depend on this, never on the implementation.
@MainActor
public protocol ThanksHistoryProviding {
  /// Navigation title for the feature.
  var title: String { get }
  /// Builds the feature's root view.
  func makeHistoryView() -> AnyView
}
