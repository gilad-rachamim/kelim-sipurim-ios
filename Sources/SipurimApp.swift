import SwiftUI

// צבעי הרכבת: אדום קטר, חמאה, אדמה. במצב כהה – חום חם, בלי כחול שמעיר.
extension Color {
    private static func dyn(_ l: (Double, Double, Double), _ d: (Double, Double, Double)) -> Color {
        Color(uiColor: UIColor { t in
            let c = t.userInterfaceStyle == .dark ? d : l
            return UIColor(red: c.0, green: c.1, blue: c.2, alpha: 1)
        })
    }
    static let paper = dyn((0.99, 0.95, 0.87), (0.11, 0.08, 0.07))
    static let card = dyn((1.00, 0.99, 0.95), (0.18, 0.13, 0.11))
    static let ink = dyn((0.24, 0.13, 0.09), (0.97, 0.91, 0.82))
    static let soft = dyn((0.48, 0.34, 0.27), (0.76, 0.66, 0.56))
    static let engine = dyn((0.76, 0.19, 0.14), (0.95, 0.48, 0.38))   // לכיתוב ולסמלים
    static let loco = Color(red: 0.76, green: 0.19, blue: 0.14)       // למילוי, עם כיתוב לבן
    static let butter = Color(red: 1.00, green: 0.80, blue: 0.30)
    static let soil = Color(red: 0.24, green: 0.13, blue: 0.09)
}

@main
struct SipurimApp: App {
    @StateObject private var store = WeekStore()
    @StateObject private var player = Player()

    #if DEBUG
    init() {
        // בדיקות בלבד: מצב נקי
        if ProcessInfo.processInfo.environment["UITEST_RESET"] != nil {
            UserDefaults.standard.removePersistentDomain(forName: Bundle.main.bundleIdentifier!)
            let f = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("shavua")
            try? FileManager.default.removeItem(at: f)
        }
    }
    #endif

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(store)
                .environmentObject(player)
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: "he_IL"))
                .fontDesign(.rounded)
                .tint(.engine)
        }
    }
}
