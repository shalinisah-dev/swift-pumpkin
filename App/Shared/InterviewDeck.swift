import SwiftUI

/// One flashcard: a question and the answer you'd give.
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
  /// Loaded once from InterviewCards.json.
  static let byPattern: [String: [InterviewCard]] = {
    guard let url = Bundle.main.url(forResource: "InterviewCards", withExtension: "json"),
      let data = try? Data(contentsOf: url),
      let decoded = try? JSONDecoder().decode([String: [InterviewCard]].self, from: data)
    else { return [:] }
    return decoded
  }()
}

extension PatternID {
  /// 30-second answer first, then interview questions, then the follow-up.
  var deck: [InterviewCard] {
    let summary = InterviewCard(
      kind: .answer, round: nil,
      question: "Explain \(info.title) in 30 seconds.",
      answer: info.interviewLine)
    let deeper = InterviewCard(
      kind: .deeper, round: nil,
      question: "\"Okay, and what bites you in practice?\"",
      answer: goDeeper)
    return [summary] + (InterviewCardLibrary.byPattern[rawValue] ?? []) + [deeper]
  }
}

/// Swipeable deck that also plays itself: question, think time, flip to the
/// answer, reading time, next card. Tapping a card or Pause stops autoplay.
struct InterviewDeck: View {
  let cards: [InterviewCard]

  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
  @State private var current = 0
  @State private var revealed: Set<Int> = []
  @State private var isPlaying = true
  @State private var phaseProgress = 0.0
  /// Seconds a question shows before it flips. A per-viewer preference.
  @AppStorage("deckThinkTime") private var thinkTime = 30.0

  var body: some View {
    VStack(spacing: 8) {
      TabView(selection: $current) {
        // `cards` is immutable for the life of the deck, so its indices are stable identity.
        ForEach(cards.indices, id: \.self) { index in
          FlashCard(
            card: cards[index],
            position: "\(index + 1)/\(cards.count)",
            isRevealed: revealed.contains(index),
            reduceMotion: reduceMotion,
            onToggle: { toggleByUser(index) }
          )
          .scaleEffect(reduceMotion || index == current ? 1 : 0.9)
          .opacity(index == current ? 1 : 0.5)
          .animation(.snappy, value: current)
          .padding(.bottom, 28)  // room for the page dots
          .tag(index)
        }
      }
      .tabViewStyle(.page(indexDisplayMode: .always))
      .indexViewStyle(.page(backgroundDisplayMode: .always))
      .accessibilityIdentifier("interviewDeck")

      DeckControls(
        isPlaying: $isPlaying, thinkTime: $thinkTime, progress: phaseProgress,
        isRevealed: revealed.contains(current),
        onPrevious: { step(by: -1) }, onReveal: { toggleByUser(current) },
        onNext: { step(by: 1) })
    }
    .onAppear { if voiceOverEnabled { isPlaying = false } }
    .task(
      id: AutoplayStep(
        index: current, isRevealed: revealed.contains(current), isPlaying: isPlaying,
        thinkTime: thinkTime)
    ) {
      await runAutoplayStep()
    }
  }

  /// One phase of autoplay. Changing the card, the reveal state, or play/pause
  /// restarts this task, and cancellation ends the sleep early.
  private func runAutoplayStep() async {
    phaseProgress = 0
    guard isPlaying, cards.indices.contains(current) else { return }
    let card = cards[current]
    let isRevealed = revealed.contains(current)
    let duration = isRevealed ? Self.readingTime(for: card.answer) : thinkTime
    // Let the reset to 0 render first; otherwise SwiftUI coalesces 0 → 1 and the
    // bar jumps to full instead of filling over `duration`.
    try? await Task.sleep(for: .milliseconds(50))
    guard !Task.isCancelled else { return }
    withAnimation(.linear(duration: duration)) { phaseProgress = 1 }
    do {
      try await Task.sleep(for: .seconds(duration))
    } catch {
      return  // cancelled: the user swiped, tapped, or paused
    }
    if isRevealed {
      let next = (current + 1) % cards.count
      revealed.remove(next)  // replay the next card from its question
      withAnimation(.snappy) { current = next }
    } else {
      withAnimation(reduceMotion ? .easeInOut : .bouncy) { _ = revealed.insert(current) }
    }
  }

  /// Manual navigation. Keeps autoplay's play/pause state; the timer restarts on the new card.
  private func step(by delta: Int) {
    let next = (current + delta + cards.count) % cards.count
    revealed.remove(next)
    withAnimation(.snappy) { current = next }
  }

  private func toggleByUser(_ index: Int) {
    isPlaying = false  // the user is driving now
    withAnimation(reduceMotion ? .easeInOut : .bouncy) {
      if revealed.contains(index) { revealed.remove(index) } else { revealed.insert(index) }
    }
  }

  /// About 200 words per minute, never less than 8 seconds.
  static func readingTime(for text: String) -> Double {
    max(8, Double(text.split(separator: " ").count) / 3.3)
  }
}

/// What the autoplay task depends on; any change restarts it.
private struct AutoplayStep: Equatable {
  let index: Int
  let isRevealed: Bool
  let isPlaying: Bool
  let thinkTime: Double
}

private struct DeckControls: View {
  @Binding var isPlaying: Bool
  @Binding var thinkTime: Double
  let progress: Double
  let isRevealed: Bool
  let onPrevious: () -> Void
  let onReveal: () -> Void
  let onNext: () -> Void

  var body: some View {
    HStack(spacing: 10) {
      Button("Previous card", systemImage: "chevron.backward.circle.fill", action: onPrevious)
        .labelStyle(.iconOnly)
      Button(isRevealed ? "Hide" : "Reveal", action: onReveal)
        .buttonStyle(.bordered)
        .controlSize(.small)
        .font(.subheadline.bold())
        .accessibilityIdentifier("deckReveal")
      // A plain capsule animates `scaleEffect` smoothly; ProgressView jumps.
      Capsule()
        .fill(.orange.opacity(0.15))
        .overlay(alignment: .leading) {
          Capsule()
            .fill(.orange)
            .scaleEffect(x: isPlaying ? progress : 0, anchor: .leading)
        }
        .frame(height: 4)
        .clipShape(.capsule)  // never draw past the bar into the buttons
        .accessibilityElement()
        .accessibilityLabel("Time until the next step")
        .accessibilityValue(isPlaying ? "\(Int(progress * 100)) percent" : "Paused")
      Menu("Think time", systemImage: "timer") {
        Picker("Think time", selection: $thinkTime) {
          Text("10 seconds").tag(10.0)
          Text("30 seconds").tag(30.0)
          Text("60 seconds").tag(60.0)
        }
      }
      .labelStyle(.iconOnly)
      Button(
        isPlaying ? "Pause cards" : "Play cards",
        systemImage: isPlaying ? "pause.circle.fill" : "play.circle.fill",
        action: togglePlaying
      )
      .labelStyle(.iconOnly)
      .accessibilityIdentifier("deckPlayPause")
      Button("Next card", systemImage: "chevron.forward.circle.fill", action: onNext)
        .labelStyle(.iconOnly)
        .accessibilityIdentifier("deckNext")
    }
    .font(.title3)
    .tint(.orange)
  }

  private func togglePlaying() { isPlaying.toggle() }
}

private struct FlashCard: View {
  let card: InterviewCard
  let position: String
  let isRevealed: Bool
  let reduceMotion: Bool
  let onToggle: () -> Void

  /// Renders `inline code` and **bold** in card text; falls back to plain text.
  static func markdown(_ text: String) -> AttributedString {
    (try? AttributedString(
      markdown: text,
      options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)))
      ?? AttributedString(text)
  }

  var body: some View {
    // The whole card is one button: tap anywhere to flip.
    Button(action: onToggle) {
      VStack(alignment: .leading, spacing: 10) {
        HStack(spacing: 6) {
          Chip(card.kindLabel, tint: card.kind == .indirect ? .purple : .orange)
            .accessibilityIdentifier("cardKind")
          if let round = card.round { Chip(round.label, tint: .blue) }
          Spacer()
          Text(position).font(.caption2).foregroundStyle(.secondary)
        }
        Text(Self.markdown(card.question))
          .font(.headline)
          .fixedSize(horizontal: false, vertical: true)
        if isRevealed {
          // Scrolls so a long answer never clips at large Dynamic Type sizes.
          ScrollView {
            Text(Self.markdown(card.answer))
              .font(.callout)
              .frame(maxWidth: .infinity, alignment: .leading)
          }
          .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
        } else {
          Spacer(minLength: 0)
          Text("Tap the card or Reveal to see the answer")
            .font(.caption)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity)
          Spacer(minLength: 0)
        }
      }
      .padding(14)
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
      .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .accessibilityIdentifier("cardToggle")
    .accessibilityValue(isRevealed ? "Answer shown" : "Answer hidden")
    .accessibilityHint(isRevealed ? "Hides the answer" : "Reveals the answer")
    .background(.background, in: .rect(cornerRadius: 12))
    .overlay {
      RoundedRectangle(cornerRadius: 12).stroke(.orange.opacity(isRevealed ? 0.8 : 0.4))
    }
    // A short spring "flip" each time the answer is revealed or hidden.
    .keyframeAnimator(initialValue: 0.0, trigger: isRevealed) { content, angle in
      content.rotation3DEffect(.degrees(reduceMotion ? 0 : angle), axis: (x: 0, y: 1, z: 0))
    } keyframes: { _ in
      CubicKeyframe(-14, duration: 0.14)
      SpringKeyframe(0, duration: 0.5, spring: .bouncy)
    }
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
