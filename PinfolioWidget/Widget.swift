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

    static var sample: [WidgetTask] {
        let today = Calendar.current.startOfDay(for: Date())
        return [
            WidgetTask(id: UUID(), title: "v2を出す", details: "", project: "Studio",
                       day: today, minutesOfDay: 600, color: "pink", pinned: true, done: false),
            WidgetTask(id: UUID(), title: "チーム確認", details: "", project: "Studio",
                       day: today, minutesOfDay: 780, color: "yellow", pinned: false, done: false),
            WidgetTask(id: UUID(), title: "包装レビュー", details: "", project: "Forma",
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
        let entries = [
            Entry(date: now, tasks: tasks),
            Entry(date: midnight, tasks: tasks)
        ]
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
