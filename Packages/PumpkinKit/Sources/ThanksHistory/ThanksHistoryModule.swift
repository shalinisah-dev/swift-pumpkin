import PumpkinDomain
import SwiftUI
import ThanksHistoryInterface

// FEATURE MODULE — IMPLEMENTATION half.
// Only the composition root (AppContainer) imports this module.
// Everything except the entry point is `internal`: the screens, the grouping
// logic and the row views are invisible to the rest of the app.

/// Implementation of `ThanksHistoryProviding`. Only the composition root imports this module.
@MainActor
public struct ThanksHistoryModule: ThanksHistoryProviding {
  private let notes: any NoteStoring

  /// Creates the feature backed by the given note store.
  public init(notes: any NoteStoring) { self.notes = notes }

  /// Navigation title for the feature.
  public var title: String { "Thanks by pumpkin" }

  /// Builds the history screen, grouped by pumpkin.
  public func makeHistoryView() -> AnyView { AnyView(HistoryScreen(notes: notes)) }
}

/// Notes grouped by pumpkin, in `Pumpkin.allCases` order, skipping empty groups.
/// Pure and internal: unit-tested in PumpkinKitTests via `@testable import`.
struct PumpkinGroup: Identifiable, Equatable {
  let pumpkin: Pumpkin
  let notes: [ThankYouNote]
  var id: Pumpkin { pumpkin }

  static func grouping(_ all: [ThankYouNote]) -> [PumpkinGroup] {
    Pumpkin.allCases.compactMap { pumpkin in
      let notes = all.filter { $0.pumpkin == pumpkin }
      return notes.isEmpty ? nil : PumpkinGroup(pumpkin: pumpkin, notes: notes)
    }
  }
}

struct HistoryScreen: View {
  let notes: any NoteStoring
  @State private var groups: [PumpkinGroup] = []
  @State private var loadError: String?

  var body: some View {
    List {
      if let loadError {
        Text("Couldn't load thanks: \(loadError)").foregroundStyle(.red)
      } else if groups.isEmpty {
        Text("No thanks yet. Save one from any pattern screen.").foregroundStyle(.secondary)
      }
      ForEach(groups) { group in
        Section("\(group.pumpkin.emoji) \(group.pumpkin.displayName)") {
          ForEach(group.notes) { note in Text(note.recipient) }
        }
      }
    }
    .task(load)
  }

  private func load() async {
    do {
      groups = PumpkinGroup.grouping(try await notes.all())
      loadError = nil
    } catch {
      loadError = error.localizedDescription
    }
  }
}
