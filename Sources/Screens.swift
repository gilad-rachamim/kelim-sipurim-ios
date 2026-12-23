import SwiftUI

/// טקסט להקראה: אותיות גדולות, וכפתור להגדלה
struct ReadingText: View {
    let paragraphs: [String]
    @AppStorage("fontSize") private var size = 22.0

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Button { size = max(18, size - 2) } label: { Text("א-").frame(width: 48, height: 44) }.accessibilityLabel("להקטין אות")
                Button { size = min(36, size + 2) } label: { Text("א+").frame(width: 48, height: 44) }.accessibilityLabel("להגדיל אות")
            }
            .font(.headline).buttonStyle(.bordered)
            ForEach(Array(paragraphs.enumerated()), id: \.offset) { _, p in
                Text(p).font(.system(size: size, design: .rounded)).lineSpacing(7).foregroundStyle(Color.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

struct LightsOffButton: View {
    @Binding var dark: Bool
    var body: some View {
        Button { dark = true } label: {
            Label("לכבות את האור", systemImage: "moon.zzz.fill").font(.title3.bold()).frame(maxWidth: .infinity).padding(.vertical, 15)
                .background(Color.soil, in: Capsule()).foregroundStyle(Color.butter)
        }
    }
}

struct NightView: View {
    let line: String
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 24) {
                Image(systemName: "moon.stars.fill").font(.system(size: 70)).foregroundStyle(Color.butter.opacity(0.6))
                Text(line.isEmpty ? "לילה טוב, וחלומות מתוקים" : line)
                    .font(.title2).multilineTextAlignment(.center).foregroundStyle(.white.opacity(0.6))
                Text("נוגעים במסך כדי לחזור").font(.footnote).foregroundStyle(.white.opacity(0.35))
            }
            .padding(32)
        }
        .onTapGesture { dismiss() }
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { dismiss() }
    }
}

struct StoryView: View {
    let story: Story
    @State private var dark = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(story.title).font(.largeTitle.bold()).foregroundStyle(Color.engine)
                ReadingText(paragraphs: story.text)
                if !story.question.isEmpty { box("שאלה לפני השינה", story.question, "bubble.left.and.bubble.right.fill") }
                if !story.takeaway.isEmpty { box("להורים", story.takeaway, "heart.fill") }
                LightsOffButton(dark: $dark)
                if !story.sources.isEmpty { Text("מקורות: " + story.sources).font(.footnote).foregroundStyle(Color.soft) }
            }
            .padding(20)
        }
        .background(Color.paper)
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: $dark) { NightView(line: story.goodnight) }
    }

    private func box(_ title: String, _ text: String, _ icon: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: icon).font(.headline).foregroundStyle(Color.engine)
            Text(text).foregroundStyle(Color.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 18))
    }
}

struct EpisodeView: View {
    let week: Week
    let episode: Episode
    @EnvironmentObject private var store: WeekStore
    @EnvironmentObject private var player: Player
    @AppStorage("heard") private var heardRaw = ""
    @State private var loading = true
    @State private var failed = false
    @State private var dark = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("פרשת \(week.name) · פרק \(episode.n) מתוך \(week.episodes.count)").font(.subheadline).foregroundStyle(Color.soft)
                Text(episode.title).font(.largeTitle.bold()).foregroundStyle(Color.engine)
                controls
                LightsOffButton(dark: $dark)
                ReadingText(paragraphs: episode.text)
            }
            .padding(20)
        }
        .background(Color.paper)
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: $dark) { NightView(line: "") }
        .task { await load() }
        .onDisappear { if !dark { player.stop() } }
    }

    private var mine: Bool { player.playing == episode }

    private var controls: some View {
        VStack(spacing: 10) {
            if failed {
                Text("הפרק עוד לא ירד לטלפון. מתחברים לאינטרנט ומנסים שוב.").foregroundStyle(Color.ink)
                Button("לנסות שוב") { Task { await load() } }.buttonStyle(.borderedProminent)
            } else if loading {
                ProgressView("מורידים את הפרק")
            } else {
                HStack(spacing: 30) {
                    Button { player.seek(player.time - 15) } label: { Image(systemName: "gobackward.15").font(.title) }
                        .accessibilityLabel("15 שניות אחורה")
                    Button { player.toggle() } label: {
                        Image(systemName: player.isPlaying ? "pause.fill" : "play.fill").font(.system(size: 44))
                            .frame(width: 110, height: 110).background(Color.loco, in: Circle()).foregroundStyle(.white)
                    }
                    .accessibilityLabel(player.isPlaying ? "להשהות" : "להשמיע")
                    Button { player.seek(0) } label: { Image(systemName: "arrow.counterclockwise").font(.title) }
                        .accessibilityLabel("מההתחלה")
                }
                .environment(\.layoutDirection, .leftToRight)
                ProgressView(value: mine ? min(player.time, player.duration) : 0, total: max(player.duration, 1))
                    .environment(\.layoutDirection, .leftToRight)
                Text(clock(player.time) + " / " + clock(player.duration)).font(.footnote.monospacedDigit()).foregroundStyle(Color.soft)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func clock(_ t: Double) -> String { String(format: "%d:%02d", Int(t) / 60, Int(t) % 60) }

    private func load() async {
        loading = true; failed = false
        guard let url = await store.audio(episode) else { loading = false; failed = true; return }
        player.load(episode, url: url, week: week.name)
        player.onFinish = { e in
            var set = heardRaw.split(separator: ",").map(String.init)
            if !set.contains(e.audio) { set.append(e.audio); heardRaw = set.joined(separator: ",") }
        }
        loading = false
    }
}

struct ShelfView: View {
    let shelf: Shelf
    var body: some View {
        List(shelf.stories) { s in
            NavigationLink(value: Route.story(s)) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(s.title).font(.headline).foregroundStyle(Color.ink)
                    Text("כ-\(s.minutes) דקות · \(s.about)").font(.caption).foregroundStyle(Color.soft).lineLimit(1)
                }
                .padding(.vertical, 6)
            }
            .listRowBackground(Color.card)
        }
        .scrollContentBackground(.hidden)
        .background(Color.paper)
        .navigationTitle(shelf.title)
    }
}

struct WeeksView: View {
    @EnvironmentObject private var store: WeekStore
    var body: some View {
        List(store.weeks.reversed().filter { $0.openCount(now: Date()) > 0 }) { w in
            Section("פרשת \(w.name)") {
                ForEach(w.episodes.prefix(w.openCount(now: Date()))) { e in
                    NavigationLink("פרק \(e.n): \(e.title)", value: Route.episode(w, e))
                }
            }
            .listRowBackground(Color.card)
        }
        .scrollContentBackground(.hidden)
        .background(Color.paper)
        .navigationTitle("הרכבות שלנו")
    }
}

struct ShemaView: View {
    @AppStorage("nusach") private var nusach = "ash"
    @State private var dark = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Picker("נוסח", selection: $nusach) {
                    Text("אשכנז").tag("ash")
                    Text("ספרד").tag("sef")
                    Text("עדות המזרח").tag("em")
                }
                .pickerStyle(.segmented)
                ForEach(Array(Library.shema(nusach).enumerated()), id: \.offset) { _, l in
                    Text(l.line)
                        .font(.system(size: l.big ? 25 : 16, design: .serif)).lineSpacing(9)
                        .foregroundStyle(l.big ? Color.ink : Color.soft)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                LightsOffButton(dark: $dark)
            }
            .padding(20)
        }
        .background(Color.paper)
        .navigationTitle("קריאת שמע")
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: $dark) { NightView(line: "") }
    }
}

struct GuideView: View {
    let done: () -> Void
    @State private var page = 0
    private let pages = [
        ("train.side.front.car", "רכבת של סיפור", "בכל ערב נפתח קרון חדש עם פרק מפרשת השבוע, להאזנה. ביום שישי הסיפור מושלם."),
        ("moon.stars.fill", "וגם להקריא", "עשרות סיפורים קצרים לפני השינה, ושאלה אחת לדבר עליה במיטה."),
        ("moon.zzz.fill", "ואז מכבים את האור", "המסך מחשיך והסיפור ממשיך להתנגן. בלי פרסומות, בלי הרשמה ובלי איסוף מידע."),
    ]

    var body: some View {
        VStack(spacing: 24) {
            HStack {
                Spacer()
                Button("דלג", action: done).padding()
            }
            TabView(selection: $page) {
                ForEach(pages.indices, id: \.self) { i in
                    VStack(spacing: 22) {
                        Image(systemName: pages[i].0).font(.system(size: 90)).foregroundStyle(Color.butter)
                        Text(pages[i].1).font(.largeTitle.bold())
                        Text(pages[i].2).font(.title3).multilineTextAlignment(.center)
                    }
                    .padding(30).tag(i)
                }
            }
            .tabViewStyle(.page)
            Button(page == pages.count - 1 ? "עולים לרכבת" : "הלאה") {
                if page == pages.count - 1 { done() } else { withAnimation { page += 1 } }
            }
            .font(.title3.bold()).frame(maxWidth: .infinity).padding(.vertical, 15)
            .background(Color.butter, in: Capsule()).foregroundStyle(Color.soil).padding(24)
        }
        .foregroundStyle(.white)
        .tint(.butter)
        .background(Color.soil.ignoresSafeArea())
    }
}
