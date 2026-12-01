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
        label: "Solo or pair, a short-lived app",
        values: [
          "SwiftUI views with @Observable models, few layers",
          "Fine until it has to live and change; then move to MVVM",
        ]),
      .init(
        label: "One team, a long-lived app",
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

  /// The questions that settle MVC versus MVVM. MVVM is the default; MVC is the exception.
  static let mvcVsMvvmQuestions = PatternLesson.Comparison(
    title: "Questions that settle MVC vs MVVM",
    columns: [.init(name: "Architectural implication", flow: [], note: "")],
    rows: [
      .init(
        label: "Long-lived production app, or a throwaway prototype?", values: ["Long-lived → MVVM"]
      ),
      .init(
        label: "Will the UI respond to async updates from multiple sources?",
        values: ["MVVM, for predictable state management"]),
      .init(
        label: "Is there nontrivial derived presentation state?",
        values: ["MVVM, for independent correctness and testability"]),
      .init(
        label: "Will requirements evolve through experiments, integrations or new features?",
        values: ["MVVM, for extensibility"]),
      .init(
        label: "Will different teams or vendors maintain it over time?",
        values: ["MVVM, for predictable responsibility boundaries"]),
      .init(
        label: "Does it show collections or complex, stateful elements?",
        values: ["MVVM: diffing, loading and empty states belong in a testable model"]),
      .init(
        label:
          "Can an engineer or AI agent change one responsibility without understanding unrelated ones?",
        values: ["MVVM, for localized changes"]),
      .init(
        label: "Can we verify that change automatically, without running the whole app?",
        values: ["MVVM, for presentation logic testable without UIKit"]),
      .init(
        label: "Is it a simple static screen, like Settings, unlikely to evolve?",
        values: ["MVC is fine"]),
    ])

  /// An opinionated default per pattern, and how much justification each needs.
  static let positions = PatternLesson.Comparison(
    title: "My position",
    columns: [.init(name: "When", flow: [], note: "")],
    rows: [
      .init(label: "MVC", values: ["Allowed locally, for thin controllers; never the default"]),
      .init(
        label: "MVVM + Router",
        values: [
          "Production default: isolates presentation logic (testable without UIKit) and navigation (reusable screens) from view lifecycle without VIPER's ceremony, and @Observable avoids RxSwift/Combine binding overhead"
        ]),
      .init(
        label: "VIPER",
        values: [
          "Adopt selectively when business rules and UI evolve on independent axes (pricing, eligibility, multi-source flows); skip on CRUD screens"
        ]),
      .init(
        label: "RIBs",
        values: [
          "Only when deeply hierarchical business subtrees share one canvas and the team has an in-depth expert; otherwise session coordinators and feature modules are lighter"
        ]),
    ])

  /// Screens where a thin controller is enough and a ViewModel would be indirection.
  static let mvcIsEnough = PatternLesson.Comparison(
    title: "Where MVC is enough",
    columns: [.init(name: "Why", flow: [], note: "")],
    rows: [
      .init(label: "Static About or legal screen", values: ["No meaningful presentation state"]),
      .init(label: "Simple image preview", values: ["Mostly rendering and gestures"]),
      .init(
        label: "Debug or internal tool", values: ["Low complexity and maintenance expectations"]),
      .init(
        label: "Throwaway proof of concept", values: ["Optimizing for learning, not longevity"]),
      .init(
        label: "Wrapper around a system component", values: ["UIKit already does most of the work"]),
      .init(
        label: "Static informational sheet", values: ["Data is passed in and rendered directly"]),
    ])

  /// When a team should move off plain MVC: signals and the structural response to each.
  static let moveOffMVC = PatternLesson.Comparison(
    title: "When to move a team off plain MVC",
    columns: [.init(name: "Architectural response", flow: [], note: "")],
    rows: [
      .init(
        label: "Business logic depends on UIKit or the view lifecycle",
        values: ["Extract headless services and domain logic"]),
      .init(
        label: "Presentation logic has complex state transitions",
        values: ["Introduce MVVM or a dedicated state machine"]),
      .init(
        label: "Testing business behavior requires loading view controllers",
        values: ["Separate the logic and inject dependencies"]),
      .init(
        label: "Navigation is tightly coupled across screens",
        values: ["Introduce coordinators or routers"]),
      .init(
        label: "Several engineers or teams keep modifying the same components",
        values: ["Establish feature and module boundaries"]),
      .init(
        label: "Features have independent lifecycles or dependency scopes",
        values: ["Introduce feature-scoped architecture"]),
      .init(
        label: "Changes keep causing unintended regressions",
        values: ["Explicit state ownership, contracts and testable boundaries"]),
      .init(
        label: "The roadmap brings substantial complexity",
        values: ["Add the right boundaries before coupling accumulates"]),
    ])

  /// Refactoring a massive view controller: a default order by risk, not a rule.
  static let extractionOrder = PatternLesson.Comparison(
    title: "Untangling a massive view controller",
    columns: [.init(name: "Why this order", flow: [], note: "")],
    rows: [
      .init(
        label: "First: cover critical user journeys with tests",
        values: [
          "Map async work, lifecycle dependencies and shared mutable state before moving anything"
        ]),
      .init(
        label: "1. Pure computation, validation and transformation",
        values: ["Low risk. Easy to characterize and unit test without UIKit"]),
      .init(
        label: "2. Networking, persistence and other side effects",
        values: ["Establishes dependency boundaries and makes tests deterministic"]),
      .init(
        label: "3. Independent UI components",
        values: ["Cohesive views with clear inputs and callbacks; screen behavior stays the same"]),
      .init(
        label: "4. Presentation logic and state transitions",
        values: ["With dependencies isolated, a testable ViewModel or presenter where warranted"]),
      .init(
        label: "5. Navigation and feature orchestration",
        values: ["A coordinator, if navigation complexity or reuse justifies it"]),
      .init(
        label: "The order is a default",
        values: [
          "Main-thread stalls from the database: isolate persistence first. Five engineers in one file: split by feature first. Inconsistent UI from async callbacks: fix state ownership first. Stable, rarely touched: extract as features land"
        ]),
    ])

  /// Why AI-assisted development strengthens the case for structure and tests.
  static let aiReadyArchitecture = PatternLesson.Comparison(
    title: "Architecture when AI edits the code",
    columns: [.init(name: "What it gives an AI agent", flow: [], note: "")],
    rows: [
      .init(label: "Single responsibility", values: ["Small, well-defined change targets"]),
      .init(
        label: "Explicit module boundaries", values: ["Less risk of unintended cross-feature edits"]
      ),
      .init(
        label: "Protocol-based dependencies",
        values: ["Clear contracts without reading every implementation"]),
      .init(label: "Dependency injection", values: ["Easy mocks and test environments"]),
      .init(
        label: "Independent presentation logic",
        values: ["Verify behavior without launching the app"]),
      .init(
        label: "Explicit state ownership", values: ["No ambiguity about where mutations happen"]),
      .init(
        label: "Consistent conventions", values: ["Predictable code generation across features"]),
      .init(
        label: "The limit",
        values: [
          "Extra pass-through layers fragment context and cause partial edits. Meaningful boundaries, not more classes"
        ]),
    ])

  /// Where one AI change ("change contact selection behavior") lands in each architecture.
  static let aiChangeLanding = PatternLesson.Comparison(
    title: "Where an AI change lands",
    columns: [.init(name: "What the agent must touch", flow: [], note: "")],
    rows: [
      .init(
        label: "Massive view controller",
        values: [
          "UIKit lifecycle, navigation, database callbacks, selection logic and rendering, all at once"
        ]),
      .init(
        label: "MVVM + Router",
        values: ["The ViewModel and its unit tests; navigation and rendering stay untouched"]),
      .init(
        label: "VIPER",
        values: ["For an eligibility rule, only the Interactor or a domain service"]),
      .init(
        label: "Takeaway",
        values: ["The more localized the change, the easier to review and verify"]),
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
      .init(
        label: "Team buy-in & expertise",
        values: [
          "Does at least one engineer know the framework deeply?",
          "Avoid third-party architecture frameworks (TCA, Needle, RIBs) without an in-depth owner",
        ]),
      .init(
        label: "Delivery & tech debt",
        values: [
          "Hard launch window?",
          "Take intentional, reversible shortcuts behind a clean seam rather than over-engineering upfront",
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
        values: [
          "Thin static screens (About, Settings)",
          "Interactive async screens (feeds, forms, search)",
          "Multi-source flows with independent business/UI churn",
        ]),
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
      if !example.footnote.isEmpty {
        Text(example.footnote).font(.caption).foregroundStyle(.secondary)
      }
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
