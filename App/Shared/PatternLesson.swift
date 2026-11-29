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

  let definition: String
  let scaleTitle: String
  let scaleBody: [String]
  let comparison: Comparison?
  let whenTitle: String
  let whenBullets: [(situation: String, choice: String)]
  let closing: [String]
}

extension PatternLesson.Comparison {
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
    VStack(alignment: .leading, spacing: 8) {
      ForEach(lesson.scaleBody, id: \.self) { paragraph in
        Text(paragraph).font(.callout)
      }
    }
  }
}

struct ComparisonView: View {
  let comparison: PatternLesson.Comparison

  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      ForEach(comparison.columns, id: \.name) { column in
        VStack(alignment: .leading, spacing: 6) {
          Text(column.name).font(.headline)
          if !column.flow.isEmpty { FlowStrip(steps: column.flow) }
          Text(column.note).font(.caption).foregroundStyle(.secondary)
        }
      }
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
      .accessibilityIdentifier("pattern.comparison")
    }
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
    VStack(alignment: .leading, spacing: 10) {
      ForEach(lesson.whenBullets, id: \.situation) { bullet in
        HStack(alignment: .firstTextBaseline, spacing: 8) {
          Text("•")
          Text("**\(bullet.situation):** \(bullet.choice)").font(.callout)
        }
      }
      ForEach(lesson.closing, id: \.self) { paragraph in
        Text(paragraph).font(.callout)
      }
    }
  }
}
