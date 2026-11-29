import SwiftUI

/// A source file bundled with the app (see the "Bundle source" build script).
struct SourceFile: Identifiable {
  let path: String
  var id: String { path }
  var name: String { (path as NSString).lastPathComponent }

  /// The file's text, or nil if it wasn't bundled.
  func load() -> String? {
    guard let root = Bundle.main.resourceURL else { return nil }
    return try? String(contentsOf: root.appending(path: "Source/\(path)"), encoding: .utf8)
  }
}

/// Read the real code behind a pattern, on the phone.
struct SourceViewer: View {
  let file: SourceFile
  @Environment(\.dismiss) private var dismiss
  @State private var text: String?
  @State private var didLoad = false

  var body: some View {
    NavigationStack {
      Group {
        if let text {
          ScrollView {
            CodeBlock(code: text, title: file.path)
              .padding()
          }
          .background(SwiftTheme.background)
        } else if didLoad {
          ContentUnavailableView(
            "Source not bundled", systemImage: "doc.questionmark",
            description: Text(file.path))
        } else {
          ProgressView()
        }
      }
      .navigationTitle(file.name)
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .confirmationAction) {
          Button("Done") { dismiss() }
        }
      }
    }
    .task {
      text = file.load()
      didLoad = true
    }
    .accessibilityIdentifier("sourceViewer")
  }
}
