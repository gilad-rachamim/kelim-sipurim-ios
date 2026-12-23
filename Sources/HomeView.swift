import SwiftUI

enum Route: Hashable {
    case story(Story)
    case episode(Week, Episode)
    case shelf(Shelf)
    case shema
    case weeks
}

struct HomeView: View {
    @EnvironmentObject private var store: WeekStore
    @AppStorage("seenGuide") private var seenGuide = false
    @AppStorage("heard") private var heardRaw = ""
    @State private var path: [Route] = []
    @State private var shot = false
    @Environment(\.scenePhase) private var phase

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    if let week = Shavua.current(store.weeks, now: Date()) { train(week) }
                    if let s = Library.tonight() { tonight(s) }
                    shelves
                    Text("מיזם הכלים של גילעד רחמים · בחינם, בלי הגבלה, בלי הרשמה, בלי פרסומות")
                        .font(.footnote).foregroundStyle(Color.soft).frame(maxWidth: .infinity).multilineTextAlignment(.center)
                }
                .padding(16)
            }
            .background(Color.paper)
            .navigationTitle("סיפור לפני השינה")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { seenGuide = false } label: { Image(systemName: "questionmark.circle") }.accessibilityLabel("הדרכה")
                }
            }
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .story(let s): StoryView(story: s)
                case .episode(let w, let e): EpisodeView(week: w, episode: e)
                case .shelf(let s): ShelfView(shelf: s)
                case .shema: ShemaView()
                case .weeks: WeeksView()
                }
            }
        }
        .fullScreenCover(isPresented: Binding(get: { !seenGuide }, set: { seenGuide = !$0 })) {
            GuideView { seenGuide = true }.environment(\.layoutDirection, .rightToLeft).fontDesign(.rounded)
        }
        .task { await store.refresh() }
        .onChange(of: phase) { _, p in if p == .active { Task { await store.refresh() } } }
        .onAppear(perform: forScreenshot)
    }

    // לצילום האוטומטי בסימולטור בלבד
    private func forScreenshot() {
        guard !shot, let what = UserDefaults.standard.string(forKey: "shot") else { return }
        shot = true
        switch what {
        case "story": if let s = Library.tonight() { path = [.story(s)] }
        case "episode": if let w = Shavua.current(store.weeks, now: Date()) { path = [.episode(w, w.episodes[0])] }
        case "shema": path = [.shema]
        default: break
        }
    }

    // MARK: רכבת השבוע
    private func train(_ week: Week) -> some View {
        let open = week.openCount(now: Date())
        let heard = Set(heardRaw.split(separator: ",").map(String.init))
        return VStack(alignment: .leading, spacing: 12) {
            Text("רכבת פרשת \(week.name)").font(.title2.bold()).foregroundStyle(Color.ink)
            Text(open == 0 ? "הקטר יוצא במוצאי שבת" : "סיפור בהמשכים: קרון חדש בכל ערב")
                .font(.subheadline).foregroundStyle(Color.soft)
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .bottom, spacing: 6) {
                        Locomotive()
                        ForEach(week.episodes) { e in
                            NavigationLink(value: Route.episode(week, e)) {
                                Wagon(episode: e, isOpen: e.n <= open, isToday: e.n == open, heard: heard.contains(e.audio))
                            }
                            .disabled(e.n > open)
                            .id(e.n)
                        }
                    }
                    .padding(.horizontal, 4)
                }
                .task {
                    // אחרי הפריסה, אחרת הגלילה לא נתפסת
                    guard open > 2, UserDefaults.standard.string(forKey: "shot") != "noscroll" else { return }
                    try? await Task.sleep(for: .milliseconds(300))
                    proxy.scrollTo(open, anchor: .center)
                }
            }
            Rectangle().fill(Color.soft.opacity(0.5)).frame(height: 4).clipShape(Capsule())
            if open > 0, let e = week.episodes.first(where: { $0.n == open }) {
                NavigationLink(value: Route.episode(week, e)) {
                    Label("להפעיל את הפרק של הערב", systemImage: "play.fill")
                        .font(.title3.bold()).frame(maxWidth: .infinity).padding(.vertical, 15)
                        .background(Color.loco, in: Capsule()).foregroundStyle(.white)
                }
            }
            if store.weeks.filter({ $0.openCount(now: Date()) > 0 }).count > 1 {
                NavigationLink(value: Route.weeks) { Text("רכבות משבועות קודמים").font(.subheadline.bold()) }
            }
        }
    }

    private func tonight(_ s: Story) -> some View {
        NavigationLink(value: Route.story(s)) {
            HStack(spacing: 14) {
                Image(systemName: "moon.stars.fill").font(.system(size: 34)).foregroundStyle(Color.butter)
                VStack(alignment: .leading, spacing: 4) {
                    Text("להקריא הלילה").font(.caption.bold()).opacity(0.85)
                    Text(s.title).font(.title3.bold()).multilineTextAlignment(.leading)
                    Text("\(s.length) · \(s.about)").font(.caption).opacity(0.85).lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(18).foregroundStyle(.white)
            .background(Color.soil, in: RoundedRectangle(cornerRadius: 24))
        }
    }

    private var shelves: some View {
        let current = Shavua.current(store.weeks, now: Date())?.name
        let sorted = Library.shelves.sorted { ($0.parasha == current ? 0 : 1) < ($1.parasha == current ? 0 : 1) }
        return VStack(alignment: .leading, spacing: 10) {
            Text("תחנות בדרך").font(.title2.bold()).foregroundStyle(Color.ink)
            NavigationLink(value: Route.shema) { row("קריאת שמע על המיטה", "לפני שעוצמים עיניים", "bed.double.fill") }
            ForEach(sorted) { sh in
                NavigationLink(value: Route.shelf(sh)) {
                    row(sh.title, "\(sh.stories.count) סיפורים" + (sh.parasha == current ? " · השבוע" : ""),
                        sh.parasha != nil ? "book.fill" : sh.id == "chanuka" ? "flame.fill" : "star.fill")
                }
            }
        }
    }

    private func row(_ title: String, _ sub: String, _ icon: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.title3).frame(width: 44, height: 44)
                .background(Color.butter, in: Circle()).foregroundStyle(Color.soil)
            VStack(alignment: .leading) {
                Text(title).font(.headline).foregroundStyle(Color.ink)
                Text(sub).font(.subheadline).foregroundStyle(Color.soft)
            }
            Spacer()
            Image(systemName: "chevron.forward").foregroundStyle(Color.soft)
        }
        .padding(12)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 18))
    }
}

/// קטר מצויר, האף ימינה (ראש הרכבת בעברית)
struct Locomotive: View {
    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .bottomLeading) {
                RoundedRectangle(cornerRadius: 10).fill(Color.loco).frame(width: 40, height: 80)
                RoundedRectangle(cornerRadius: 5).fill(Color.soil).frame(width: 48, height: 12).offset(x: -4, y: -74)
                RoundedRectangle(cornerRadius: 6).fill(Color.butter).frame(width: 24, height: 24).offset(x: 8, y: -44)
                UnevenRoundedRectangle(bottomTrailingRadius: 8, topTrailingRadius: 22).fill(Color.loco).frame(width: 48, height: 44).offset(x: 36)
                RoundedRectangle(cornerRadius: 3).fill(Color.soil).frame(width: 16, height: 26).offset(x: 56, y: -42)
                RoundedRectangle(cornerRadius: 4).fill(Color.soil).frame(width: 24, height: 8).offset(x: 52, y: -66)
                Circle().fill(Color.butter).frame(width: 12, height: 12).offset(x: 74, y: -18)
            }
            .frame(width: 90, height: 100, alignment: .bottomLeading)
            .environment(\.layoutDirection, .leftToRight)
            Wheels()
        }
        .accessibilityHidden(true)
    }
}

struct Wheels: View {
    var body: some View {
        HStack(spacing: 22) {
            ForEach(0..<2, id: \.self) { _ in
                Circle().fill(Color.soil).frame(width: 20, height: 20).overlay(Circle().fill(Color.butter).frame(width: 7, height: 7))
            }
        }
        .padding(.top, -6)
    }
}

/// קרון אחד = ערב אחד. פתוח מאיר בחלון, סגור חשוך, מה שנשמע מקבל כוכב.
struct Wagon: View {
    let episode: Episode
    let isOpen, isToday, heard: Bool
    private let days = ["ראשון", "שני", "שלישי", "רביעי", "חמישי", "שישי"]

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 6) {
                Text(days[min(max(episode.n - 1, 0), 5)]).font(.caption.bold())
                RoundedRectangle(cornerRadius: 8)
                    .fill(isOpen ? Color.butter : Color.soil.opacity(0.55))
                    .frame(height: 40)
                    .overlay(Image(systemName: isOpen ? (heard ? "star.fill" : "play.fill") : "lock.fill")
                        .foregroundStyle(isOpen ? Color.soil : .white))
                Text(isOpen ? episode.title : "בקרוב").font(.caption2).lineLimit(2, reservesSpace: true).multilineTextAlignment(.center)
            }
            .padding(8)
            .frame(width: 92)
            .foregroundStyle(isOpen ? .white : Color.ink)
            .background(isOpen ? Color.loco : Color.card, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(isToday ? Color.butter : .clear, lineWidth: 4))
            Wheels()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("פרק \(episode.n), יום \(days[min(max(episode.n - 1, 0), 5)])" + (isOpen ? ", \(episode.title)" + (heard ? ", נשמע" : "") : ", נעול"))
    }
}
