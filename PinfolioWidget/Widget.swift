import SwiftUI
import WidgetKit

let appGroupID = "group.com.skuro709.pinfolio"

struct WidgetTask: Codable, Identifiable {
    var id: UUID
    var title: String
    var details: String
    var project: String
    var day: Date
    var minutesOfDay: Int?
    var color: String
    var pinned: Bool
    var done: Bool

    var timeText: String? {
        guard let m = minutesOfDay else { return nil }
        return String(format: "%d:%02d", m / 60, m % 60)
    }

    var noteColor: Color {
        switch color {
        case "pink": return Color(red: 0.98, green: 0.72, blue: 0.82)
        case "mint": return Color(red: 0.74, green: 0.92, blue: 0.78)
        case "blue": return Color(red: 0.72, green: 0.86, blue: 0.97)
        case "peach": return Color(red: 0.99, green: 0.82, blue: 0.66)
        case "lavender": return Color(red: 0.85, green: 0.80, blue: 0.97)
        default: return Color(red: 0.99, green: 0.92, blue: 0.62)
        }
    }

    var pinColor: Color {
        switch color {
        case "pink": return Color(red: 0.85, green: 0.20, blue: 0.35)
        case "mint": return Color(red: 0.10, green: 0.55, blue: 0.40)
        case "blue": return Color(red: 0.15, green: 0.40, blue: 0.80)
        case "peach": return Color(red: 0.90, green: 0.40, blue: 0.15)
        case "lavender": return Color(red: 0.45, green: 0.35, blue: 0.80)
        default: return Color(red: 0.85, green: 0.55, blue: 0.10)
        }
    }
}

struct SavedData: Codable {
    var tasks: [WidgetTask]
}

enum Shared {
    static var accent: Color {
        let name = UserDefaults(suiteName: appGroupID)?.string(forKey: "accentName") ?? "orange"
        switch name {
        case "red": return Color(red: 0.89, green: 0.23, blue: 0.18)
        case "green": return Color(red: 0.16, green: 0.49, blue: 0.36)
        case "blue": return Color(red: 0.17, green: 0.42, blue: 0.69)
        case "purple": return Color(red: 0.48, green: 0.37, blue: 0.65)
        case "pink": return Color(red: 0.85, green: 0.31, blue: 0.48)
        default: return Color(red: 0.94, green: 0.39, blue: 0.14)
        }
    }

    static var weekStartsMonday: Bool {
        UserDefaults(suiteName: appGroupID)?.object(forKey: "weekStartsMonday") as? Bool ?? true
    }

    static func loadTasks() -> [WidgetTask] {
        guard let dir = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) else {
            return []
        }
        let url = dir.appendingPathComponent("pinfolio.json")
        guard let data = try? Data(contentsOf: url),
              let saved = try? JSONDecoder().decode(SavedData.self, from: data) else {
            return []
        }
        return saved.tasks
    }

    static var focusMinutes: Int {
        let v = UserDefaults(suiteName: appGroupID)?.integer(forKey: "focusMinutes") ?? 0
        return v > 0 ? v : 25
    }

    static var focusRunning: Bool {
        UserDefaults(suiteName: appGroupID)?.bool(forKey: "focusRunning") ?? false
    }

    static func focusRemaining(at date: Date) -> Int {
        let shared = UserDefaults(suiteName: appGroupID)
        if focusRunning, let end = shared?.object(forKey: "focusEndAt") as? Double {
            return max(0, Int(ceil(end - date.timeIntervalSince1970)))
        }
        let v = shared?.integer(forKey: "focusRemaining") ?? 0
        return v > 0 ? v : focusMinutes * 60
    }

    static var sample: [WidgetTask] {
        let today = Calendar.current.startOfDay(for: Date())
        return [
            WidgetTask(id: UUID(), title: "買い物", details: "", project: "生活",
                       day: today, minutesOfDay: 600, color: "pink", pinned: true, done: false),
            WidgetTask(id: UUID(), title: "友達と昼食", details: "", project: "約束",
                       day: today, minutesOfDay: 780, color: "yellow", pinned: false, done: false),
            WidgetTask(id: UUID(), title: "洗濯", details: "", project: "生活",
                       day: today, minutesOfDay: 930, color: "blue", pinned: false, done: true)
        ]
    }
}

struct Entry: TimelineEntry {
    var date: Date
    var tasks: [WidgetTask]
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry {
        Entry(date: Date(), tasks: Shared.sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        let tasks = Shared.loadTasks()
        completion(Entry(date: Date(), tasks: tasks.isEmpty && context.isPreview ? Shared.sample : tasks))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        let now = Date()
        let cal = Calendar.current
        let midnight = cal.startOfDay(for: now).addingTimeInterval(24 * 60 * 60)
        let tasks = Shared.loadTasks()
        var entries = [Entry(date: now, tasks: tasks)]
        if Shared.focusRunning {
            // タイマーの残り時間を1分ごとに進める
            for i in 1...60 {
                entries.append(Entry(date: now.addingTimeInterval(Double(i * 60)), tasks: tasks))
            }
        }
        entries.append(Entry(date: midnight, tasks: tasks))
        completion(Timeline(entries: entries, policy: .after(midnight.addingTimeInterval(3600))))
    }
}

extension Date {
    func text(_ format: String) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ja_JP")
        f.dateFormat = format
        return f.string(from: self)
    }
}

enum WTheme {
    static let paper = Color(red: 1.00, green: 0.99, blue: 0.95)
    static let ink = Color(red: 0.13, green: 0.19, blue: 0.23)
    static let muted = Color(red: 0.45, green: 0.48, blue: 0.47)
    static let line = Color(red: 0.85, green: 0.82, blue: 0.74)
    static let green = Color(red: 0.12, green: 0.30, blue: 0.23)
}

func tasks(on day: Date, from tasks: [WidgetTask]) -> [WidgetTask] {
    let cal = Calendar.current
    return tasks
        .filter { cal.isDate($0.day, inSameDayAs: day) }
        .sorted { ($0.minutesOfDay ?? 24 * 60) < ($1.minutesOfDay ?? 24 * 60) }
}

enum WHolidays {
    static func isHoliday(_ date: Date) -> Bool {
        let cal = Calendar.current
        let day = cal.startOfDay(for: date)
        if base(day) { return true }
        var cursor = cal.date(byAdding: .day, value: -1, to: day) ?? day
        while base(cursor) {
            if cal.component(.weekday, from: cursor) == 1 { return true }
            cursor = cal.date(byAdding: .day, value: -1, to: cursor) ?? cursor
        }
        let prev = cal.date(byAdding: .day, value: -1, to: day) ?? day
        let next = cal.date(byAdding: .day, value: 1, to: day) ?? day
        return base(prev) && base(next) && cal.component(.weekday, from: day) != 1
    }

    private static func base(_ date: Date) -> Bool {
        let cal = Calendar.current
        let y = cal.component(.year, from: date)
        let m = cal.component(.month, from: date)
        let d = cal.component(.day, from: date)
        let weekday = cal.component(.weekday, from: date)
        let nth = (d - 1) / 7 + 1
        let fixed: [(Int, Int)] = [(1,1),(2,11),(2,23),(4,29),(5,3),(5,4),(5,5),
                                   (8,11),(11,3),(11,23)]
        if fixed.contains(where: { $0.0 == m && $0.1 == d }) { return true }
        if weekday == 2 && [(1,2),(7,3),(9,3),(10,2)].contains(where: { $0.0 == m && $0.1 == nth }) {
            return true
        }
        func equinox(spring: Bool) -> Int {
            let b = spring ? 20.8431 : 23.2488
            return Int(b + 0.242194 * Double(y - 1980) - Double((y - 1980) / 4))
        }
        return (m == 3 && d == equinox(spring: true)) || (m == 9 && d == equinox(spring: false))
    }
}
