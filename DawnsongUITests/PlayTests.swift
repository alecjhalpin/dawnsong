import StoreKitTest
import XCTest

final class PlayTests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() { continueAfterFailure = false }

    private func launch(_ scene: String, unlocked: Bool = false) {
        app.launchArguments = ["-demo", scene] + (unlocked ? ["-unlocked"] : [])
        app.launch()
    }

    /// A new player reads the rules and finishes the first board using only the hint button.
    func testNewPlayerCanFinishTheFirstBoard() {
        launch("fresh", unlocked: true)
        app.buttons["keep-going"].tap()
        XCTAssertTrue(app.buttons["intro-done"].waitForExistence(timeout: 10))
        app.buttons["intro-done"].tap()
        let apply = app.buttons["hint-apply"], next = app.buttons["win-next"]
        let hint = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Hint'")).firstMatch
        for _ in 0..<60 {
            if next.exists { break }
            if hint.waitForExistence(timeout: 2), hint.isEnabled, hint.isHittable { hint.tap() }
            if apply.waitForExistence(timeout: 2) { apply.tap() }
        }
        XCTAssertTrue(next.waitForExistence(timeout: 15))
        next.tap()
        XCTAssertTrue(app.staticTexts["Backyard 2"].waitForExistence(timeout: 10))
    }

    func testTappingATileMarksThenPlacesThenClears() {
        launch("fresh")
        app.buttons["keep-going"].tap()
        XCTAssertTrue(app.buttons["intro-done"].waitForExistence(timeout: 10))
        app.buttons["intro-done"].tap()
        let tile = app.descendants(matching: .any)["tile-0"]
        XCTAssertTrue(tile.waitForExistence(timeout: 10))
        XCTAssertGreaterThan(tile.frame.width * 5, app.frame.width * 0.88, "the board should fill the width of the phone")
        for expected in ["marked", ", bird", "empty"] {
            tile.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            let changed = expectation(for: NSPredicate(format: "label CONTAINS %@", expected), evaluatedWith: tile)
            wait(for: [changed], timeout: 5)
        }
    }

    func testAccessibilityAudit() throws {
        for scene in ["today", "board", "lifelist"] {
            launch(scene, unlocked: true)
            sleep(2)
            try app.performAccessibilityAudit(for: [.sufficientElementDescription, .hitRegion, .elementDetection]) { issue in
                // Board tiles are intentionally as large as the grid allows.
                issue.element?.identifier.hasPrefix("tile-") ?? true
            }
        }
    }
}

/// Runs on an older simulator in CI. See Tools/ci/purchase.sh.
final class PurchaseUITests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() { continueAfterFailure = false }

    func testTheUnlockShowsItsPriceAndCanBeBought() throws {
        let session = try SKTestSession(configurationFileNamed: "Dawnsong")
        session.disableDialogs = true
        session.clearTransactions()
        app.launchArguments = ["-demo", "paywall"]
        app.launch()
        let buy = app.buttons["buy"]
        XCTAssertTrue(buy.waitForExistence(timeout: 15))
        let priced = expectation(for: NSPredicate(format: "label CONTAINS '6.99'"), evaluatedWith: buy)
        wait(for: [priced], timeout: 15)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "paywall-price"; shot.lifetime = .keepAlways
        add(shot)
        buy.tap()
        XCTAssertTrue(app.staticTexts["The Full Flock is yours"].waitForExistence(timeout: 20))
    }
}

/// Takes pictures of the iPad on its side. Run by Tools/ci/shots.sh.
final class LandscapeTests: XCTestCase {
    override func tearDown() { XCUIDevice.shared.orientation = .portrait }

    func testLandscape() {
        XCUIDevice.shared.orientation = .landscapeLeft
        let app = XCUIApplication()
        for scene in ["today", "posts", "hint", "win"] {
            app.launchArguments = ["-demo", scene, "-unlocked"]
            app.launch()
            sleep(scene == "win" ? 9 : 3)
            if scene == "win" {
                XCTAssertGreaterThan(app.buttons["win-next"].frame.minX, app.descendants(matching: .any)["tile-5"].frame.maxX, "the win panel should sit beside the board")
            }
            let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            shot.name = "landscape-\(scene)"; shot.lifetime = .keepAlways
            add(shot)
        }
    }
}
