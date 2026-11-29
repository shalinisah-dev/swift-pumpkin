import Foundation
import Testing

@testable import SwiftPumpkin

@Suite("Concurrency demo")
@MainActor
struct ConcurrencyDemoTests {
  @Test("Without cancellation, a slow early search overwrites the newest results")
  func staleWithoutCancellation() async throws {
    let model = PumpkinSearchModel()
    model.cancelsStale = false
    await model.typeQuickly()
    try await Task.sleep(for: .milliseconds(1_400))  // let every search finish
    #expect(model.query == "pumpkin")
    #expect(model.resultsFor == "p")
    #expect(model.isStale)
  }

  @Test("With cancellation, only the newest search publishes")
  func freshWithCancellation() async throws {
    let model = PumpkinSearchModel()
    model.cancelsStale = true
    await model.typeQuickly()
    try await Task.sleep(for: .milliseconds(1_400))
    #expect(model.resultsFor == "pumpkin")
    #expect(!model.isStale)
    #expect(!model.cancelled.isEmpty)
    #expect(model.arrivals.count == 1)
  }
}

@Suite("Bundled source")
struct BundledSourceTests {
  @Test("Every file a pattern points to can be read in the app", arguments: PatternID.allCases)
  func filesAreBundled(pattern: PatternID) {
    for path in pattern.info.files {
      #expect(SourceFile(path: path).load() != nil, "\(path) is not bundled")
    }
  }

  @Test("Every walkthrough links to at least one lesson and has five or more sections")
  func walkthroughs() {
    #expect(DesignWalkthrough.all.count == 4)
    #expect(DesignWalkthrough.all.allSatisfy { !$0.study.isEmpty && $0.sections.count >= 5 })
  }
}
