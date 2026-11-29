import SwiftUI

/// Home: today's drill, then each section as a winding path through the patch.
/// Every pumpkin shows how far you've carved that pattern.
struct PumpkinPatchView: View {
  @Environment(AppContainer.self) private var container
  @State private var confirmReset = false

  var body: some View {
    ScrollView {
      VStack(spacing: 28) {
        TodayCard(progress: container.progress)

        NavigationLink(value: ExtraScreen.interviewPrep) {
          ShortcutCard(
            symbol: "checklist", title: "Interview prep",
            subtitle: "Prioritized architecture and design-pattern questions")
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("prep.open")

        PatchLegend()

        ForEach(PatternSection.allCases) { section in
          VStack(spacing: 0) {
            SectionBanner(title: section.rawValue)
            let patterns = PatternID.allCases.filter { $0.section == section }
            ForEach(Array(patterns.enumerated()), id: \.element) { index, pattern in
              if index > 0 {
                PathConnector(
                  from: PatchNode.offset(index - 1), to: PatchNode.offset(index))
              }
              NavigationLink(value: pattern) {
                PatchNode(
                  pattern: pattern,
                  stage: container.progress.stage(for: pattern),
                  nailed: container.progress.nailedCount(for: pattern),
                  isComplete: container.progress.isComplete(pattern))
              }
              .buttonStyle(.plain)
              .offset(x: PatchNode.offset(index))
              .accessibilityIdentifier("pattern.\(pattern.rawValue)")
              if pattern == .viper {
                NavigationLink(value: ExtraScreen.mvvmVsViper) {
                  ShortcutCard(
                    symbol: "arrow.left.arrow.right", title: "MVVM-R vs VIPER",
                    subtitle: "When one ViewModel should become a presenter and an interactor")
                }
                .buttonStyle(.plain)
                .padding(.vertical, 14)
                .accessibilityIdentifier("compare.mvvmViper")
              }
            }
            if section == .ui {
              NavigationLink(value: ExtraScreen.uiComparison) {
                ShortcutCard(
                  symbol: "square.split.3x1", title: "MVC vs MVVM vs VIPER",
                  subtitle: "Side by side, and what each one fixes")
              }
              .buttonStyle(.plain)
              .padding(.top, 20)
              .accessibilityIdentifier("compare.ui")
            }
          }
        }

        NavigationLink(value: ExtraScreen.savedNotes) {
          ShortcutCard(
            symbol: "tray.full", title: "Saved thanks",
            subtitle: "Every note you've written in the demos")
        }
        .buttonStyle(.plain)

        VStack(spacing: 6) {
          Label("Progress is stored on this device only.", systemImage: "iphone")
            .font(.caption)
            .foregroundStyle(.secondary)
          Button("Reset progress", role: .destructive) { confirmReset = true }
            .font(.caption)
            .confirmationDialog(
              "Reset all progress?", isPresented: $confirmReset, titleVisibility: .visible
            ) {
              Button("Reset progress", role: .destructive) { container.progress.resetAll() }
            } message: {
              Text("Every pumpkin goes back to a seed. This can't be undone.")
            }
        }
        .padding(.bottom, 24)
      }
      .padding()
    }
    .background(Color(.systemGroupedBackground))
  }
}

// MARK: - Today

private struct TodayCard: View {
  let progress: ProgressStore
  @Environment(AppContainer.self) private var container

  /// Hands-free version of the drill: question, a pause to answer, then the answer.
  private func listen() {
    container.audio.play(
      AudioScript.questionAndAnswer(progress.dailyDrill()), title: "Today's pumpkins")
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      HStack(alignment: .firstTextBaseline) {
        Text("Today's pumpkins").font(.title2.bold())
        Spacer()
        Text(
          "\(progress.completedCount) of \(PatternID.allCases.count) done · \(progress.carvedCount) carved"
        )
        .font(.subheadline.monospacedDigit())
        .foregroundStyle(.secondary)
      }
      Text("Five quick interview cards, starting with the ones you found shaky.")
        .font(.callout)
        .foregroundStyle(.secondary)
      HStack(spacing: 6) {
        ForEach(progress.lastSevenDays()) { day in
          PumpkinBadge(stage: day.practiced ? .lantern : .seed, size: 26)
        }
        Spacer()
        Text("This week").font(.caption).foregroundStyle(.secondary)
      }
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(
        "Practiced on \(progress.lastSevenDays().count(where: \.practiced)) of the last 7 days")
      HStack(spacing: 10) {
        NavigationLink(value: ExtraScreen.dailyDrill) {
          Label("Start", systemImage: "play.fill")
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(.orange, in: .capsule)
            .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("drill.start")
        Button(action: listen) {
          Label("Listen", systemImage: "headphones")
            .font(.headline)
            .padding(.vertical, 12)
            .padding(.horizontal, 18)
            .background(.orange.opacity(0.15), in: .capsule)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("listen.drill")
      }
    }
    .padding()
    .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 20))
  }
}

// MARK: - Path pieces

/// What each pumpkin means, once, above the path.
private struct PatchLegend: View {
  private let stages: [(PumpkinStage, String)] = [
    (.seed, "New"), (.sprout, "Started"), (.ripe, "Halfway"), (.carving, "Almost"),
    (.lantern, "Mastered"),
  ]

  var body: some View {
    VStack(spacing: 6) {
      HStack(spacing: 10) {
        ForEach(stages, id: \.1) { stage, label in
          VStack(spacing: 2) {
            PumpkinBadge(stage: stage, size: 28)
            Text(label).font(.caption2).foregroundStyle(.secondary)
          }
          .frame(maxWidth: .infinity)
        }
      }
      Label(
        "Grows as you nail its cards. A green check means you marked it done.",
        systemImage: "info.circle"
      )
      .font(.caption2)
      .foregroundStyle(.secondary)
    }
    .accessibilityElement(children: .combine)
    .accessibilityLabel(
      "Legend: pumpkins grow from new to mastered as you nail cards. A green check means done.")
  }
}

private struct SectionBanner: View {
  let title: String

  var body: some View {
    Text(title)
      .font(.headline)
      .foregroundStyle(.white)
      .padding(.horizontal, 16)
      .padding(.vertical, 8)
      .background(.orange.gradient, in: .capsule)
      .padding(.bottom, 16)
      .accessibilityAddTraits(.isHeader)
  }
}

private struct PatchNode: View {
  let pattern: PatternID
  let stage: PumpkinStage
  let nailed: Int
  let isComplete: Bool

  /// Winding horizontal offset, so the path snakes down the patch.
  static func offset(_ index: Int) -> Double { sin(Double(index) * 1.1) * 80 }

  var body: some View {
    VStack(spacing: 6) {
      PumpkinBadge(stage: stage, size: 64)
        .padding(10)
        .background(Color(.secondarySystemGroupedBackground), in: .circle)
        .overlay {
          Circle().stroke(
            isComplete ? .green : .orange.opacity(stage == .lantern ? 0.9 : 0.3), lineWidth: 3)
        }
        .overlay(alignment: .topTrailing) {
          if isComplete {
            Image(systemName: "checkmark.circle.fill")
              .font(.title2)
              .foregroundStyle(.white, .green)
              .transition(.scale.combined(with: .opacity))
          }
        }
      Text(pattern.info.title)
        .font(.subheadline.bold())
        .multilineTextAlignment(.center)
        .frame(width: 140)
      Text("\(nailed)/\(pattern.deck.count) nailed")
        .font(.caption2.monospacedDigit())
        .foregroundStyle(.secondary)
    }
    .contentShape(.rect)
    .accessibilityElement(children: .combine)
    .accessibilityHint("\(isComplete ? "Completed. " : "")\(stage.label). Opens the lesson.")
  }
}

/// Dotted trail between two nodes.
private struct PathConnector: View {
  let from: Double
  let to: Double

  var body: some View {
    Canvas { context, size in
      var path = Path()
      path.move(to: CGPoint(x: size.width / 2 + from, y: 0))
      path.addLine(to: CGPoint(x: size.width / 2 + to, y: size.height))
      context.stroke(
        path, with: .color(.orange.opacity(0.35)),
        style: StrokeStyle(lineWidth: 4, lineCap: .round, dash: [2, 9]))
    }
    .frame(height: 34)
    .accessibilityHidden(true)
  }
}

private struct ShortcutCard: View {
  let symbol: String
  let title: String
  let subtitle: String

  var body: some View {
    HStack(spacing: 14) {
      Image(systemName: symbol)
        .font(.title2)
        .foregroundStyle(.orange)
        .frame(width: 36)
      VStack(alignment: .leading, spacing: 2) {
        Text(title).font(.headline)
        Text(subtitle).font(.caption).foregroundStyle(.secondary)
      }
      Spacer()
      Image(systemName: "chevron.forward").foregroundStyle(.tertiary)
    }
    .padding()
    .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 16))
    .contentShape(.rect)
  }
}

// MARK: - Daily drill

/// Five cards, rated as you go. Ends by showing the pumpkins you just carved.
struct DailyDrillScreen: View {
  @Environment(AppContainer.self) private var container
  @Environment(\.dismiss) private var dismiss
  @State private var items: [DeckItem] = []
  @State private var isFinished = false

  var body: some View {
    Group {
      if isFinished {
        DrillFinishedView(patterns: uniquePatterns, onDone: { dismiss() })
      } else if items.isEmpty {
        ProgressView()
      } else {
        InterviewDeck(items: items, onFinished: { withAnimation(.snappy) { isFinished = true } })
          .padding()
      }
    }
    .navigationTitle("Today's pumpkins")
    .navigationBarTitleDisplayMode(.inline)
    .task { if items.isEmpty { items = container.progress.dailyDrill() } }
  }

  private var uniquePatterns: [PatternID] {
    var seen = Set<PatternID>()
    return items.map(\.pattern).filter { seen.insert($0).inserted }
  }
}

private struct DrillFinishedView: View {
  let patterns: [PatternID]
  let onDone: () -> Void

  @Environment(AppContainer.self) private var container
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var shown = 0

  var body: some View {
    VStack(spacing: 24) {
      Spacer()
      Text("Done for today").font(.largeTitle.bold())
      HStack(spacing: 14) {
        ForEach(Array(patterns.enumerated()), id: \.element) { index, pattern in
          VStack(spacing: 6) {
            PumpkinBadge(stage: container.progress.stage(for: pattern), size: 56)
            Text(pattern.info.title).font(.caption2).lineLimit(1)
          }
          .scaleEffect(index < shown || reduceMotion ? 1 : 0.4)
          .opacity(index < shown || reduceMotion ? 1 : 0)
        }
      }
      .padding(.horizontal)
      Text("Your shaky cards come back first next time.")
        .font(.callout)
        .foregroundStyle(.secondary)
      Spacer()
      Button("Back to the patch", action: onDone)
        .buttonStyle(.borderedProminent)
        .tint(.orange)
        .controlSize(.large)
        .accessibilityIdentifier("drill.done")
    }
    .padding()
    .sensoryFeedback(.success, trigger: shown) { _, new in new == patterns.count }
    .task {
      // Pumpkins pop in one by one: the progress you just made, made visible.
      for index in patterns.indices {
        try? await Task.sleep(for: .milliseconds(reduceMotion ? 0 : 220))
        withAnimation(.bouncy) { shown = index + 1 }
      }
    }
  }
}
