import SwiftUI

/// A pattern's textbook architecture: boxes for roles, arrows for how they talk.
/// Positions are fractions of the canvas, so the same spec fits any width.
struct ConceptDiagram {
  struct Node {
    let id: String
    let title: String
    let subtitle: String
    let x: Double
    let y: Double
    let tint: Color
  }

  struct Edge {
    enum Style { case command, response }  // solid: tells/calls · dashed: reports back
    let from: String
    let to: String
    let label: String
    let style: Style
    /// Perpendicular shift in points, so two arrows between the same pair don't overlap.
    var offset: Double = 0
    /// Where the label sits, as fractions of the canvas. Nil places it beside the arrow.
    var labelAt: (x: Double, y: Double)? = nil
  }

  /// One row of the "who does what" table under the diagram.
  struct Role {
    let component: String
    let responsibility: String
    let examples: String
  }

  let nodes: [Node]
  let edges: [Edge]
  /// Pairs that must never talk directly, drawn as a dashed line with a red ✕.
  var forbidden: [(String, String)] = []
  let caption: String
  let roles: [Role]
}

struct ConceptDiagramView: View {
  let diagram: ConceptDiagram

  var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      Canvas { context, size in
        draw(in: &context, size: size)
      }
      .aspectRatio(1.2, contentMode: .fit)
      .accessibilityElement()
      .accessibilityLabel(accessibilityDescription)
      .accessibilityIdentifier("pattern.concept")

      Text(diagram.caption)
        .font(.caption)
        .foregroundStyle(.secondary)
    }
  }

  // MARK: Drawing

  private func boxSize(_ size: CGSize) -> CGSize {
    CGSize(width: size.width * 0.4, height: size.height * 0.24)
  }

  private func rect(for node: ConceptDiagram.Node, in size: CGSize) -> CGRect {
    let box = boxSize(size)
    return CGRect(
      x: node.x * size.width - box.width / 2, y: node.y * size.height - box.height / 2,
      width: box.width, height: box.height)
  }

  private func draw(in context: inout GraphicsContext, size: CGSize) {
    let byID = Dictionary(uniqueKeysWithValues: diagram.nodes.map { ($0.id, $0) })

    for (a, b) in diagram.forbidden {
      guard let na = byID[a], let nb = byID[b] else { continue }
      let ra = rect(for: na, in: size)
      let rb = rect(for: nb, in: size)
      let start = CGPoint(x: ra.maxX + 6, y: ra.midY)
      let end = CGPoint(x: rb.minX - 6, y: rb.midY)
      var line = Path()
      line.move(to: start)
      line.addLine(to: end)
      context.stroke(
        line, with: .color(.secondary.opacity(0.6)), style: .init(lineWidth: 1.5, dash: [5, 4]))
      let mid = CGPoint(x: (start.x + end.x) / 2, y: start.y)
      var cross = Path()
      cross.move(to: CGPoint(x: mid.x - 7, y: mid.y - 7))
      cross.addLine(to: CGPoint(x: mid.x + 7, y: mid.y + 7))
      cross.move(to: CGPoint(x: mid.x + 7, y: mid.y - 7))
      cross.addLine(to: CGPoint(x: mid.x - 7, y: mid.y + 7))
      context.stroke(cross, with: .color(.red), lineWidth: 2.5)
    }

    for edge in diagram.edges {
      guard let from = byID[edge.from], let to = byID[edge.to] else { continue }
      drawArrow(
        edge, from: rect(for: from, in: size), to: rect(for: to, in: size), canvas: size,
        in: &context)
    }

    for node in diagram.nodes {
      let r = rect(for: node, in: size)
      let shape = RoundedRectangle(cornerRadius: 12).path(in: r)
      context.fill(shape, with: .color(node.tint.opacity(0.14)))
      context.stroke(shape, with: .color(node.tint), lineWidth: 1.5)
      context.draw(
        Text(node.title).font(.headline.bold()),
        at: CGPoint(x: r.midX, y: r.midY - r.height * 0.16))
      // Step the subtitle down a size if it would touch the box border.
      var subtitle = context.resolve(Text(node.subtitle).font(.caption).foregroundStyle(.secondary))
      if subtitle.measure(in: size).width > r.width - 14 {
        subtitle = context.resolve(
          Text(node.subtitle).font(.caption2).foregroundStyle(.secondary))
      }
      context.draw(subtitle, at: CGPoint(x: r.midX, y: r.midY + r.height * 0.2))
    }
  }

  private func drawArrow(
    _ edge: ConceptDiagram.Edge, from: CGRect, to: CGRect, canvas: CGSize,
    in context: inout GraphicsContext
  ) {
    let c1 = CGPoint(x: from.midX, y: from.midY)
    let c2 = CGPoint(x: to.midX, y: to.midY)
    let dx = c2.x - c1.x
    let dy = c2.y - c1.y
    let length = max(1, (dx * dx + dy * dy).squareRoot())
    // Unit normal, used to offset parallel arrows and to place labels.
    let nx = -dy / length
    let ny = dx / length
    let shift = CGPoint(x: nx * edge.offset, y: ny * edge.offset)
    let a = CGPoint(x: c1.x + shift.x, y: c1.y + shift.y)
    let b = CGPoint(x: c2.x + shift.x, y: c2.y + shift.y)
    let start = Self.exit(from: a, toward: b, leaving: from.insetBy(dx: -4, dy: -4))
    let end = Self.exit(from: b, toward: a, leaving: to.insetBy(dx: -4, dy: -4))

    var line = Path()
    line.move(to: start)
    line.addLine(to: end)
    let color = Color.secondary
    let style =
      edge.style == .command
      ? StrokeStyle(lineWidth: 2) : StrokeStyle(lineWidth: 2, dash: [6, 5])
    context.stroke(line, with: .color(color), style: style)

    // Arrowhead
    let ux = (end.x - start.x) / max(1, hypot(end.x - start.x, end.y - start.y))
    let uy = (end.y - start.y) / max(1, hypot(end.x - start.x, end.y - start.y))
    var head = Path()
    head.move(to: end)
    head.addLine(to: CGPoint(x: end.x - ux * 11 - uy * 6, y: end.y - uy * 11 + ux * 6))
    head.addLine(to: CGPoint(x: end.x - ux * 11 + uy * 6, y: end.y - uy * 11 - ux * 6))
    head.closeSubpath()
    context.fill(head, with: .color(color))

    // Label: an explicit spot if the spec gives one, else beside the arrow's midpoint.
    let labelPoint: CGPoint
    if let at = edge.labelAt {
      labelPoint = CGPoint(x: at.x * canvas.width, y: at.y * canvas.height)
    } else {
      let side: Double = edge.offset <= 0 ? -1 : 1
      let mid = CGPoint(x: (start.x + end.x) / 2, y: (start.y + end.y) / 2)
      labelPoint = CGPoint(x: mid.x + nx * 22 * side, y: mid.y + ny * 22 * side)
    }
    // Measure the label and keep it fully inside the canvas.
    let label = context.resolve(Text(edge.label).font(.caption.weight(.medium)))
    let labelSize = label.measure(in: canvas)
    let clamped = CGPoint(
      x: min(max(labelPoint.x, labelSize.width / 2 + 2), canvas.width - labelSize.width / 2 - 2),
      y: min(max(labelPoint.y, labelSize.height / 2), canvas.height - labelSize.height / 2))
    context.draw(label, at: clamped)
  }

  /// Where the segment from `inside` toward `target` crosses the edge of `rect`.
  private static func exit(from inside: CGPoint, toward target: CGPoint, leaving rect: CGRect)
    -> CGPoint
  {
    let dx = target.x - inside.x
    let dy = target.y - inside.y
    var t = 1.0
    if dx != 0 { t = min(t, max((rect.maxX - inside.x) / dx, (rect.minX - inside.x) / dx)) }
    if dy != 0 { t = min(t, max((rect.maxY - inside.y) / dy, (rect.minY - inside.y) / dy)) }
    return CGPoint(x: inside.x + dx * t, y: inside.y + dy * t)
  }

  private var accessibilityDescription: String {
    let names = Dictionary(uniqueKeysWithValues: diagram.nodes.map { ($0.id, $0.title) })
    let flows = diagram.edges.map {
      "\(names[$0.from] ?? "") to \(names[$0.to] ?? ""): \($0.label)"
    }
    return "Architecture diagram. " + flows.joined(separator: ". ") + ". " + diagram.caption
  }
}

/// The "who does what" table that sits under a concept diagram.
struct RolesTable: View {
  let roles: [ConceptDiagram.Role]

  var body: some View {
    Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 8) {
      GridRow {
        Text("Component")
        Text("Responsibility")
        Text("Swift / UIKit examples")
      }
      .font(.caption.bold())
      .foregroundStyle(.secondary)
      Divider()
      ForEach(roles, id: \.component) { role in
        GridRow(alignment: .top) {
          Text(role.component).font(.subheadline.bold())
          Text(role.responsibility).font(.subheadline)
          Text(role.examples).font(.subheadline.monospaced()).foregroundStyle(.secondary)
        }
      }
    }
    .accessibilityIdentifier("pattern.roles")
  }
}
