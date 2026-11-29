import AVFoundation
import MediaPlayer
import Observation

/// Reads lessons and interview cards aloud with on-device speech: free, offline, private.
/// Keeps playing in the background and shows lock-screen controls.
@MainActor
@Observable
final class AudioPlayer {
  /// What's queued, such as "MVC lesson" or "Today's pumpkins".
  private(set) var queueTitle = ""
  private(set) var segments: [AudioSegment] = []
  private(set) var index = 0
  private(set) var isPlaying = false
  /// Playback speed multiplier, remembered between launches.
  var speed: Double = UserDefaults.standard.object(forKey: "audioSpeed") as? Double ?? 1 {
    didSet {
      UserDefaults.standard.set(speed, forKey: "audioSpeed")
      if isPlaying { restartCurrent() }
    }
  }

  /// The chosen voice's identifier; nil means "best installed".
  var voiceID: String? = UserDefaults.standard.string(forKey: "audioVoice") {
    didSet {
      UserDefaults.standard.set(voiceID, forKey: "audioVoice")
      if isPlaying { restartCurrent() }
    }
  }

  var isActive: Bool { !segments.isEmpty }
  var current: AudioSegment? { segments.indices.contains(index) ? segments[index] : nil }

  @ObservationIgnored private let synthesizer = AVSpeechSynthesizer()
  @ObservationIgnored private let relay = SpeechRelay()
  /// The utterance we're waiting on. A "finished" for anything else (a cancelled or
  /// skipped utterance) is ignored.
  @ObservationIgnored private var speaking: ObjectIdentifier?

  init() {
    synthesizer.delegate = relay
    relay.onFinish = { [weak self] finished in
      Task { @MainActor in self?.utteranceFinished(finished) }
    }
    configureRemoteCommands()
  }

  // MARK: Controls

  func play(_ segments: [AudioSegment], title: String) {
    stop()
    queueTitle = title
    self.segments = segments
    index = 0
    activateSession()
    speakCurrent()
  }

  func togglePlayPause() {
    if synthesizer.isPaused {
      synthesizer.continueSpeaking()
      isPlaying = true
    } else if synthesizer.isSpeaking {
      synthesizer.pauseSpeaking(at: .word)
      isPlaying = false
    } else if isActive {
      speakCurrent()
    }
    updateNowPlaying()
  }

  func next() {
    guard index < segments.count - 1 else { return }
    index += 1
    restartCurrent()
  }

  func previous() {
    index = max(0, index - 1)
    restartCurrent()
  }

  func stop() {
    speaking = nil
    synthesizer.stopSpeaking(at: .immediate)
    segments = []
    index = 0
    isPlaying = false
    MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
  }

  // MARK: Speaking

  private func restartCurrent() {
    speaking = nil
    synthesizer.stopSpeaking(at: .immediate)
    speakCurrent()
  }

  private func speakCurrent() {
    guard let segment = current else { return }
    // SSML adds a short breath between sentences, which is most of what makes speech
    // sound read-by-a-person instead of run-on. Falls back to plain text if parsing fails.
    let utterance =
      AVSpeechUtterance(ssmlRepresentation: VoiceStyle.ssml(segment.text))
      ?? AVSpeechUtterance(string: segment.text)
    utterance.voice = VoiceStyle.voice(id: voiceID)
    // A touch slower than the system default reads as calmer and more natural.
    utterance.rate = min(
      AVSpeechUtteranceMaximumSpeechRate, AVSpeechUtteranceDefaultSpeechRate * 0.94 * Float(speed))
    utterance.postUtteranceDelay = segment.pauseAfter
    speaking = ObjectIdentifier(utterance)
    synthesizer.speak(utterance)
    isPlaying = true
    updateNowPlaying()
  }

  private func utteranceFinished(_ finished: ObjectIdentifier) {
    guard finished == speaking, isActive else { return }
    if index < segments.count - 1 {
      index += 1
      speakCurrent()
    } else {
      stop()  // finished the queue
    }
  }

  // MARK: System integration

  private func activateSession() {
    try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
    try? AVAudioSession.sharedInstance().setActive(true)
  }

  private func updateNowPlaying() {
    guard let segment = current else { return }
    MPNowPlayingInfoCenter.default().nowPlayingInfo = [
      MPMediaItemPropertyTitle: segment.title,
      MPMediaItemPropertyAlbumTitle: queueTitle,
      MPMediaItemPropertyArtist: "SwiftPumpkin",
      MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0,
    ]
  }

  private func configureRemoteCommands() {
    let center = MPRemoteCommandCenter.shared()
    center.togglePlayPauseCommand.addTarget { [weak self] _ in
      Task { @MainActor in self?.togglePlayPause() }
      return .success
    }
    center.playCommand.addTarget { [weak self] _ in
      Task { @MainActor in if self?.isPlaying == false { self?.togglePlayPause() } }
      return .success
    }
    center.pauseCommand.addTarget { [weak self] _ in
      Task { @MainActor in if self?.isPlaying == true { self?.togglePlayPause() } }
      return .success
    }
    center.nextTrackCommand.addTarget { [weak self] _ in
      Task { @MainActor in self?.next() }
      return .success
    }
    center.previousTrackCommand.addTarget { [weak self] _ in
      Task { @MainActor in self?.previous() }
      return .success
    }
  }
}

/// Voice selection and pacing for natural-sounding speech.
enum VoiceStyle {
  /// Voices people tend to find most natural, in preference order, when installed.
  private static let preferredNames = ["Zoe", "Ava", "Evan", "Nathan", "Noelle", "Joelle", "Tom"]

  /// Installed English voices, best first: Premium, then Enhanced, then the rest.
  static var installed: [AVSpeechSynthesisVoice] {
    AVSpeechSynthesisVoice.speechVoices()
      .filter { $0.language.hasPrefix("en") }
      // Only real speaking voices: skip novelty voices ("Bubbles", "Bad News") and Eloquence.
      .filter { $0.identifier.hasPrefix("com.apple.voice.") }
      .sorted { rank($0) > rank($1) }
  }

  /// True when only basic voices are installed, so a tip to download a better one helps.
  static var onlyBasicVoices: Bool {
    !installed.contains { $0.quality == .premium || $0.quality == .enhanced }
  }

  static func voice(id: String?) -> AVSpeechSynthesisVoice? {
    if let id, let chosen = AVSpeechSynthesisVoice(identifier: id) { return chosen }
    return installed.first ?? AVSpeechSynthesisVoice(language: "en-US")
  }

  static func label(_ voice: AVSpeechSynthesisVoice) -> String {
    switch voice.quality {
    case .premium: "\(voice.name) (Premium)"
    case .enhanced: "\(voice.name) (Enhanced)"
    default: voice.name
    }
  }

  /// Sentences separated by short breaks, wrapped as SSML.
  static func ssml(_ text: String) -> String {
    let escaped =
      text
      .replacing("&", with: "&amp;")
      .replacing("<", with: "&lt;")
      .replacing(">", with: "&gt;")
    let body = escaped.replacing(/([.?!:])\s+/) { match in
      "\(match.output.1)" + #"<break time="280ms"/>"#
    }
    return "<speak>\(body)</speak>"
  }

  private static func rank(_ voice: AVSpeechSynthesisVoice) -> Int {
    var score = voice.quality.rawValue * 100
    if voice.language == "en-US" { score += 20 }
    if let index = preferredNames.firstIndex(where: { voice.name.hasPrefix($0) }) {
      score += 10 - index
    }
    return score
  }
}

/// Receives synthesizer callbacks (delivered off the main actor) and forwards which
/// utterance finished. The player decides on the main actor whether it still cares.
// SAFETY: `onFinish` is assigned once in AudioPlayer.init, before any utterance is spoken,
// and only read afterwards; the closure itself is @Sendable. Nothing else is mutable.
// Removal plan: replace the delegate with an async event stream if AVFoundation adds one.
private final class SpeechRelay: NSObject, AVSpeechSynthesizerDelegate, @unchecked Sendable {
  var onFinish: (@Sendable (ObjectIdentifier) -> Void)?

  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance)
  {
    onFinish?(ObjectIdentifier(utterance))
  }
}
