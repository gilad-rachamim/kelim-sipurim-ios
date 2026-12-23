import Foundation
func check(_ ok: Bool, _ what: String) { if !ok { print("FAIL:", what); exit(1) } }
for path in CommandLine.arguments.dropFirst() {
    let weeks = Shavua.parse(try! String(contentsOfFile: path, encoding: .utf8))
    check(weeks.count >= 2, "\(path): weeks \(weeks.count)")
    for w in weeks {
        check(w.episodes.count == 6, "\(w.start): \(w.episodes.count) episodes")
        for e in w.episodes { check(!e.title.isEmpty && e.text.count >= 3 && !e.text.joined().contains("&quot;"), "\(e.audio) text") }
    }
    print(path, weeks.map { "\($0.start) x\($0.episodes.count)" })
}
let w = Week(start: "2026-12-20", name: "x", episodes: (1...6).map { Episode(n: $0, title: "t", audio: "a/perek\($0).mp3", text: []) })
func at(_ s: String) -> Date { ISO8601DateFormatter().date(from: s)! }
check(w.openCount(now: at("2026-12-19T17:00:00+02:00")) == 0, "shabbat afternoon")
check(w.openCount(now: at("2026-12-19T18:30:00+02:00")) == 1, "motzei shabbat")
check(w.openCount(now: at("2026-12-23T23:30:00+02:00")) == 4, "wednesday")
check(w.openCount(now: at("2027-01-10T10:00:00+02:00")) == 6, "later")
print("OK")
