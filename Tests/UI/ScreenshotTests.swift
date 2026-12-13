import XCTest

/// Läuft mit Beispieldaten (`-uiDemo`) und legt Screenshots aller Hauptbildschirme ab.
@MainActor
final class ScreenshotTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-uiDemo"]
        app.launch()
    }

    private func shot(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func tab(_ id: String) {
        let button = app.buttons["tab.\(id)"]
        XCTAssertTrue(button.waitForExistence(timeout: 10))
        button.tap()
    }

    func testMainScreens() {
        XCTAssertTrue(app.staticTexts["PLANXES"].waitForExistence(timeout: 15))
        shot("01-Home")

        tab("training")
        XCTAssertTrue(app.staticTexts["Wochenplan".uppercased()].waitForExistence(timeout: 5))
        shot("02-Training")

        app.buttons["day.1"].tap()
        XCTAssertTrue(app.buttons["day.start"].waitForExistence(timeout: 5))
        shot("03-Tag")

        app.buttons["day.start"].tap()
        let complete = app.buttons["set.complete"].firstMatch
        XCTAssertTrue(complete.waitForExistence(timeout: 5))
        sleep(2) // Einblend-Animation abwarten
        shot("04-Workout")
        // Simulator verschluckt gelegentlich den ersten Tap nach dem Einblenden → bis zu 3 Versuche
        let rest = app.buttons["rest.expand"]
        for _ in 0..<3 where !rest.exists {
            complete.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            _ = rest.waitForExistence(timeout: 4)
        }
        XCTAssertTrue(rest.waitForExistence(timeout: 4))
        shot("05-Pause")
        app.buttons["rest.expand"].tap()
        sleep(1)
        shot("06-Pause-gross")
    }

    func testOtherTabs() {
        XCTAssertTrue(app.staticTexts["PLANXES"].waitForExistence(timeout: 15))
        tab("progress")
        XCTAssertTrue(app.staticTexts["Gewichtsverlauf"].waitForExistence(timeout: 5))
        shot("07-Progress")

        tab("nutrition")
        XCTAssertTrue(app.buttons["food.add"].waitForExistence(timeout: 5))
        shot("08-Ernaehrung")

        tab("skills")
        XCTAssertTrue(app.staticTexts["Planche"].waitForExistence(timeout: 5))
        shot("09-Skills")

        tab("home")
        app.buttons["avatar"].tap()
        XCTAssertTrue(app.staticTexts["Tagesziele"].waitForExistence(timeout: 5))
        shot("10-Profil")
    }

    func testNutritionFlows() {
        XCTAssertTrue(app.staticTexts["PLANXES"].waitForExistence(timeout: 15))
        tab("nutrition")
        XCTAssertTrue(app.buttons["food.add"].waitForExistence(timeout: 5))
        app.swipeUp()
        shot("11-Ernaehrung-unten")

        app.swipeDown()
        app.buttons["supplements.manage"].tap()
        XCTAssertTrue(app.staticTexts["Supplements"].waitForExistence(timeout: 5))
        shot("12-Supplements")
        app.buttons["Vitamin D3"].tap()
        XCTAssertTrue(app.buttons["supplement.save"].waitForExistence(timeout: 5))
        shot("13-Supplement-Editor")
        app.buttons["supplement.save"].tap()
        app.buttons["Fertig"].tap()

        XCTAssertTrue(app.buttons["food.add"].waitForExistence(timeout: 5))
        app.buttons["food.add"].tap()
        let field = app.descendants(matching: .any)["food.text"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("200 g Hähnchen, Reis und 1 Skyr")
        XCTAssertTrue(app.buttons["food.save"].isEnabled)
        shot("14-Essen-Text")
    }
}
