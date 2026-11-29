import SwiftUI

/// The written lesson for a pattern, rendered as numbered sections on the Learn tab.
struct PatternLesson {
  struct Comparison {
    struct Column {
      let name: String
      let flow: [String]
      let note: String
    }

    struct Row {
      let label: String
      let values: [String]
    }

    let title: String
    let columns: [Column]
    let rows: [Row]
  }

  /// Annotated Swift showing each component's job.
  struct CodeExample {
    struct Part {
      let heading: String
      let note: String
      let code: String
    }

    let title: String
    let intro: String
    let parts: [Part]
    let footnote: String
  }

  /// A step-by-step trace of one user action through the components.
  struct ExecutionFlow {
    let title: String
    let steps: [(component: String, action: String)]
  }

  let definition: String
  let scaleTitle: String
  let scaleBody: [String]
  let comparison: Comparison?
  let whenTitle: String
  let whenBullets: [(situation: String, choice: String)]
  let closing: [String]
  var example: CodeExample? = nil
  var executionFlows: [ExecutionFlow] = []
  var moreComparisons: [Comparison] = []
}

extension PatternLesson.Comparison {
  /// Architecture follows the team: a starting default per situation, and its price.
  static let byTeamShape = PatternLesson.Comparison(
    title: "Team size: one input, not the answer",
    columns: [
      .init(name: "Sensible default", flow: [], note: ""),
      .init(name: "What you pay", flow: [], note: ""),
    ],
    rows: [
      .init(
        label: "Solo or pair, a handful of screens",
        values: [
          "SwiftUI views with @Observable models, few layers",
          "Logic creeps into views as screens multiply",
        ]),
      .init(
        label: "One team, dozens of screens",
        values: [
          "MVVM with injected dependencies; a router owns navigation",
          "Ceremony on simple screens",
        ]),
      .init(
        label: "Several teams in one app",
        values: [
          "Feature packages behind interface modules, wired at one composition root",
          "Build setup, API discipline, slower clean builds",
        ]),
      .init(
        label: "Heavily shared state, test-first team",
        values: [
          "Unidirectional flow (reducer and effects), such as TCA",
          "Ramp-up time, a third-party dependency, more code per feature",
        ]),
    ])

  /// Five questions, in order, that settle MVC versus MVVM.
  static let mvcVsMvvmQuestions = PatternLesson.Comparison(
    title: "How to decide: MVC vs MVVM",
    columns: [.init(name: "What settles it", flow: [], note: "")],
    rows: [
      .init(
        label: "1. How complex are the screens' state transitions?",
        values: ["Several async events and interdependent state on one screen favor MVVM."]),
      .init(
        label: "2. What must be unit-tested without UIKit?",
        values: ["If real coverage means instantiating view controllers, favor MVVM."]),
      .init(
        label: "3. What's on the roadmap?",
        values: ["If presentation complexity is coming, adopt MVVM before it accumulates."]),
      .init(
        label: "4. Who maintains it over its lifetime?",
        values: [
          "If ownership moves across teams or vendors, favor explicit, enforced separation; MVVM helps establish it."
        ]),
      .init(
        label: "5. What does adoption cost?",
        values: [
          "A healthy MVC codebase with marginal gains stays MVC. For a new app, this objection weighs far less."
        ]),
      .init(
        label: "Default",
        values: [
          "MVVM for a long-lived, feature-rich app, even with a small team. A ViewModel is cheap when dependencies are injected and business logic already lives in services."
        ]),
    ])

  /// What actually drives architecture. Team size is only one row.
  static let drivers = PatternLesson.Comparison(
    title: "What should drive the architecture",
    columns: [
      .init(name: "Ask", flow: [], note: ""),
      .init(name: "It pushes you toward", flow: [], note: ""),
    ],
    rows: [
      .init(
        label: "Domain complexity",
        values: [
          "CRUD screens, or chat, payments, sync?",
          "Domain boundaries, state machines, isolated rules",
        ]),
      .init(
        label: "Runtime scale",
        values: [
          "Huge histories, big groups, heavy media?",
          "Pagination, caching, storage design, concurrency",
        ]),
      .init(
        label: "Correctness",
        values: [
          "Offline sends, ordering, retries?", "Durable queues, idempotency, sync protocols",
        ]),
      .init(
        label: "Team stability",
        values: [
          "Stable team, or rotating contractors?",
          "Explicit contracts, narrow APIs, enforced boundaries",
        ]),
      .init(
        label: "Evolution",
        values: ["Many features coming?", "Feature modules, extension points"]),
      .init(
        label: "Dependency volatility",
        values: [
          "Could storage, networking or a vendor change?", "Protocols and adapters at those seams",
        ]),
      .init(
        label: "Longevity",
        values: [
          "Six-month MVP or ten-year product?", "How much to invest in migration-friendly seams",
        ]),
    ])

  /// Which architectural problem each technique addresses.
  static let progression = PatternLesson.Comparison(
    title: "What each technique addresses",
    columns: [.init(name: "Architectural problem it addresses", flow: [], note: "")],
    rows: [
      .init(label: "MVC", values: ["Coupling between data and UI"]),
      .init(label: "MVVM", values: ["Massive ViewControllers"]),
      .init(label: "MVVM + Router", values: ["Coupling between feature logic and navigation"]),
      .init(label: "VIPER", values: ["Massive ViewModels and mixed presentation/business logic"]),
      .init(
        label: "Protocol-oriented programming", values: ["Coupling to concrete implementations"]),
      .init(label: "Dependency injection", values: ["Coupling to dependency construction"]),
      .init(label: "Feature modularization", values: ["Coupling across feature boundaries"]),
      .init(label: "Facades", values: ["Leakage of subsystem complexity"]),
    ])

  /// MVC vs MVVM vs VIPER, shown as its own row under UI patterns.
  static let uiPatterns = PatternLesson.Comparison(
    title: "MVC vs MVVM vs VIPER",
    columns: [
      .init(
        name: "MVC", flow: ["View", "Controller", "Model"],
        note: "Controller coordinates UI and domain logic."),
      .init(
        name: "MVVM", flow: ["View", "ViewModel", "Model"],
        note: "ViewModel exposes presentation-ready state and actions."),
      .init(
        name: "VIPER", flow: ["View", "Presenter", "Interactor", "Entity"],
        note:
          "Router separately handles navigation. Presentation, business logic and navigation are separated."
      ),
    ],
    rows: [
      .init(label: "Boilerplate", values: ["Low", "Moderate", "High"]),
      .init(label: "Separation of concerns", values: ["Moderate", "High", "Very high"]),
      .init(label: "Presentation testability", values: ["Moderate", "High", "High"]),
      .init(label: "Navigation ownership", values: ["Controller", "Flexible", "Router"]),
      .init(label: "UI coupling", values: ["Higher", "Lower", "Lower"]),
      .init(
        label: "Best suited for",
        values: ["Simple features", "State-driven features", "Complex modular features"]),
    ])
}

// MARK: - Views

struct ScaleSectionView: View {
  let lesson: PatternLesson

  var body: some View {
    BulletList(lesson.scaleBody)
  }
}

struct ComparisonView: View {
  let comparison: PatternLesson.Comparison

  /// Four or more columns don't fit a phone grid without hyphenating, so stack them.
  private var stacks: Bool { comparison.columns.count >= 4 }

  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      ForEach(comparison.columns.filter { !$0.flow.isEmpty }, id: \.name) { column in
        VStack(alignment: .leading, spacing: 6) {
          Text(column.name).font(.headline)
          FlowStrip(steps: column.flow)
          Text(column.note).font(.caption).foregroundStyle(.secondary)
        }
      }
      if stacks {
        ForEach(comparison.rows, id: \.label) { row in
          VStack(alignment: .leading, spacing: 4) {
            Text(row.label).font(.subheadline.bold())
            ForEach(comparison.columns.indices, id: \.self) { index in
              HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(comparison.columns[index].name)
                  .font(.caption.bold())
                  .foregroundStyle(.orange)
                  .frame(width: 92, alignment: .leading)
                Text(row.values[index]).font(.callout)
              }
            }
          }
        }
      } else {
        Grid(alignment: .leading, horizontalSpacing: 10, verticalSpacing: 8) {
          GridRow {
            Text("")
            ForEach(comparison.columns, id: \.name) { Text($0.name).font(.caption.bold()) }
          }
          Divider()
          ForEach(comparison.rows, id: \.label) { row in
            GridRow(alignment: .top) {
              Text(row.label).font(.caption.bold()).foregroundStyle(.secondary)
              ForEach(row.values.indices, id: \.self) { index in
                Text(row.values[index]).font(.caption)
              }
            }
          }
        }
      }
      // Notes for columns without a flow strip, as a compact legend.
      let legend = comparison.columns.filter { $0.flow.isEmpty && !$0.note.isEmpty }
      if !legend.isEmpty {
        VStack(alignment: .leading, spacing: 2) {
          ForEach(legend, id: \.name) { column in
            Text("**\(column.name):** \(column.note)").font(.caption).foregroundStyle(.secondary)
          }
        }
      }
    }
    .accessibilityIdentifier("pattern.comparison")
  }
}

/// `View → Controller → Model` as small boxes, wrapping onto a second line if needed.
private struct FlowStrip: View {
  let steps: [String]

  var body: some View {
    HStack(spacing: 4) {
      ForEach(steps.indices, id: \.self) { index in
        if index > 0 {
          Image(systemName: "arrow.left.arrow.right")
            .font(.caption2)
            .foregroundStyle(.secondary)
            .accessibilityHidden(true)
        }
        Text(steps[index])
          .font(.caption.weight(.semibold))
          .lineLimit(1)
          .minimumScaleFactor(0.7)
          .padding(.horizontal, 8)
          .padding(.vertical, 4)
          .background(.orange.opacity(0.12), in: .rect(cornerRadius: 6))
      }
    }
    .accessibilityElement(children: .combine)
  }
}

struct WhenToUseView: View {
  let lesson: PatternLesson

  var body: some View {
    BulletList(
      lesson.whenBullets.map { "**\($0.situation):** \($0.choice)" } + lesson.closing)
  }
}

struct CodeExampleView: View {
  let example: PatternLesson.CodeExample

  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      Text(example.intro).font(.callout)
      ForEach(example.parts, id: \.heading) { part in
        VStack(alignment: .leading, spacing: 6) {
          Text(part.heading).font(.headline)
          Text(part.note).font(.callout).foregroundStyle(.secondary)
          CodeBlock(code: part.code)
        }
      }
      Text(example.footnote).font(.caption).foregroundStyle(.secondary)
    }
  }
}

struct ExecutionFlowView: View {
  let flows: [PatternLesson.ExecutionFlow]

  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      ForEach(flows, id: \.title) { flow in
        VStack(alignment: .leading, spacing: 6) {
          Text(flow.title).font(.headline)
          ForEach(flow.steps.indices, id: \.self) { index in
            HStack(alignment: .firstTextBaseline, spacing: 8) {
              Text("\(index + 1)")
                .font(.caption.bold())
                .frame(width: 20, height: 20)
                .background(.orange.opacity(0.15), in: .circle)
              Text("**\(flow.steps[index].component)** · \(flow.steps[index].action)")
                .font(.callout)
            }
          }
        }
      }
    }
  }
}
