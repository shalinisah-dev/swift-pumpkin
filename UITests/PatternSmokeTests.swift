import XCTest

/// Opens every pattern screen and exercises the key interactions.
/// Run: Product › Test (⌘U), or see README for the command line.
final class PatternSmokeTests: XCTestCase {
  private let patterns = [
    "mvc", "mvvm", "mvp", "viper", "vip", "coordinator", "unidirectional",
    "dependencyInjection", "protocolOriented", "facadeModules", "repository", "factoryBuilder",
    "serviceVsSingleton", "decoupledLayers", "featureModules",
    "delegate", "pubSub", "completionHandler", "promisesAsync", "concurrency",
    "declarative", "stateManagement",
  ]

  override func setUp() { continueAfterFailure = false }

  @MainActor
  func testEveryPatternScreenOpens() {
    let app = XCUIApplication()
    app.launch()
    for id in patterns {
      let row = app.buttons["pattern.\(id)"]
      var swipes = 0
      while !row.isHittable && swipes < 10 {
        app.swipeUp()
        swipes += 1
      }
      XCTAssertTrue(row.isHittable, "Row for \(id) not reachable")
      row.tap()
      XCTAssertTrue(app.buttons["Learn"].waitForExistence(timeout: 3), "\(id) has no Learn tab")
      app.buttons["In this app"].tap()
      XCTAssertTrue(
        app.descendants(matching: .any)["inThisApp.wiring"].firstMatch.waitForExistence(timeout: 2),
        "\(id) has no in-app wiring")
      app.buttons["Interview Q&A"].tap()
      XCTAssertTrue(
        app.descendants(matching: .any)["interviewDeck"].firstMatch.waitForExistence(timeout: 2),
        "\(id) has no interview deck")
      app.navigationBars.buttons.element(boundBy: 0).tap()
    }
  }

  @MainActor
  func testInterviewDeckAutoplaysThenHandsControlToTheUser() {
    let app = XCUIApplication()
    app.launch()
    app.buttons["pattern.mvvm"].tap()
    app.buttons["Interview Q&A"].tap()
    XCTAssertTrue(
      app.descendants(matching: .any)["interviewDeck"].firstMatch.waitForExistence(timeout: 3))

    // Autoplay is opt-in: turn it on, then the first card flips on its own.
    app.buttons["deckPlayPause"].tap()
    let toggles = app.buttons.matching(identifier: "cardToggle")
    let shown = toggles.matching(NSPredicate(format: "value == 'Answer shown'")).firstMatch
    XCTAssertTrue(shown.waitForExistence(timeout: 35), "Autoplay should reveal the answer")

    // Pause hands control back to the user.
    let playPause = app.buttons["deckPlayPause"]
    playPause.tap()
    XCTAssertEqual(playPause.label, "Auto-play cards")

    // Swipe to a real interview question and reveal it by hand.
    app.descendants(matching: .any)["interviewDeck"].firstMatch.swipeLeft()
    let kinds = app.descendants(matching: .any).matching(identifier: "cardKind")
    XCTAssertTrue(
      kinds.matching(NSPredicate(format: "label BEGINSWITH 'Asked'")).firstMatch
        .waitForExistence(timeout: 3))
    let hidden = toggles.matching(NSPredicate(format: "value == 'Answer hidden'"))
      .allElementsBoundByIndex.first { $0.isHittable }
    hidden?.tap()
    XCTAssertTrue(
      toggles.matching(NSPredicate(format: "value == 'Answer shown'")).count >= 1,
      "Tapping should reveal the answer")
  }

  @MainActor
  func testDailyDrillRatesFiveCardsThenFinishes() {
    let app = XCUIApplication()
    app.launch()
    app.buttons["drill.start"].tap()
    for _ in 0..<5 {
      let toggle = app.buttons.matching(identifier: "cardToggle")
        .matching(NSPredicate(format: "value == 'Answer hidden'"))
        .allElementsBoundByIndex.first { $0.isHittable }
      toggle?.tap()
      let nailed = app.buttons.matching(identifier: "rateNailed").allElementsBoundByIndex
        .first { $0.isHittable }
      XCTAssertNotNil(nailed, "Revealed card should offer Nailed it")
      nailed?.tap()
      _ = app.buttons["drill.done"].waitForExistence(timeout: 1.5)
    }
    XCTAssertTrue(app.buttons["drill.done"].waitForExistence(timeout: 3))
    XCTAssertTrue(app.staticTexts["Done for today"].exists)
  }

  @MainActor
  func testSwipeRightRatesTheCardAndAdvances() {
    let app = XCUIApplication()
    app.launch()
    app.buttons["pattern.mvvm"].tap()
    app.buttons["Interview Q&A"].tap()
    let top = app.buttons.matching(identifier: "cardToggle").allElementsBoundByIndex
      .first { $0.isHittable }
    XCTAssertNotNil(top)
    top?.tap()  // flip first: unrevealed cards don't accept a verdict
    XCTAssertTrue(app.buttons["rateNailed"].waitForExistence(timeout: 2))
    top?.swipeRight()
    XCTAssertTrue(
      app.staticTexts["2/7"].waitForExistence(timeout: 3), "Swiping right should move to card 2")
  }

  @MainActor
  func testSourceViewerShowsRealCode() {
    let app = XCUIApplication()
    app.launch()
    app.buttons["pattern.mvc"].tap()
    app.buttons["In this app"].tap()
    app.buttons["source.MVCNoteViewController.swift"].tap()
    XCTAssertTrue(
      app.staticTexts.containing(
        NSPredicate(format: "label CONTAINS 'final class MVCNoteViewController'")
      )
      .firstMatch.waitForExistence(timeout: 3))
  }

  @MainActor
  func testListenShowsMiniPlayerAndCompleteToggles() {
    let app = XCUIApplication()
    app.launch()
    app.buttons["pattern.mvc"].tap()
    app.buttons["listen.pattern"].tap()
    let player = app.descendants(matching: .any)["miniPlayer"].firstMatch
    XCTAssertTrue(player.waitForExistence(timeout: 3), "Listening should show the mini player")
    app.buttons["player.stop"].tap()
    XCTAssertFalse(player.waitForExistence(timeout: 1))

    let toggle = app.buttons["complete.toggle"]
    XCTAssertEqual(toggle.label, "Mark complete")
    toggle.tap()
    XCTAssertEqual(toggle.label, "Mark not complete")
    toggle.tap()  // leave state as found
  }

  @MainActor
  func testTappingATypeShowsItsOutline() {
    let app = XCUIApplication()
    app.launch()
    app.buttons["pattern.mvvm"].tap()
    app.buttons["In this app"].tap()
    app.buttons["node.NoteViewModel"].tap()
    XCTAssertTrue(app.descendants(matching: .any)["snippetSheet"].waitForExistence(timeout: 3))
    XCTAssertTrue(
      app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'func save() async { … }'"))
        .firstMatch.waitForExistence(timeout: 3), "Bodies should collapse to { … }")
  }

  @MainActor
  func testMVVMSavesANote() {
    let app = XCUIApplication()
    app.launch()
    app.buttons["pattern.mvvm"].tap()
    app.buttons["In this app"].tap()
    app.textFields["recipientField"].tap()
    app.textFields["recipientField"].typeText("Mom")
    app.textFields["messageField"].tap()
    app.textFields["messageField"].typeText("Thank you for the litti chokha")
    app.buttons["saveButton"].tap()
    XCTAssertTrue(
      app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Saved'")).firstMatch
        .waitForExistence(timeout: 3))
  }

  @MainActor
  func testBuggyCompletionHandlerFiresTwice() {
    let app = XCUIApplication()
    app.launch()
    let row = app.buttons["pattern.completionHandler"]
    while !row.isHittable { app.swipeUp() }
    row.tap()
    app.buttons["In this app"].tap()
    app.buttons["sendLegacy"].tap()
    XCTAssertTrue(
      app.staticTexts["CALLBACKS FIRED: 2  ·  ROWS: 2"].waitForExistence(timeout: 3)
        || app.staticTexts["Callbacks fired: 2  ·  rows: 2"].waitForExistence(timeout: 1))
  }
}
