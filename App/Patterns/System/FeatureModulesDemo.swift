import SwiftUI
import ThanksHistoryInterface   // ← the interface only. Try `import ThanksHistory` here: it works, but it's the one import code review should reject.

/// This screen knows a history feature exists and nothing about how it's built.
struct FeatureModulesDemo: View {
    @Environment(AppContainer.self) private var container

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Rendered by the ThanksHistory module through `any ThanksHistoryProviding`.")
                Text("Its screen, grouping logic and rows are `internal` to that package.")
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
            .padding()
            container.history.makeHistoryView()
                .id(container.revision)
        }
        .navigationTitle(container.history.title)
    }
}
