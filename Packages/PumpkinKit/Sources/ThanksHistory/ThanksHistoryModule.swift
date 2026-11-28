import SwiftUI
import PumpkinDomain
import ThanksHistoryInterface

// FEATURE MODULE — IMPLEMENTATION half.
// Only the composition root (AppContainer) imports this module.
// Everything except the entry point is `internal`: the screens, the grouping
// logic and the row views are invisible to the rest of the app.

@MainActor
public struct ThanksHistoryModule: ThanksHistoryProviding {
    private let notes: any NoteStoring

    public init(notes: any NoteStoring) { self.notes = notes }

    public var title: String { "Thanks by pumpkin" }

    public func makeHistoryView() -> AnyView { AnyView(HistoryScreen(notes: notes)) }
}

struct HistoryScreen: View {
    let notes: any NoteStoring
    @State private var groups: [(pumpkin: Pumpkin, names: [String])] = []

    var body: some View {
        List {
            if groups.isEmpty {
                Text("No thanks yet. Save one from any pattern screen.").foregroundStyle(.secondary)
            }
            ForEach(groups, id: \.pumpkin) { group in
                Section("\(group.pumpkin.emoji) \(group.pumpkin.displayName)") {
                    ForEach(Array(group.names.enumerated()), id: \.offset) { _, name in Text(name) }
                }
            }
        }
        .task { groups = Self.group((try? await notes.all()) ?? []) }
    }

    static func group(_ all: [ThankYouNote]) -> [(pumpkin: Pumpkin, names: [String])] {
        Pumpkin.allCases.compactMap { pumpkin in
            let names = all.filter { $0.pumpkin == pumpkin }.map(\.recipient)
            return names.isEmpty ? nil : (pumpkin, names)
        }
    }
}
