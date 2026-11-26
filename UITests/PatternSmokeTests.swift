import XCTest

/// Opens every pattern screen and exercises the key interactions.
/// Run: Product › Test (⌘U), or see README for the command line.
final class PatternSmokeTests: XCTestCase {
    private let patterns = [
        "mvc", "mvvm", "viper", "coordinator",
        "dependencyInjection", "protocolOriented", "facadeModules", "serviceVsSingleton", "decoupledLayers",
        "delegate", "pubSub", "completionHandler", "promisesAsync",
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
            while !row.isHittable && swipes < 10 { app.swipeUp(); swipes += 1 }
            XCTAssertTrue(row.isHittable, "Row for \(id) not reachable")
            row.tap()
            XCTAssertTrue(app.buttons["answerCard.toggle"].waitForExistence(timeout: 3), "\(id) has no answer card")
            app.navigationBars.buttons.element(boundBy: 0).tap()
        }
    }

    @MainActor
    func testMVVMSavesANote() {
        let app = XCUIApplication()
        app.launch()
        app.buttons["pattern.mvvm"].tap()
        app.textFields["recipientField"].tap()
        app.textFields["recipientField"].typeText("Mom")
        app.textFields["messageField"].tap()
        app.textFields["messageField"].typeText("Thank you for the litti chokha")
        app.buttons["saveButton"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Saved'")).firstMatch.waitForExistence(timeout: 3))
    }

    @MainActor
    func testBuggyCompletionHandlerFiresTwice() {
        let app = XCUIApplication()
        app.launch()
        let row = app.buttons["pattern.completionHandler"]
        while !row.isHittable { app.swipeUp() }
        row.tap()
        app.buttons["sendLegacy"].tap()
        XCTAssertTrue(app.staticTexts["CALLBACKS FIRED: 2  ·  ROWS: 2"].waitForExistence(timeout: 3)
                      || app.staticTexts["Callbacks fired: 2  ·  rows: 2"].waitForExistence(timeout: 1))
    }
}
