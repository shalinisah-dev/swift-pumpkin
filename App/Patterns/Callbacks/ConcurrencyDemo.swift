import Observation
import PumpkinDomain
import SwiftUI

// Swift 6 concurrency, shown through the most common real bug: out-of-order search results.
//
// Each keystroke starts a search. Here, shorter queries are slower (like a broad query
// that scans more data), so without cancellation the search for "p" finishes AFTER the
// search for "pumpkin" and overwrites it. The fix is structured: one Task per search,
// cancel the previous one, and check for cancellation after every suspension point.

@MainActor
@Observable
final class PumpkinSearchModel {
  /// Whether a new search cancels the one in flight. Turn it off to see the bug.
  var cancelsStale = true
  private(set) var query = ""
  private(set) var results: [String] = []
  private(set) var resultsFor = ""
  private(set) var log: [LogLine] = []
  private var searchTask: Task<Void, Never>?

  private let catalog =
    Pumpkin.allCases.map(\.displayName) + ["Pumpkin pie", "Pumpkin patch", "Pumpkin spice"]

  /// True when the list on screen answers an older query than the one typed.
  var isStale: Bool { !resultsFor.isEmpty && resultsFor != query }

  func type(_ text: String) {
    query = text
    if cancelsStale { searchTask?.cancel() }
    searchTask = Task { await search(text) }
  }

  /// Simulates someone typing "pumpkin" quickly, one character every 80 ms.
  func typeQuickly(_ word: String = "pumpkin") async {
    results = []
    resultsFor = ""
    for end in word.indices.dropFirst() + [word.endIndex] {
      type(String(word[..<end]))
      try? await Task.sleep(for: .milliseconds(80))
    }
  }

  private func search(_ text: String) async {
    let delay = max(150, 1_200 - text.count * 160)  // shorter query, slower search
    do {
      try await Task.sleep(for: .milliseconds(delay))
    } catch {
      log.prepend("cancelled \"\(text)\"")
      return
    }
    // After any await, the world may have moved on. Check before publishing.
    guard !Task.isCancelled else { return }
    results = catalog.filter { text.isEmpty || $0.localizedStandardContains(text) }
    resultsFor = text
    log.prepend("showed results for \"\(text)\" after \(delay) ms")
  }
}

struct ConcurrencyDemo: View {
  @State private var model = PumpkinSearchModel()

  var body: some View {
    Form {
      Section {
        Toggle("Cancel stale searches", isOn: $model.cancelsStale)
          .accessibilityIdentifier("cancelStale")
        Button("Type \"pumpkin\" quickly", systemImage: "keyboard", action: typeQuickly)
          .accessibilityIdentifier("typeQuickly")
      } footer: {
        Text("Shorter queries are slower here, so without cancellation an early search lands last.")
      }

      Section {
        LabeledContent("Typed", value: "\"\(model.query)\"")
        LabeledContent("Showing results for", value: "\"\(model.resultsFor)\"")
          .foregroundStyle(model.isStale ? .red : .primary)
          .accessibilityIdentifier("resultsFor")
        if model.isStale {
          Label("Stale results on screen", systemImage: "exclamationmark.triangle.fill")
            .foregroundStyle(.red)
            .accessibilityIdentifier("staleWarning")
        }
        ForEach(model.results, id: \.self) { Text($0) }
      }

      Section("What happened") {
        ForEach(model.log.prefix(10)) { line in
          Text(line.value).font(.caption.monospaced())
        }
      }
    }
  }

  private func typeQuickly() {
    Task { await model.typeQuickly() }
  }
}
