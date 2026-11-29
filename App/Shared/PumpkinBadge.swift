import SwiftUI

/// A pattern's pumpkin. It grows and gets carved as you nail its interview cards,
/// so progress is something you can see at a glance, not a percentage.
struct PumpkinBadge: View {
  let stage: PumpkinStage
  var size: Double = 56

  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    ZStack {
      if stage == .seed {
        Circle()
          .strokeBorder(.secondary.opacity(0.5), style: StrokeStyle(lineWidth: 2, dash: [4, 4]))
        Image(systemName: "leaf.fill")
          .resizable()
          .scaledToFit()
          .frame(width: size * 0.34)
          .foregroundStyle(.green.opacity(0.7))
      } else {
        PumpkinShape(stage: stage)
          .scaleEffect(stage == .sprout ? 0.72 : 1)
      }
    }
    .frame(width: size, height: size)
    .shadow(color: stage == .lantern ? .yellow.opacity(0.8) : .clear, radius: size * 0.18)
    .animation(reduceMotion ? .easeInOut : .bouncy(duration: 0.5), value: stage)
    .accessibilityElement()
    .accessibilityLabel("Pumpkin: \(stage.label)")
  }
}

private struct PumpkinShape: View {
  let stage: PumpkinStage

  var body: some View {
    Canvas { context, size in
      let w = size.width
      let h = size.height
      let body = stage == .sprout ? Color.green : Color.orange
      let shade =
        stage == .sprout ? Color.green.opacity(0.75) : Color(red: 0.86, green: 0.42, blue: 0.08)

      // Stem and leaf
      let stem = Path(
        roundedRect: CGRect(x: w * 0.46, y: h * 0.08, width: w * 0.1, height: h * 0.2),
        cornerRadius: 3)
      context.fill(stem, with: .color(Color(red: 0.36, green: 0.5, blue: 0.18)))
      var leaf = Path()
      leaf.move(to: CGPoint(x: w * 0.55, y: h * 0.16))
      leaf.addQuadCurve(
        to: CGPoint(x: w * 0.78, y: h * 0.1), control: CGPoint(x: w * 0.7, y: h * 0.24))
      leaf.addQuadCurve(
        to: CGPoint(x: w * 0.55, y: h * 0.16), control: CGPoint(x: w * 0.64, y: h * 0.02))
      context.fill(leaf, with: .color(.green))

      // Three lobes: sides first, then the front lobe on top.
      let lobes = [
        CGRect(x: w * 0.06, y: h * 0.24, width: w * 0.5, height: h * 0.68),
        CGRect(x: w * 0.44, y: h * 0.24, width: w * 0.5, height: h * 0.68),
      ]
      for lobe in lobes { context.fill(Path(ellipseIn: lobe), with: .color(shade)) }
      context.fill(
        Path(ellipseIn: CGRect(x: w * 0.24, y: h * 0.22, width: w * 0.52, height: h * 0.72)),
        with: .color(body))

      guard stage >= .carving else { return }
      // Face: two triangle eyes and a zigzag grin.
      var face = Path()
      face.move(to: CGPoint(x: w * 0.3, y: h * 0.5))
      face.addLine(to: CGPoint(x: w * 0.42, y: h * 0.5))
      face.addLine(to: CGPoint(x: w * 0.36, y: h * 0.38))
      face.closeSubpath()
      face.move(to: CGPoint(x: w * 0.58, y: h * 0.5))
      face.addLine(to: CGPoint(x: w * 0.7, y: h * 0.5))
      face.addLine(to: CGPoint(x: w * 0.64, y: h * 0.38))
      face.closeSubpath()
      face.move(to: CGPoint(x: w * 0.28, y: h * 0.62))
      for (i, x) in stride(from: 0.34, through: 0.72, by: 0.063).enumerated() {
        face.addLine(to: CGPoint(x: w * x, y: h * (i.isMultiple(of: 2) ? 0.74 : 0.66)))
      }
      face.addLine(to: CGPoint(x: w * 0.72, y: h * 0.62))
      face.addQuadCurve(
        to: CGPoint(x: w * 0.28, y: h * 0.62), control: CGPoint(x: w * 0.5, y: h * 0.84))

      if stage == .lantern {
        context.fill(face, with: .color(.yellow))
      } else {
        context.stroke(
          face, with: .color(Color(red: 0.35, green: 0.16, blue: 0.02)), lineWidth: 1.5)
      }
    }
  }
}
