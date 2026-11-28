import SwiftUI

// FEATURE MODULE — INTERFACE half.
// Tiny and stable: just the contract. Other features depend on THIS module,
// so they compile without the implementation and don't rebuild when it changes.
// (Point-Free's isowords splits its app into dozens of modules this way, and runs
// "preview apps" that build one feature in isolation.)

@MainActor
public protocol ThanksHistoryProviding {
    var title: String { get }
    func makeHistoryView() -> AnyView
}
