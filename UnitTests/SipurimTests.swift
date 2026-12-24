import XCTest
@testable import Sipurim

final class SipurimTests: XCTestCase {
    func testStoreRequirements() {
        let info = Bundle.main.infoDictionary ?? [:]
        XCTAssertFalse((info["CFBundleDisplayName"] as? String ?? "").isEmpty)
        // אפל דוחה העלאה בלי ארבעת הכיוונים
        XCTAssertEqual((info["UISupportedInterfaceOrientations"] as? [String])?.count, 4)
        XCTAssertEqual(info["UIBackgroundModes"] as? [String], ["audio"])
    }

    func testStories() {
        XCTAssertFalse(Library.shelves.isEmpty)
        let all = Library.shelves.flatMap(\.stories)
        XCTAssertEqual(Set(all.map(\.id)).count, all.count, "duplicate story id")
        for s in all { XCTAssertFalse(s.title.isEmpty || s.text.isEmpty, s.id) }
        XCTAssertNotNil(Library.tonight())
        for nusach in ["ash", "sef", "em"] { XCTAssertGreaterThan(Library.shema(nusach).count, 10, nusach) }
    }

    func testBundledWeeksHaveTheirAudio() throws {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "shavua", withExtension: "html"))
        let weeks = Shavua.parse(try String(contentsOf: url, encoding: .utf8))
        XCTAssertGreaterThanOrEqual(weeks.count, 2)
        for w in weeks {
            XCTAssertEqual(w.episodes.count, 6, w.start)
            for e in w.episodes {
                XCTAssertFalse(e.title.isEmpty || e.text.isEmpty, e.audio)
                XCTAssertNotNil(Bundle.main.url(forResource: (e.bundleName as NSString).deletingPathExtension, withExtension: "mp3"), e.audio)
            }
        }
    }

    func testEpisodesOpenEveryEvening() {
        let w = Week(start: "2026-12-20", name: "x", episodes: (1...6).map { Episode(n: $0, title: "t", audio: "a/perek\($0).mp3", text: []) })
        func at(_ s: String) -> Date { ISO8601DateFormatter().date(from: s)! }
        XCTAssertEqual(w.openCount(now: at("2026-12-19T17:00:00+02:00")), 0)
        XCTAssertEqual(w.openCount(now: at("2026-12-19T18:30:00+02:00")), 1)
        XCTAssertEqual(w.openCount(now: at("2026-12-23T23:30:00+02:00")), 4)
        XCTAssertEqual(w.openCount(now: at("2027-01-10T10:00:00+02:00")), 6)
    }
}
