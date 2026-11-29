import SwiftUI

/// Compact controls for whatever is being read aloud. Lives above the bottom edge on every screen.
struct MiniPlayer: View {
  let player: AudioPlayer
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    HStack(spacing: 12) {
      Image(systemName: "waveform")
        .font(.title3)
        .foregroundStyle(.orange)
        .symbolEffect(.variableColor.iterative, isActive: player.isPlaying && !reduceMotion)
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 2) {
        Text(player.current?.title ?? "")
          .font(.subheadline.bold())
          .lineLimit(1)
        Text("\(player.queueTitle) · \(player.index + 1) of \(player.segments.count)")
          .font(.caption)
          .foregroundStyle(.secondary)
          .lineLimit(1)
      }
      Spacer(minLength: 0)
      Button("Previous", systemImage: "backward.fill", action: player.previous)
      Button(
        player.isPlaying ? "Pause" : "Play",
        systemImage: player.isPlaying ? "pause.fill" : "play.fill",
        action: player.togglePlayPause
      )
      .font(.title3)
      .accessibilityIdentifier("player.playPause")
      Button("Next", systemImage: "forward.fill", action: player.next)
      Menu {
        Picker("Speed", selection: Bindable(player).speed) {
          ForEach([1.0, 1.25, 1.5, 2.0], id: \.self) { speed in
            Text(speed.formatted(.number.precision(.fractionLength(0...2))) + "×").tag(speed)
          }
        }
        Menu("Voice") {
          Picker("Voice", selection: Bindable(player).voiceID) {
            Text("Best available").tag(String?.none)
            ForEach(VoiceStyle.installed.prefix(10), id: \.identifier) { voice in
              Text(VoiceStyle.label(voice)).tag(Optional(voice.identifier))
            }
          }
        }
        if VoiceStyle.onlyBasicVoices {
          Section("Sounds robotic?") {
            Text(
              "Download a free Premium voice: Settings › Accessibility › Spoken Content › Voices › English"
            )
          }
        }
      } label: {
        Text(player.speed.formatted(.number.precision(.fractionLength(0...2))) + "×")
          .font(.caption.bold().monospacedDigit())
      }
      .accessibilityLabel("Speed and voice")
      Button("Stop", systemImage: "xmark", action: player.stop)
        .accessibilityIdentifier("player.stop")
    }
    .labelStyle(.iconOnly)
    .tint(.primary)
    .padding(.horizontal, 14)
    .padding(.vertical, 10)
    .background(.regularMaterial, in: .capsule)
    .overlay { Capsule().stroke(.orange.opacity(0.3)) }
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("miniPlayer")
    .sensoryFeedback(.start, trigger: player.queueTitle)
  }
}
