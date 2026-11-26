import SwiftUI

// MARK: - The singleton way: global access, hidden state

@MainActor
final class LegacyThanksCounter {
    static let shared = LegacyThanksCounter()   // one instance, reachable from anywhere
    private(set) var count = 0
    func increment() { count += 1 }
}

@MainActor
struct SingletonGratitudeTracker {
    // The dependency is invisible from the outside.
    func recordThanks() -> Int {
        LegacyThanksCounter.shared.increment()
        return LegacyThanksCounter.shared.count
    }
}

// MARK: - The service way: same single instance in the app, but injected

@MainActor
protocol ThanksCounting: AnyObject {
    var count: Int { get }
    func increment()
}

@MainActor
final class ThanksCounter: ThanksCounting {
    private(set) var count = 0
    func increment() { count += 1 }
}

@MainActor
struct InjectedGratitudeTracker {
    let counter: any ThanksCounting   // the dependency is in the signature
    func recordThanks() -> Int {
        counter.increment()
        return counter.count
    }
}

// MARK: - Demo: run the same "unit test" twice

struct ServiceVsSingletonDemo: View {
    @State private var results: [String] = []

    var body: some View {
        Form {
            Section {
                Button("Run test: \"recording one thanks returns 1\"") { runTests() }
                    .accessibilityIdentifier("runTests")
            } footer: {
                Text("Each tap simulates a fresh test run. A real test suite runs many tests in one process, so this is what happens.")
            }
            Section("Results") {
                if results.isEmpty { Text("Tap the button a few times.").foregroundStyle(.secondary) }
                ForEach(Array(results.enumerated()), id: \.offset) { _, line in
                    Text(line).font(.callout.monospaced())
                }
            }
            Section {
                Text("The singleton's count leaks between tests: 1, 2, 3… and the test fails on the second run. The injected service gets a fresh ThanksCounter per test and passes every time. In the app you'd still create exactly ONE ThanksCounter at the composition root.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
    }

    private func runTests() {
        let run = results.count / 2 + 1
        let singleton = SingletonGratitudeTracker().recordThanks()
        let injected = InjectedGratitudeTracker(counter: ThanksCounter()).recordThanks()
        results.append("Run \(run) singleton → \(singleton) \(singleton == 1 ? "✅" : "❌ expected 1")")
        results.append("Run \(run) injected  → \(injected) \(injected == 1 ? "✅" : "❌ expected 1")")
    }
}
