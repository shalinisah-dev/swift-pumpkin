import Combine
import PumpkinDomain
import SwiftUI

// Three generations of "tell me when it's done", same legacy API underneath.

extension LegacyThanksSender {
  /// 1) Promise/Future: the callback contract becomes an object.
  ///    A Future delivers at most one value; later promise calls are ignored.
  func sendFuture(_ note: ThankYouNote, buggy: Bool) -> Future<ThankYouNote, Error> {
    Future { promise in
      // Future's promise isn't Sendable-annotated; Future itself synchronizes it.
      let deliver = UncheckedSendable(promise)
      self.send(note, buggy: buggy) { deliver.value($0) }
    }
  }

  /// 2) async/await bridge: a CHECKED continuation enforces "exactly once" at runtime.
  ///    Resume twice → the program traps (in debug AND release).
  ///    Never resume → the runtime logs "leaked its continuation".
  func sendAsync(_ note: ThankYouNote, buggy: Bool) async throws -> ThankYouNote {
    try await withCheckedThrowingContinuation { continuation in
      send(note, buggy: buggy) { result in
        continuation.resume(with: result)
      }
    }
  }
}

struct PromisesAsyncDemo: View {
  @State private var log: [LogLine] = []
  @State private var cancellables = Set<AnyCancellable>()
  @State private var confirmCrash = false
  private let sender = LegacyThanksSender()
  private let note = ThankYouNote(
    recipient: "Mom", message: "Thank you for everything", pumpkin: .cinderella)

  var body: some View {
    Form {
      Section("Future (Combine)") {
        Button("Send with buggy legacy API → Future") {
          sender.sendFuture(note, buggy: true)
            .receive(on: RunLoop.main)
            .sink(
              receiveCompletion: { _ in },
              receiveValue: { log("Future delivered once: \($0.recipient)") }
            )
            .store(in: &cancellables)
        }
      }

      Section {
        Button("Send with async/await (correct legacy API)") {
          Task {
            do {
              let sent = try await sender.sendAsync(note, buggy: false)
              log("await returned once: \(sent.recipient) \(sent.pumpkin.emoji)")
            } catch {
              log("await threw: \(error.localizedDescription)")
            }
          }
        }
        .accessibilityIdentifier("sendAsync")
        #if DEBUG
          // Debug builds only: shipping an app that crashes on purpose would fail App Review.
          Button("Wrap the BUGGY API in a checked continuation…", role: .destructive) {
            confirmCrash = true
          }
        #else
          Button("What happens with the BUGGY API?") {
            log(
              "Checked continuation would trap: \"SWIFT TASK CONTINUATION MISUSE … tried to resume its continuation more than once\". Run a debug build to see it."
            )
          }
        #endif
      } header: {
        Text("async/await + withCheckedThrowingContinuation")
      } footer: {
        Text(
          "The buggy API calls back twice. A checked continuation turns that silent duplicate into a crash with a clear message: \"tried to resume its continuation more than once\". You see it in development, not in a user's notes."
        )
      }

      Section("Log") {
        if log.isEmpty { Text("Results appear here.").foregroundStyle(.secondary) }
        ForEach(log) { line in
          Text(line.value).font(.callout.monospaced())
        }
      }
    }
    .confirmationDialog(
      "This will crash the app on purpose.", isPresented: $confirmCrash, titleVisibility: .visible
    ) {
      Button("Crash it (that's the point)", role: .destructive) {
        Task { _ = try? await sender.sendAsync(note, buggy: true) }
      }
    } message: {
      Text("CheckedContinuation traps on a double resume. Relaunch the app afterwards.")
    }
  }

  private func log(_ line: String) { log.prepend(line) }
}

/// Bridges a pre-concurrency closure into a @Sendable context.
// SAFETY: used only to carry Combine's `Future.Promise` into the legacy completion
// handler. The promise is never mutated, and `Future` itself delivers at most one
// value even if the promise is called again (that's what this demo shows).
// Removal plan: delete with the Future demo, or bridge through AsyncStream instead.
struct UncheckedSendable<Value>: @unchecked Sendable {
  let value: Value
  init(_ value: Value) { self.value = value }
}
