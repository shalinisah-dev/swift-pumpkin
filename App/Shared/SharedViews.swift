import PumpkinDomain
import SwiftUI
import UIKit

/// The "Learn" tab: numbered info cards from definition to "when I'd use it".
struct PatternLearnView: View {
  let pattern: PatternID
  /// Moves to the next tab, so the path through a pattern is always obvious.
  var onNext: () -> Void = {}

  /// Numbered sections in teaching order; optional ones appear only when a lesson has them.
  private var sections: [(title: String, content: AnyView)] {
    let lesson = pattern.lesson
    var result: [(String, AnyView)] = [
      (
        "What it is",
        AnyView(
          VStack(alignment: .leading, spacing: 8) {
            Text(lesson.definition).font(.body)
            BulletList(paragraph: pattern.info.whatItIs).foregroundStyle(.secondary)
          })
      )
    ]
    if let concept = pattern.concept {
      result.append(
        (
          "Architecture",
          AnyView(
            VStack(alignment: .leading, spacing: 16) {
              ConceptDiagramView(diagram: concept)
              RolesTable(roles: concept.roles)
            })
        ))
    }
    if let example = lesson.example {
      result.append((example.title, AnyView(CodeExampleView(example: example))))
    }
    if !lesson.executionFlows.isEmpty {
      result.append(("Execution flow", AnyView(ExecutionFlowView(flows: lesson.executionFlows))))
    }
    for comparison in [lesson.comparison].compactMap({ $0 }) + lesson.moreComparisons {
      result.append((comparison.title, AnyView(ComparisonView(comparison: comparison))))
    }
    result.append((lesson.scaleTitle, AnyView(ScaleSectionView(lesson: lesson))))
    result.append((lesson.whenTitle, AnyView(WhenToUseView(lesson: lesson))))
    return result
  }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 16) {
        ForEach(Array(sections.enumerated()), id: \.element.title) { index, section in
          InfoCard(number: index + 1, title: section.title) { section.content }
        }
        CompleteTopicCard(pattern: pattern)
        VStack(spacing: 10) {
          Button(action: onNext) {
            Label("Next: In this app", systemImage: "arrow.right")
              .frame(maxWidth: .infinity)
          }
          .buttonStyle(.bordered)
          .controlSize(.large)
          .accessibilityIdentifier("learn.next")
          if pattern == .viper {
            NavigationLink(value: ExtraScreen.mvvmVsViper) {
              Label("Next: MVVM-R vs VIPER", systemImage: "arrow.left.arrow.right")
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
          }
        }
      }
      .padding()
    }
    .background(Color(.systemGroupedBackground))
  }
}

/// "Done with this topic?" Your own call, shown on the patch as a checkmark.
private struct CompleteTopicCard: View {
  let pattern: PatternID
  @Environment(AppContainer.self) private var container

  var body: some View {
    let isComplete = container.progress.isComplete(pattern)
    VStack(spacing: 10) {
      Text(isComplete ? "Topic complete" : "Done with this topic?").font(.headline)
      Button(action: toggle) {
        Label(
          isComplete ? "Completed" : "Mark complete",
          systemImage: isComplete ? "checkmark.circle.fill" : "checkmark.circle"
        )
        .frame(maxWidth: .infinity)
      }
      .buttonStyle(.borderedProminent)
      .tint(isComplete ? .green : .orange)
      .controlSize(.large)
      .accessibilityIdentifier("complete.learn")
      if isComplete {
        Button("Undo", action: toggle).font(.caption)
      }
    }
    .padding()
    .frame(maxWidth: .infinity)
    .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 16))
  }

  private func toggle() {
    withAnimation(.bouncy) { container.progress.toggleComplete(pattern) }
  }
}

/// One numbered lesson section, styled as a card.
struct InfoCard<Content: View>: View {
  let number: Int
  let title: String
  @ViewBuilder let content: Content

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text("\(number). \(title)")
        .font(.title3.bold())
        .accessibilityAddTraits(.isHeader)
      content
    }
    .padding()
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 16))
  }
}

/// The "In this app" tab: how SwiftPumpkin wires the pattern, then the live demo.
struct InThisAppView<Demo: View>: View {
  let pattern: PatternID
  let demo: Demo
  @State private var showsWiring = true
  @State private var openFile: SourceFile?

  var body: some View {
    VStack(spacing: 0) {
      DisclosureGroup("How it's wired here", isExpanded: $showsWiring) {
        VStack(alignment: .leading, spacing: 8) {
          PatternDiagramView(steps: pattern.diagram)
          ScrollView(.horizontal) {
            HStack(spacing: 6) {
              ForEach(pattern.info.files, id: \.self) { path in
                Button {
                  openFile = SourceFile(path: path)
                } label: {
                  Label((path as NSString).lastPathComponent, systemImage: "doc.text")
                    .font(.caption.monospaced())
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .accessibilityIdentifier("source.\((path as NSString).lastPathComponent)")
              }
            }
          }
          .scrollIndicators(.hidden)
        }
        .padding(.top, 8)
      }
      .font(.subheadline.bold())
      .padding()
      .accessibilityIdentifier("inThisApp.wiring")
      Divider()
      demo
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    .sheet(item: $openFile) { SourceViewer(file: $0) }
    // Give the live demo the room when someone starts typing.
    .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification))
    {
      _ in
      withAnimation(.snappy) { showsWiring = false }
    }
  }
}

/// A standalone side-by-side comparison, reachable from the home list.
struct ComparisonScreen: View {
  let comparisons: [PatternLesson.Comparison]

  var body: some View {
    ScrollView {
      VStack(spacing: 16) {
        ForEach(Array(comparisons.enumerated()), id: \.element.title) { index, comparison in
          InfoCard(number: index + 1, title: comparison.title) {
            ComparisonView(comparison: comparison)
          }
        }
      }
      .padding()
    }
    .background(Color(.systemGroupedBackground))
    .navigationTitle("Compare")
    .navigationBarTitleDisplayMode(.inline)
  }
}

/// Hosts a UIKit view controller inside the SwiftUI catalog.
struct UIKitScreen<VC: UIViewController>: UIViewControllerRepresentable {
  let make: @MainActor () -> VC
  init(_ make: @escaping @MainActor () -> VC) { self.make = make }

  func makeUIViewController(context: Context) -> VC { make() }
  func updateUIViewController(_ uiViewController: VC, context: Context) {}
}

struct PumpkinPicker: View {
  @Binding var selection: Pumpkin

  var body: some View {
    Picker("Pumpkin", selection: $selection) {
      ForEach(Pumpkin.allCases) { pumpkin in
        Text(pumpkin.emoji).tag(pumpkin)
      }
    }
    .pickerStyle(.segmented)
    .accessibilityIdentifier("pumpkinPicker")
  }
}

struct NoteRow: View {
  let note: ThankYouNote

  var body: some View {
    HStack(alignment: .top, spacing: 12) {
      Text(note.pumpkin.emoji).font(.title)
      VStack(alignment: .leading, spacing: 2) {
        Text("To \(note.recipient)").font(.headline)
        Text(note.message).font(.callout)
        Text(note.pumpkin.displayName).font(.caption).foregroundStyle(.secondary)
      }
    }
  }
}

struct SavedNotesView: View {
  @Environment(AppContainer.self) private var container
  @State private var notes: [ThankYouNote] = []

  var body: some View {
    List {
      if notes.isEmpty {
        ContentUnavailableView(
          "No thanks yet", systemImage: "leaf",
          description: Text("Save a note from any pattern screen."))
      }
      ForEach(notes) { NoteRow(note: $0) }
    }
    .navigationTitle("Saved thanks")
    .toolbar {
      Button("Clear", role: .destructive) {
        Task {
          try? await container.notes.deleteAll()
          container.didSave()
        }
      }
      .disabled(notes.isEmpty)
    }
    .task(id: container.revision) {
      notes = (try? await container.notes.all()) ?? []
    }
  }
}

// MARK: - A plain UIKit form, reused by the UIKit patterns.
// It is a dumb View: it exposes controls and knows nothing about saving.

final class NoteFormView: UIView {
  let recipientField = UITextField()
  let messageField = UITextField()
  let pumpkinControl = UISegmentedControl(items: Pumpkin.allCases.map(\.emoji))
  let saveButton = UIButton(configuration: .filled())
  let statusLabel = UILabel()

  var selectedPumpkin: Pumpkin { Pumpkin.allCases[max(0, pumpkinControl.selectedSegmentIndex)] }

  override init(frame: CGRect) {
    super.init(frame: frame)
    backgroundColor = .systemBackground

    recipientField.placeholder = "Who are you thanking?"
    recipientField.borderStyle = .roundedRect
    recipientField.accessibilityIdentifier = "recipientField"
    messageField.placeholder = "Thank you for…"
    messageField.borderStyle = .roundedRect
    messageField.accessibilityIdentifier = "messageField"
    pumpkinControl.selectedSegmentIndex = 0
    saveButton.configuration?.title = "Save thanks"
    saveButton.configuration?.baseBackgroundColor = .systemOrange
    saveButton.accessibilityIdentifier = "saveButton"
    statusLabel.numberOfLines = 0
    statusLabel.font = .preferredFont(forTextStyle: .footnote)
    statusLabel.textColor = .secondaryLabel
    statusLabel.accessibilityIdentifier = "statusLabel"

    let stack = UIStackView(arrangedSubviews: [
      recipientField, messageField, pumpkinControl, saveButton, statusLabel,
    ])
    stack.axis = .vertical
    stack.spacing = 12
    stack.translatesAutoresizingMaskIntoConstraints = false
    addSubview(stack)
    NSLayoutConstraint.activate([
      stack.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor, constant: 16),
      stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
      stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
    ])
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }
}
