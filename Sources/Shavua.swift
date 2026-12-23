// קריאת הדף hakelim.com/kodesh/sipurim/shavua/ – אותו מפענח לדף הארוז ולדף מהרשת (Foundation בלבד, נבדק ב-tests/)
import Foundation

struct Episode: Identifiable, Hashable, Sendable {
    let n: Int
    let title: String
    let audio: String        // "vayechi/perek1.mp3"
    let text: [String]
    var id: String { audio }
    var bundleName: String { audio.replacingOccurrences(of: "/", with: "-") }
}

struct Week: Identifiable, Hashable, Sendable {
    let start: String        // יום ראשון, yyyy-MM-dd
    let name: String
    let episodes: [Episode]
    var id: String { start }

    /// כמה פרקים פתוחים: כמו באתר, הראשון נפתח במוצ"ש מ-18:00 שעון ישראל
    func openCount(now: Date) -> Int {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Jerusalem")!
        let p = start.split(separator: "-").compactMap { Int($0) }
        guard p.count == 3, let first = cal.date(from: DateComponents(year: p[0], month: p[1], day: p[2])) else { return 0 }
        var n = (cal.dateComponents([.day], from: first, to: cal.startOfDay(for: now)).day ?? -99) + 1
        if n == 0 && cal.component(.hour, from: now) >= 18 { n = 1 }
        return max(0, min(n, episodes.count))
    }
}

enum Shavua {
    static func parse(_ html: String) -> [Week] {
        html.components(separatedBy: "class=\"sv-week\"").dropFirst().compactMap { block in
            guard let start = first(#"data-start="(\d{4}-\d{2}-\d{2})""#, block),
                  let name = first(#"data-name="([^"]+)""#, block) else { return nil }
            let eps: [Episode] = block.components(separatedBy: "class=\"sv-ep\"").dropFirst().compactMap { a in
                let art = a.components(separatedBy: "</article>")[0]
                guard let n = first(#"data-n="(\d+)""#, art).flatMap({ Int($0) }),
                      let title = first(#"<h2>[^<:]*:\s*([^<]+)</h2>"#, art),
                      let audio = first(#"src="/kodesh/sipurim/shavua/([a-z0-9-]+/perek\d+\.mp3)""#, art) else { return nil }
                let read = art.components(separatedBy: "</summary>").dropFirst().first?.components(separatedBy: "</details>")[0] ?? ""
                return Episode(n: n, title: decode(title), audio: audio, text: all(#"<p>(.*?)</p>"#, read).map(decode))
            }
            return eps.isEmpty ? nil : Week(start: start, name: decode(name), episodes: eps)
        }
        .sorted { $0.start < $1.start }
    }

    /// השבוע המוצג: האחרון שכבר נפתח, ואם אין – הראשון
    static func current(_ weeks: [Week], now: Date) -> Week? {
        weeks.last { $0.openCount(now: now) >= 1 } ?? weeks.first
    }

    private static func all(_ pattern: String, _ s: String) -> [String] {
        guard let re = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]) else { return [] }
        return re.matches(in: s, range: NSRange(s.startIndex..., in: s)).compactMap { m in
            Range(m.range(at: 1), in: s).map { String(s[$0]) }
        }
    }

    private static func first(_ pattern: String, _ s: String) -> String? { all(pattern, s).first }

    private static func decode(_ s: String) -> String {
        var out = s.replacingOccurrences(of: #"<[^>]+>"#, with: "", options: .regularExpression)
        for (k, v) in [("&quot;", "\""), ("&#x27;", "'"), ("&#39;", "'"), ("&lt;", "<"), ("&gt;", ">"), ("&nbsp;", " "), ("&amp;", "&")] {
            out = out.replacingOccurrences(of: k, with: v)
        }
        return out
    }
}
