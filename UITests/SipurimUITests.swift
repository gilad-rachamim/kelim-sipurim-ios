import XCTest

final class SipurimUITests: XCTestCase {
    private var app = XCUIApplication()
    private let mock = "http://127.0.0.1:8765/ok/shavua/"
    private let noAudio = "http://127.0.0.1:8765/noaudio/shavua/"
    private let dead = "http://127.0.0.1:1/shavua/"

    override func setUp() { continueAfterFailure = false }

    private func launch(api: String? = nil, reset: Bool = true, skipGuide: Bool = true) {
        app.terminate()
        // הווים נקראים באפליקציה רק בתוך #if DEBUG
        app.launchEnvironment = ["UITEST_API": api ?? dead]
        if reset { app.launchEnvironment["UITEST_RESET"] = "1" }
        app.launchArguments = ["-AppleLanguages", "(he)", "-AppleLocale", "he_IL"]
        if skipGuide { app.launchArguments += ["-seenGuide", "YES"] }
        app.launch()
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    // טקסט עם ערך משתנה מקבל תווי כיווניות בלתי נראים (U+2068), ולכן מתעלמים מתווי Cf
    private func like(_ part: String) -> NSPredicate {
        let p = part.map { NSRegularExpression.escapedPattern(for: String($0)) }.joined(separator: "\\p{Cf}*")
        return NSPredicate(format: "label MATCHES %@", "(?s).*\(p).*")
    }

    private func text(_ part: String) -> XCUIElement {
        app.staticTexts.matching(like(part)).firstMatch
    }

    private func button(_ part: String) -> XCUIElement {
        app.buttons.matching(like(part)).firstMatch
    }

    private func has(_ part: String, _ wait: TimeInterval = 20) -> Bool { text(part).waitForExistence(timeout: wait) }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        _ = element.waitForExistence(timeout: 15)
        for _ in 0..<10 where !(element.exists && element.isHittable) { app.swipeUp() }
        XCTAssertTrue(element.exists, "missing \(element)", file: file, line: line)
        element.tap()
    }

    private func back() { app.navigationBars.buttons.element(boundBy: 0).tap() }

    private var playButton: XCUIElement { app.buttons["להשמיע"] }
    private var pauseButton: XCUIElement { app.buttons["להשהות"] }
    private var advanced: XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "0:(0[1-9]|[1-5][0-9]) / .*|[1-9]:[0-5][0-9] / .*")).firstMatch
    }

    private func lightsOffAndBack() {
        tap(button("לכבות את האור"))
        XCTAssertTrue(button("נוגעים במסך כדי לחזור").waitForExistence(timeout: 20), "night screen did not open")
        shot("night")
        button("נוגעים במסך כדי לחזור").tap()
        XCTAssertTrue(button("נוגעים במסך כדי לחזור").waitForNonExistence(timeout: 5))
    }

    func testFirstRunGuideShownOnce() {
        launch(skipGuide: false)
        XCTAssertTrue(has("רכבת של סיפור"))
        tap(app.buttons["הלאה"])
        XCTAssertTrue(has("וגם להקריא"))
        tap(app.buttons["הלאה"])
        tap(app.buttons["עולים לרכבת"])
        XCTAssertTrue(has("תחנות בדרך"))
        launch(reset: false, skipGuide: false)
        XCTAssertTrue(has("תחנות בדרך"))
        XCTAssertFalse(app.buttons["דלג"].waitForExistence(timeout: 2), "guide shown again")
        tap(app.buttons["הדרכה"])
        XCTAssertTrue(app.buttons["דלג"].waitForExistence(timeout: 5))
    }

    func testStoryFontSizeAndLightsOff() {
        launch()
        shot("1-home")
        tap(button("סיפורים לכל לילה"))
        tap(button("הדוב שלא הצליח להירדם"))
        let paragraph = text("בקצה היער")
        XCTAssertTrue(paragraph.waitForExistence(timeout: 10))
        let before = paragraph.frame.height
        for _ in 0..<3 { tap(app.buttons["להגדיל אות"]) }
        XCTAssertGreaterThan(paragraph.frame.height, before, "font did not grow")
        shot("2-story")
        let bigger = paragraph.frame.height
        launch(reset: false)
        tap(button("סיפורים לכל לילה"))
        tap(button("הדוב שלא הצליח להירדם"))
        XCTAssertTrue(paragraph.waitForExistence(timeout: 10))
        XCTAssertEqual(paragraph.frame.height, bigger, accuracy: 2, "font size not remembered")
        lightsOffAndBack()
        XCTAssertTrue(paragraph.exists)
    }

    func testTonightStory() {
        launch()
        tap(button("להקריא הלילה"))
        XCTAssertTrue(app.buttons["להגדיל אות"].waitForExistence(timeout: 10))
    }

    func testShemaNusachIsRemembered() {
        launch()
        tap(button("קריאת שמע על המיטה"))
        let eastern = text("אם נשאר ער עד אחר חצות")
        XCTAssertTrue(app.buttons["עדות המזרח"].waitForExistence(timeout: 10))
        XCTAssertFalse(eastern.exists)
        tap(app.buttons["עדות המזרח"])
        XCTAssertTrue(eastern.waitForExistence(timeout: 5))
        launch(reset: false)
        tap(button("קריאת שמע על המיטה"))
        XCTAssertTrue(eastern.waitForExistence(timeout: 10), "nusach not remembered")
        XCTAssertTrue(app.buttons["עדות המזרח"].isSelected)
        lightsOffAndBack()
    }

    /// הפרקים הארוזים מתנגנים בלי רשת, וממשיכים גם כשמכבים את האור
    func testBundledEpisodePlaysOffline() {
        launch()
        tap(button("להפעיל את הפרק של הערב"))
        XCTAssertTrue(playButton.waitForExistence(timeout: 15))
        tap(playButton)
        XCTAssertTrue(pauseButton.waitForExistence(timeout: 5))
        XCTAssertTrue(advanced.waitForExistence(timeout: 20), "audio clock does not move")
        shot("3-playing")
        lightsOffAndBack()
        XCTAssertTrue(pauseButton.waitForExistence(timeout: 5), "stopped after lights off")
        tap(pauseButton)
        XCTAssertTrue(playButton.waitForExistence(timeout: 5))
        tap(app.buttons["מההתחלה"])
        XCTAssertTrue(has("0:00 / "))
        back()
        XCTAssertTrue(has("תחנות בדרך"))
    }

    func testNewWeekIsDownloadedAndKeptOffline() {
        launch(api: mock)
        XCTAssertTrue(has("רכבת פרשת בדיקה", 30), "new week not shown")
        shot("4-newweek")
        XCTAssertTrue(button("נעול").exists)
        XCTAssertFalse(button("פרק 2,").isEnabled, "locked episode can be opened")
        tap(button("להפעיל את הפרק של הערב"))
        XCTAssertTrue(playButton.waitForExistence(timeout: 20))
        XCTAssertTrue(text("פסקת בדיקה 1").exists)

        launch(reset: false)
        XCTAssertTrue(has("רכבת פרשת בדיקה"), "week lost offline")
        tap(button("להפעיל את הפרק של הערב"))
        XCTAssertTrue(playButton.waitForExistence(timeout: 15), "downloaded audio not available offline")
        tap(playButton)
        XCTAssertTrue(pauseButton.waitForExistence(timeout: 5))
        XCTAssertTrue(playButton.waitForExistence(timeout: 20), "episode never finished")
        back()
        XCTAssertTrue(button("נשמע").waitForExistence(timeout: 5), "no star on the heard episode")
        launch(reset: false)
        XCTAssertTrue(button("נשמע").waitForExistence(timeout: 15), "star lost after relaunch")
    }

    func testEpisodeNotDownloadedShowsRetry() {
        launch(api: noAudio)
        XCTAssertTrue(has("רכבת פרשת בדיקה", 30))
        tap(button("להפעיל את הפרק של הערב"))
        XCTAssertTrue(has("הפרק עוד לא ירד לטלפון"))
        tap(app.buttons["לנסות שוב"])
        XCTAssertTrue(has("הפרק עוד לא ירד לטלפון"))
        XCTAssertFalse(playButton.exists)
    }
}
