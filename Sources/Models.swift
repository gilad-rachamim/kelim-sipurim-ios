import Foundation

struct Story: Codable, Identifiable, Hashable {
    let id, title, about: String
    let text: [String]
    let takeaway, question, goodnight, sources: String
    var length: String {
        let m = Int((Double(text.joined(separator: " ").split(separator: " ").count) / 110).rounded())
        return m <= 1 ? "כדקה" : m == 2 ? "כשתי דקות" : "כ-\(m) דקות"
    }
}

struct Shelf: Codable, Identifiable, Hashable {
    let id, title: String
    let parasha: String?
    let stories: [Story]
}

enum Library {
    static let shelves: [Shelf] = {
        guard let url = Bundle.main.url(forResource: "stories", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([Shelf].self, from: data)) ?? []
    }()

    /// "הסיפור של הלילה": סיפור אחר בכל ערב מתוך הסיפורים לכל לילה
    static func tonight(_ now: Date = Date()) -> Story? {
        let pool = shelves.filter { $0.parasha == nil && $0.id != "chanuka" }.flatMap(\.stories)
        guard !pool.isEmpty else { return nil }
        let day = Calendar.current.ordinality(of: .day, in: .era, for: now) ?? 0
        return pool[day % pool.count]
    }

    static func shema(_ nusach: String) -> [(big: Bool, line: String)] {
        guard let url = Bundle.main.url(forResource: "shema-\(nusach)", withExtension: "txt"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return [] }
        return text.split(whereSeparator: \.isNewline).filter { $0.count > 2 }.map { (big: $0.hasPrefix("F|"), line: String($0.dropFirst(2))) }
    }
}
