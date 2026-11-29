import SwiftUI

/// One flashcard. Practitioner-sourced: every answer credits who it comes from.
struct InterviewCard: Decodable, Hashable {
  enum Kind: String, Decodable { case direct, indirect, answer, deeper }
  enum Round: String, Decodable {
    case swift, coding, systemDesign
    var label: String {
      switch self {
      case .swift: "Swift / iOS knowledge"
      case .coding: "iOS coding round"
      case .systemDesign: "Mobile system design"
      }
    }
  }

  let kind: Kind
  let round: Round?
  let question: String
  let answer: String
  let source: String?
  let url: String?

  var kindLabel: String {
    switch kind {
    case .direct: "Asked directly"
    case .indirect: "Asked indirectly"
    case .answer: "Your 30-second answer"
    case .deeper: "The follow-up"
    }
  }
}

enum InterviewCardLibrary {
  /// Loaded once from InterviewCards.json (sources listed per card).
  static let byPattern: [String: [InterviewCard]] = {
    guard let url = Bundle.main.url(forResource: "InterviewCards", withExtension: "json"),
      let data = try? Data(contentsOf: url),
      let decoded = try? JSONDecoder().decode([String: [InterviewCard]].self, from: data)
    else { return [:] }
    return decoded
  }()
}

extension PatternID {
  /// 30-second answer first, then sourced interview questions, then the follow-up.
  var deck: [InterviewCard] {
    let summary = InterviewCard(
      kind: .answer, round: nil,
      question: "Explain \(info.title) in 30 seconds.",
      answer:
        "\(info.interviewLine)\n\nWhat: \(info.whatItIs)\nWhen: \(info.whenToUse)\nTrade-off: \(info.tradeoff)",
      source: nil, url: nil)
    let deeper = InterviewCard(
      kind: .deeper, round: nil,
      question: "\"Okay, and what bites you in practice?\"",
      answer: goDeeper.point, source: goDeeper.source, url: nil)
    return [summary] + (InterviewCardLibrary.byPattern[rawValue] ?? []) + [deeper]
  }
}

struct InterviewDeck: View {
  let cards: [InterviewCard]

  var body: some View {
    TabView {
      // `cards` is immutable for the life of the deck, so its indices are stable identity.
      ForEach(cards.indices, id: \.self) { index in
        FlashCard(card: cards[index], position: "\(index + 1)/\(cards.count)")
          .padding(.bottom, 28)  // room for the page dots
      }
    }
    .tabViewStyle(.page(indexDisplayMode: .always))
    .indexViewStyle(.page(backgroundDisplayMode: .always))
    .accessibilityIdentifier("interviewDeck")
  }
}

private struct FlashCard: View {
  let card: InterviewCard
  let position: String
  @State private var revealed = false

  var body: some View {
    // Scrolls so a long answer never clips at large Dynamic Type sizes.
    ScrollView {
      VStack(alignment: .leading, spacing: 10) {
        HStack(spacing: 6) {
          Chip(card.kindLabel, tint: card.kind == .indirect ? .purple : .orange)
            .accessibilityIdentifier("cardKind")
          if let round = card.round { Chip(round.label, tint: .blue) }
          Spacer()
          Text(position).font(.caption2).foregroundStyle(.secondary)
        }
        Button(action: toggle) {
          VStack(alignment: .leading, spacing: 8) {
            Text(card.question)
              .font(.headline)
              .fixedSize(horizontal: false, vertical: true)
            if revealed {
              Text(card.answer).font(.callout)
            } else {
              Text("Say your answer out loud, then tap to check.")
                .font(.caption).foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, minHeight: 120)
            }
          }
          .frame(maxWidth: .infinity, alignment: .leading)
          .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("cardToggle")
        .accessibilityHint(revealed ? "Hides the answer" : "Reveals the answer")
        if revealed, let source = card.source {
          // Outside the Button: a Link nested in a Button can't be activated on its own.
          if let url = card.url.flatMap(URL.init(string:)) {
            Link("— \(source)", destination: url).font(.caption)
              .accessibilityIdentifier("cardSource")
          } else {
            Text("— \(source)").font(.caption).foregroundStyle(.secondary)
              .accessibilityIdentifier("cardSource")
          }
        }
      }
      .padding(14)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    .background(.background, in: .rect(cornerRadius: 12))
    .overlay { RoundedRectangle(cornerRadius: 12).stroke(.orange.opacity(0.4)) }
  }

  private func toggle() {
    withAnimation(.snappy) { revealed.toggle() }
  }
}

private struct Chip: View {
  let text: String
  let tint: Color
  init(_ text: String, tint: Color) {
    self.text = text
    self.tint = tint
  }

  var body: some View {
    Text(text)
      .font(.caption2.bold())
      .padding(.horizontal, 6).padding(.vertical, 2)
      .background(tint.opacity(0.15), in: Capsule())
      .foregroundStyle(tint)
  }
}
