import Foundation

/// הפרקים השבועיים: מה שארוז באפליקציה, ועליו מה שנמשך מהאתר. שבוע חדש מגיע בלי גרסה חדשה.
/// לא נשלח שום מידע מהמכשיר, רק בקשת קריאה לדף ולקבצי השמע ב-hakelim.com.
@MainActor final class WeekStore: ObservableObject {
    @Published private(set) var weeks: [Week] = []
    private let base: URL = {
        #if DEBUG
        if let api = ProcessInfo.processInfo.environment["UITEST_API"] { return URL(string: api)! }
        #endif
        return URL(string: "https://hakelim.com/kodesh/sipurim/shavua/")!
    }()
    private let session: URLSession = {
        let c = URLSessionConfiguration.ephemeral     // בלי עוגיות ובלי שמירת זהות
        c.timeoutIntervalForRequest = 20
        return URLSession(configuration: c)
    }()
    private let folder: URL = {
        let f = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("shavua", isDirectory: true)
        try? FileManager.default.createDirectory(at: f, withIntermediateDirectories: true)
        return f
    }()
    private var page: URL { folder.appendingPathComponent("index.html") }

    init() {
        var all: [String: Week] = [:]
        let bundled = Bundle.main.url(forResource: "shavua", withExtension: "html")
        for url in [bundled, page].compactMap({ $0 }) {
            if let html = try? String(contentsOf: url, encoding: .utf8) {
                for w in Shavua.parse(html) { all[w.start] = w }
            }
        }
        weeks = all.values.sorted { $0.start < $1.start }
    }

    func refresh() async {
        guard let (data, resp) = try? await session.data(from: base),
              (resp as? HTTPURLResponse)?.statusCode == 200,
              let html = String(data: data, encoding: .utf8) else { return }
        let fresh = Shavua.parse(html)
        guard !fresh.isEmpty else { return }
        // שומרים גם שבועות ישנים שכבר לא בדף
        var all = Dictionary(uniqueKeysWithValues: weeks.map { ($0.start, $0) })
        for w in fresh { all[w.start] = w }
        weeks = all.values.sorted { $0.start < $1.start }
        try? data.write(to: page)
        if let cur = Shavua.current(weeks, now: Date()) {
            for e in cur.episodes { _ = await audio(e) }     // כל השבוע נשמר לשמיעה בלי אינטרנט
        }
    }

    func localAudio(_ e: Episode) -> URL? {
        let saved = folder.appendingPathComponent(e.bundleName)
        if FileManager.default.fileExists(atPath: saved.path) { return saved }
        return Bundle.main.url(forResource: (e.bundleName as NSString).deletingPathExtension, withExtension: "mp3")
    }

    func audio(_ e: Episode) async -> URL? {
        if let url = localAudio(e) { return url }
        guard let (data, resp) = try? await session.data(from: base.appendingPathComponent(e.audio)),
              (resp as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        let saved = folder.appendingPathComponent(e.bundleName)
        do { try data.write(to: saved, options: .atomic) } catch { return nil }
        return saved
    }
}
