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
/// One card in a deck, with the pattern it belongs to (a daily drill mixes patterns).
struct DeckItem: Hashable {
  let pattern: PatternID
  let card: InterviewCard
}

struct InterviewDeck: View {
  let items: [DeckItem]
  /// Called after the last card is rated (used by the daily drill's finish moment).
  /// Without it, the deck loops.
  var onFinished: (() -> Void)? = nil

  @Environment(AppContainer.self) private var container
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
  @State private var current = 0
  @State private var revealed: Set<Int> = []
  /// Off until the reader presses play: no countdown before you've read the question.
  @State private var isPlaying = false
  @AppStorage("deckAutoplay") private var autoplay = false
  /// The last verdict, shown briefly so a tap is never silent.
  @State private var confirmation: String?
  @State private var phaseProgress = 0.0
  /// The top card's drag. Horizontal travel drives tilt, the stamp and the decision.
  @State private var drag = CGSize.zero
  @State private var isFlying = false
  /// Seconds a question shows before it flips. A per-viewer preference.
  @AppStorage("deckThinkTime") private var thinkTime = 30.0

  /// How far to drag before letting go counts as a decision.
  private static let threshold = 110.0

  var body: some View {
    VStack(spacing: 12) {
      ZStack {
        // Indices are stable identity: `items` never changes for the life of the deck.
        ForEach(stack, id: \.self) { index in
          let depth = depth(of: index)
          Group {
            if depth == 0 {
              FlashCard(
                item: items[index],
                position: "\(index + 1)/\(items.count)",
                isRevealed: revealed.contains(index),
                reduceMotion: reduceMotion,
                onToggle: { toggleByUser(index) },
                onRate: { commit($0) }
              )
            } else {
              PeekCard(item: items[index], position: "\(index + 1)/\(items.count)")
            }
          }
          .overlay(alignment: .top) {
            if depth == 0 { SwipeStamp(travel: drag.width, threshold: Self.threshold) }
          }
          .scaleEffect(reduceMotion ? 1 : 1 - Double(depth) * 0.05)
          .offset(y: Double(depth) * 30)
          .offset(x: depth == 0 ? drag.width : 0, y: depth == 0 ? drag.height * 0.15 : 0)
          .rotationEffect(
            .degrees(depth == 0 && !reduceMotion ? drag.width / 18 : 0), anchor: .bottom
          )
          .opacity(depth == 0 ? 1 : 0.85)
          .zIndex(Double(-depth))
          .allowsHitTesting(depth == 0)
          .simultaneousGesture(swipe(for: index), including: depth == 0 ? .all : .subviews)
          .accessibilityHidden(depth != 0)
        }
      }
      .padding(.bottom, 56)  // room for the cards peeking behind
      .sensoryFeedback(.selection, trigger: abs(drag.width) > Self.threshold)
      // `.contain` keeps the cards' own identifiers instead of overriding them.
      .accessibilityElement(children: .contain)
      .accessibilityIdentifier("interviewDeck")

      DeckControls(
        isPlaying: $isPlaying, autoplay: $autoplay, thinkTime: $thinkTime, progress: phaseProgress,
        isRevealed: revealed.contains(current),
        onPrevious: { step(by: -1) }, onReveal: { toggleByUser(current) },
        onNext: { step(by: 1) })
    }
    .onAppear { isPlaying = autoplay && !voiceOverEnabled }
    .overlay(alignment: .top) {
      if let confirmation {
        Text(confirmation)
          .font(.subheadline.bold())
          .padding(.horizontal, 14)
          .padding(.vertical, 8)
          .background(.regularMaterial, in: .capsule)
          .transition(.opacity.combined(with: .move(edge: .top)))
          .accessibilityAddTraits(.updatesFrequently)
      }
    }
    .task(
      id: AutoplayStep(
        index: current, isRevealed: revealed.contains(current), isPlaying: isPlaying,
        thinkTime: thinkTime)
    ) {
      await runAutoplayStep()
    }
  }

  // MARK: Stack

  /// The top card and up to two behind it. Loops unless the deck has an end.
  private var stack: [Int] {
    (0..<min(3, items.count)).compactMap { offset in
      let index = current + offset
      if onFinished == nil { return index % items.count }
      return index < items.count ? index : nil
    }
  }

  private func depth(of index: Int) -> Int {
    stack.firstIndex(of: index) ?? 0
  }

  // MARK: Swiping

  private func swipe(for index: Int) -> some Gesture {
    DragGesture(minimumDistance: 20)
      .onChanged { value in
        guard !isFlying else { return }
        drag = value.translation
      }
      .onEnded { value in
        guard !isFlying else { return }
        let travel = value.translation.width
        let flung = abs(value.predictedEndTranslation.width) > Self.threshold * 2.4
        guard abs(travel) > Self.threshold || flung else {
          withAnimation(.bouncy) { drag = .zero }
          return
        }
        if revealed.contains(index) {
          commit(travel > 0 ? .nailed : .shaky)
        } else {
          // Rating before seeing the answer makes no sense: flip it instead.
          withAnimation(.bouncy) { drag = .zero }
          toggleByUser(index)
        }
      }
  }

  /// The hero interaction: the card leaves in the direction of the verdict, the
  /// rating carves the pattern's pumpkin, and the next card is already waiting.
  private func commit(_ rating: CardRating) {
    guard !isFlying, items.indices.contains(current) else { return }
    isFlying = true
    let item = items[current]
    container.progress.rate(rating, pattern: item.pattern, question: item.card.question)
    let message =
      rating == .nailed
      ? "Nailed it · \(item.pattern.info.title) pumpkin grows"
      : "Shaky · it comes back first next time"
    withAnimation(.snappy) { confirmation = message }
    AccessibilityNotification.Announcement(message).post()
    Task {
      try? await Task.sleep(for: .milliseconds(1_400))
      withAnimation(.snappy) { if confirmation == message { confirmation = nil } }
    }
    let direction: Double = rating == .nailed ? 1 : -1
    withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .easeIn(duration: 0.28)) {
      drag = CGSize(width: direction * 700, height: drag.height + 60)
    }
    Task {
      try? await Task.sleep(for: .milliseconds(300))
      advance()
      drag = .zero
      isFlying = false
    }
  }

  private func advance() {
    if current == items.count - 1, let onFinished {
      onFinished()
      return
    }
    let next = (current + 1) % items.count
    revealed.remove(next)  // every card starts from its question
    withAnimation(.snappy) { current = next }
  }

  // MARK: Autoplay

  /// One phase of autoplay. Changing the card, the reveal state, or play/pause
  /// restarts this task, and cancellation ends the sleep early.
  private func runAutoplayStep() async {
    phaseProgress = 0
    guard isPlaying, items.indices.contains(current) else { return }
    let card = items[current].card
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
      advance()  // unrated: it simply moves on, no verdict recorded
    } else {
      withAnimation(reduceMotion ? .easeInOut : .bouncy) { _ = revealed.insert(current) }
    }
  }

  /// Manual navigation. Keeps autoplay's play/pause state; the timer restarts on the new card.
  private func step(by delta: Int) {
    let next = (current + delta + items.count) % items.count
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

/// "NAILED IT" or "SHAKY", fading in as the card is dragged toward a verdict.
private struct SwipeStamp: View {
  let travel: Double
  let threshold: Double

  var body: some View {
    let strength = min(1, abs(travel) / threshold)
    HStack {
      if travel > 0 {
        stamp("NAILED IT", color: .orange, angle: -14)
        Spacer()
      } else if travel < 0 {
        Spacer()
        stamp("SHAKY", color: .purple, angle: 14)
      }
    }
    .padding(.horizontal, 24)
    .padding(.top, 56)
    .opacity(strength)
    .allowsHitTesting(false)
    .accessibilityHidden(true)
  }

  private func stamp(_ text: String, color: Color, angle: Double) -> some View {
    Text(text)
      .font(.title.bold())
      .foregroundStyle(color)
      .padding(.horizontal, 12)
      .padding(.vertical, 4)
      .overlay { RoundedRectangle(cornerRadius: 8).stroke(color, lineWidth: 4) }
      .rotationEffect(.degrees(angle))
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
  @Binding var autoplay: Bool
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
        isPlaying ? "Stop auto-play" : "Auto-play cards",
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

  /// An explicit choice, remembered for next time.
  private func togglePlaying() {
    isPlaying.toggle()
    autoplay = isPlaying
  }
}

private struct FlashCard: View {
  let item: DeckItem
  let position: String
  let isRevealed: Bool
  let reduceMotion: Bool
  let onToggle: () -> Void
  let onRate: (CardRating) -> Void

  @Environment(AppContainer.self) private var container

  private var card: InterviewCard { item.card }
  private var rating: CardRating? {
    container.progress.rating(for: item.pattern, question: card.question)
  }

  /// Renders `inline code` and **bold** in card text; falls back to plain text.
  static func markdown(_ text: String) -> AttributedString {
    (try? AttributedString(
      markdown: text,
      options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)))
      ?? AttributedString(text)
  }

  var body: some View {
    VStack(spacing: 0) {
      // The card body is one button: tap anywhere to flip.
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
            ScrollView {
              BulletList(paragraph: card.answer)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
          } else {
            Spacer(minLength: 0)
            VStack(spacing: 8) {
              PumpkinBadge(stage: container.progress.stage(for: item.pattern), size: 64)
              Text("Tap to flip. Then swipe right if you nailed it, left if shaky.")
                .font(.caption)
                .foregroundStyle(.secondary)
            }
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
      // VoiceOver equivalent of swiping right or left.
      .accessibilityActions {
        if isRevealed {
          Button("Nailed it") { onRate(.nailed) }
          Button("Shaky") { onRate(.shaky) }
        }
      }
      .accessibilityHint(isRevealed ? "Hides the answer" : "Reveals the answer")

      if isRevealed {
        RatingRow(
          rating: rating, stage: container.progress.stage(for: item.pattern), onRate: onRate
        )
        .padding([.horizontal, .bottom], 12)
        .transition(.opacity)
      }
    }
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

/// A card waiting behind the top one: same face, no controls, invisible to VoiceOver.
private struct PeekCard: View {
  let item: DeckItem
  let position: String

  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack(spacing: 6) {
        Chip(item.card.kindLabel, tint: item.card.kind == .indirect ? .purple : .orange)
        Spacer()
        Text(position).font(.caption2).foregroundStyle(.secondary)
      }
      Text(FlashCard.markdown(item.card.question)).font(.headline)
      Spacer(minLength: 0)
    }
    .padding(14)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    .background(.background, in: .rect(cornerRadius: 12))
    .overlay { RoundedRectangle(cornerRadius: 12).stroke(.orange.opacity(0.4)) }
    .accessibilityHidden(true)
  }
}

/// "How did that go?" The answer is the useful act (it schedules review) and the
/// delightful one (a nailed card carves the pumpkin) at the same time.
private struct RatingRow: View {
  let rating: CardRating?
  let stage: PumpkinStage
  let onRate: (CardRating) -> Void

  var body: some View {
    HStack(spacing: 10) {
      Button("Shaky", systemImage: "arrow.uturn.backward") { onRate(.shaky) }
        .buttonStyle(.bordered)
        .tint(rating == .shaky ? .purple : .secondary)
        .accessibilityIdentifier("rateShaky")
      Button("Nailed it", systemImage: "checkmark") { onRate(.nailed) }
        .buttonStyle(.borderedProminent)
        .tint(.orange)
        .accessibilityIdentifier("rateNailed")
      Spacer()
      PumpkinBadge(stage: stage, size: 36)
    }
    .font(.subheadline.bold())
    .sensoryFeedback(.success, trigger: rating) { _, new in new == .nailed }
    .sensoryFeedback(.impact(weight: .light), trigger: rating) { _, new in new == .shaky }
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
