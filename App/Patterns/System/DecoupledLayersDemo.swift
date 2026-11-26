import SwiftUI
import PumpkinDomain

/// Layers in this repo, and which way the arrows point.
/// The rows mirror Packages/PumpkinKit/Package.swift exactly.
struct DecoupledLayersDemo: View {
    @Environment(AppContainer.self) private var container
    @State private var noteCount = 0

    private let layers: [(name: String, role: String, imports: String)] = [
        ("App (UI)", "Screens, view models, composition root", "imports PumpkinDomain (+ facades only in AppContainer)"),
        ("PumpkinDomain", "ThankYouNote, Pumpkin, NoteRules, ports", "imports nothing but Foundation"),
        ("PumpkinStorage", "ThanksVault facade → JSON file / memory", "imports PumpkinDomain"),
        ("PumpkinRPC", "PumpkinPatchClient facade → envelopes, transports", "imports PumpkinDomain"),
    ]

    var body: some View {
        Form {
            Section {
                VStack(spacing: 6) {
                    LayerBox("App (UI)", color: .orange)
                    Image(systemName: "arrow.down")
                    LayerBox("PumpkinDomain", color: .green)
                    HStack(spacing: 24) {
                        Image(systemName: "arrow.up")
                        Image(systemName: "arrow.up")
                    }
                    HStack {
                        LayerBox("PumpkinStorage", color: .brown)
                        LayerBox("PumpkinRPC", color: .purple)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            } header: {
                Text("Every arrow points at the domain")
            }

            ForEach(layers, id: \.name) { layer in
                Section(layer.name) {
                    Text(layer.role)
                    Text(layer.imports).font(.caption.monospaced()).foregroundStyle(.secondary)
                }
            }

            Section("Live check") {
                Text("Notes in the store, read through the NoteStoring port: \(noteCount)")
                Text("This screen can't tell whether that's a JSON file, SQLite or CloudKit. Swapping it is one line in AppContainer.live().")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .task(id: container.revision) {
            noteCount = (try? await container.notes.all().count) ?? 0
        }
    }
}

private struct LayerBox: View {
    let title: String
    let color: Color
    init(_ title: String, color: Color) { self.title = title; self.color = color }

    var body: some View {
        Text(title)
            .font(.caption.bold())
            .padding(.horizontal, 12).padding(.vertical, 8)
            .background(color.opacity(0.18), in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(color))
    }
}
