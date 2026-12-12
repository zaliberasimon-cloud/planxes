import XCTest

final class SpikeUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testSpikeScreenShowsAllChecks() throws {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.staticTexts["Planxes"].waitForExistence(timeout: 15))
        for title in ["Datenspeicherung", "Signatur und Ablaufdatum", "Pausentimer 90 s", "Mitteilung"] {
            XCTAssertTrue(app.staticTexts[title].exists, "Fehlt: \(title)")
        }
        attachScreenshot(app, name: "01-Durchstich-oben")

        app.swipeUp()
        app.swipeUp()
        XCTAssertTrue(app.staticTexts["Widget-Erweiterung"].waitForExistence(timeout: 5))
        attachScreenshot(app, name: "02-Durchstich-unten")
    }

    @MainActor
    private func attachScreenshot(_ app: XCUIApplication, name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
