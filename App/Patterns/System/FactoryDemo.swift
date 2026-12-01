import PumpkinDomain
import SwiftUI
import UIKit

// MARK: - Factory: callers ask for a *kind* of screen, never a concrete type.
// One place knows how to build each screen and what it needs, so call sites
// don't grow `if mvvm { ... } else { ... }` and dependencies stay in one spot.
// Every make() returns a NEW instance, so no state is shared between screens.

@MainActor
struct NoteScreenFactory {
  enum Kind: String, CaseIterable, Identifiable {
    case mvc = "MVC"
    case mvvm = "MVVM"
    var id: String { rawValue }
  }

  let notes: any NoteStoring
  let onSaved: () -> Void

  func make(_ kind: Kind) -> UIViewController {
    switch kind {
    case .mvc: MVCNoteViewController(notes: notes, onSaved: onSaved)
    case .mvvm: MVVMNoteViewController(viewModel: NoteViewModel(notes: notes, onSaved: onSaved))
    }
  }
}

struct FactoryDemo: View {
  @Environment(AppContainer.self) private var container
  @State private var kind: NoteScreenFactory.Kind = .mvvm

  var body: some View {
    VStack(spacing: 0) {
      VStack(alignment: .leading, spacing: 8) {
        Picker("Factory makes", selection: $kind) {
          ForEach(NoteScreenFactory.Kind.allCases) { Text($0.rawValue).tag($0) }
        }
        .pickerStyle(.segmented)
        Text("factory.make(.\(kind.rawValue.lowercased())) returns a UIViewController:")
          .font(.caption).foregroundStyle(.secondary)
      }
      .padding()
      let factory = NoteScreenFactory(notes: container.notes, onSaved: container.didSave)
      UIKitScreen { factory.make(kind) }
        .id(kind)  // new kind → new instance from the factory
    }
  }
}
