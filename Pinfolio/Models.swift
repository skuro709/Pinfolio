import SwiftUI
import WidgetKit

enum NoteColor: String, Codable, CaseIterable {
    case yellow, pink, mint, blue, peach, lavender

    var fill: Color {
        switch self {
        case .yellow: return Color(red: 0.99, green: 0.92, blue: 0.62)
        case .pink: return Color(red: 0.98, green: 0.72, blue: 0.82)
        case .mint: return Color(red: 0.74, green: 0.92, blue: 0.78)
        case .blue: return Color(red: 0.72, green: 0.86, blue: 0.97)
        case .peach: return Color(red: 0.99, green: 0.82, blue: 0.66)
        case .lavender: return Color(red: 0.85, green: 0.80, blue: 0.97)
        }
    }

    var pin: Color {
        switch self {
        case .yellow: return Color(red: 0.85, green: 0.55, blue: 0.10)
        case .pink: return Color(red: 0.85, green: 0.20, blue: 0.35)
        case .mint: return Color(red: 0.10, green: 0.55, blue: 0.40)
        case .blue: return Color(red: 0.15, green: 0.40, blue: 0.80)
        case .peach: return Color(red: 0.90, green: 0.40, blue: 0.15)
        case .lavender: return Color(red: 0.45, green: 0.35, blue: 0.80)
        }
    }
}

struct TaskItem: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var details: String = ""
    var project: String = ""
    var day: Date
    var minutesOfDay: Int? = nil
    var color: NoteColor = .yellow
    var pinned: Bool = false
    var done: Bool = false
    var createdAt: Date = Date()

    var timeText: String? {
        guard let m = minutesOfDay else { return nil }
        return String(format: "%d:%02d", m / 60, m % 60)
    }
}

struct FocusSession: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var taskTitle: String
    var minutes: Int
    var finishedAt: Date
}

final class Store: ObservableObject {
    @Published var tasks: [TaskItem] = []
    @Published var sessions: [FocusSession] = []

    private var fileURL: URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent("pinfolio.json")
    }

    private struct Saved: Codable {
        var tasks: [TaskItem]
        var sessions: [FocusSession]
    }

    init() {
        if let data = try? Data(contentsOf: fileURL),
           let saved = try? JSONDecoder().decode(Saved.self, from: data) {
            tasks = saved.tasks
            sessions = saved.sessions
        } else {
            tasks = Store.seed()
        }
        save()
    }

    static let appGroupID = "group.com.skuro709.pinfolio"

    func save() {
        let saved = Saved(tasks: tasks, sessions: sessions)
        guard let data = try? JSONEncoder().encode(saved) else { return }
        try? data.write(to: fileURL, options: .atomic)
        // ウィジェット用に共有領域へも置く
        if let dir = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Store.appGroupID) {
            try? data.write(to: dir.appendingPathComponent("pinfolio.json"), options: .atomic)
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    func tasks(on day: Date) -> [TaskItem] {
        let cal = Calendar.current
        return tasks
            .filter { cal.isDate($0.day, inSameDayAs: day) }
            .sorted { ($0.minutesOfDay ?? 24 * 60, $0.createdAt) < ($1.minutesOfDay ?? 24 * 60, $1.createdAt) }
    }

    func upsert(_ task: TaskItem) {
        if let i = tasks.firstIndex(where: { $0.id == task.id }) {
            tasks[i] = task
        } else {
            tasks.append(task)
        }
        save()
    }

    func delete(_ task: TaskItem) {
        tasks.removeAll { $0.id == task.id }
        save()
    }

    func toggleDone(_ task: TaskItem) {
        guard let i = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        tasks[i].done.toggle()
        save()
    }

    func togglePinned(_ task: TaskItem) {
        guard let i = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        tasks[i].pinned.toggle()
        save()
    }

    var dataSizeText: String {
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: fileURL.path),
              let bytes = attrs[.size] as? Int else { return "0 KB" }
        if bytes < 1024 { return "1 KB未満" }
        return String(format: "%.1f KB", Double(bytes) / 1024.0)
    }

    func clearTasks() {
        tasks = []
        save()
    }

    func clearSessions() {
        sessions = []
        save()
    }

    func restoreSeed() {
        tasks = Store.seed()
        save()
    }

    func addSession(taskTitle: String, minutes: Int) {
        sessions.insert(FocusSession(taskTitle: taskTitle, minutes: minutes, finishedAt: Date()), at: 0)
        if sessions.count > 50 { sessions = Array(sessions.prefix(50)) }
        save()
    }

    private static func seed() -> [TaskItem] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        func day(_ offset: Int) -> Date { cal.date(byAdding: .day, value: offset, to: today) ?? today }
        return [
            TaskItem(title: "朝のスケッチ", project: "Studio", day: day(0), minutesOfDay: 8 * 60 + 30, color: .mint, pinned: true, done: true),
            TaskItem(title: "v2を出す", details: "最終確認をしてから公開する", project: "Studio", day: day(0), minutesOfDay: 10 * 60, color: .pink, pinned: true),
            TaskItem(title: "チーム確認", project: "Studio", day: day(0), minutesOfDay: 13 * 60, color: .yellow),
            TaskItem(title: "包装レビュー", project: "Forma", day: day(0), minutesOfDay: 15 * 60 + 30, color: .blue),
            TaskItem(title: "写真撮影", details: "35mmレンズと予備フィルム", project: "Alpine", day: day(2), minutesOfDay: 9 * 60, color: .yellow, pinned: true),
            TaskItem(title: "休みの日", details: "湖の上の小道へ行く", project: "Personal", day: day(4), minutesOfDay: 9 * 60, color: .blue, pinned: true),
            TaskItem(title: "ロゴ確認", details: "2案を並べて比べる", project: "Forma", day: day(5), minutesOfDay: 13 * 60 + 30, color: .mint, pinned: true),
            TaskItem(title: "現地調査", project: "Studio", day: day(-3), minutesOfDay: 11 * 60, color: .blue, pinned: true, done: true),
            TaskItem(title: "原稿を送る", project: "Alpine", day: day(7), minutesOfDay: 12 * 60 + 30, color: .mint, pinned: true),
            TaskItem(title: "素材を書き出す", project: "Forma", day: day(9), minutesOfDay: 16 * 60 + 30, color: .peach),
            TaskItem(title: "Anaと昼食", project: "Personal", day: day(1), minutesOfDay: 12 * 60 + 30, color: .peach),
            TaskItem(title: "色校正を送る", project: "Forma", day: day(3), minutesOfDay: 17 * 60, color: .lavender)
        ]
    }
}

final class FocusEngine: ObservableObject {
    @Published var minutes: Int
    @Published var remaining: Int

    init() {
        let saved = UserDefaults.standard.integer(forKey: "defaultFocusMinutes")
        let initial = saved > 0 ? saved : 25
        minutes = initial
        remaining = initial * 60
    }
    @Published var running: Bool = false
    @Published var taskID: UUID? = nil

    var timeText: String {
        String(format: "%d:%02d", remaining / 60, remaining % 60)
    }

    var started: Bool { remaining != minutes * 60 }

    func setMinutes(_ value: Int) {
        guard !running else { return }
        minutes = min(60, max(1, value))
        remaining = minutes * 60
    }

    func startPause() {
        if remaining <= 0 { remaining = minutes * 60 }
        running.toggle()
    }

    func reset() {
        running = false
        remaining = minutes * 60
    }

    // 終了した瞬間だけtrueを返す
    func tick() -> Bool {
        guard running else { return false }
        if remaining > 0 { remaining -= 1 }
        if remaining <= 0 {
            running = false
            return true
        }
        return false
    }
}

extension Date {
    var dayStart: Date { Calendar.current.startOfDay(for: self) }

    func addingDays(_ n: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: n, to: self) ?? self
    }

    var monthStart: Date {
        let cal = Calendar.current
        let c = cal.dateComponents([.year, .month], from: self)
        return cal.date(from: c) ?? self
    }

    var mondayOfWeek: Date { weekStart(monday: true) }

    func weekStart(monday: Bool) -> Date {
        let cal = Calendar.current
        let weekday = cal.component(.weekday, from: self)
        let offset = monday ? (weekday + 5) % 7 : weekday - 1
        return dayStart.addingDays(-offset)
    }

    func text(_ format: String) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ja_JP")
        f.dateFormat = format
        return f.string(from: self)
    }

    var monthNameEN: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US")
        f.dateFormat = "MMMM"
        return f.string(from: self)
    }
}

enum Accent: String, CaseIterable {
    case orange, red, green, blue, purple, pink

    var label: String {
        switch self {
        case .orange: return "オレンジ"
        case .red: return "レッド"
        case .green: return "グリーン"
        case .blue: return "ブルー"
        case .purple: return "パープル"
        case .pink: return "ピンク"
        }
    }

    var rgb: (Double, Double, Double) {
        switch self {
        case .orange: return (0.94, 0.39, 0.14)
        case .red: return (0.89, 0.23, 0.18)
        case .green: return (0.16, 0.49, 0.36)
        case .blue: return (0.17, 0.42, 0.69)
        case .purple: return (0.48, 0.37, 0.65)
        case .pink: return (0.85, 0.31, 0.48)
        }
    }

    var color: Color {
        let c = rgb
        return Color(red: c.0, green: c.1, blue: c.2)
    }

    var dark: Color {
        let c = rgb
        return Color(red: c.0 * 0.80, green: c.1 * 0.80, blue: c.2 * 0.80)
    }

    static var current: Accent {
        Accent(rawValue: UserDefaults.standard.string(forKey: "accentName") ?? "") ?? .orange
    }
}

final class AppSettings: ObservableObject {
    @Published var accentName: String {
        didSet {
            UserDefaults.standard.set(accentName, forKey: "accentName")
            UserDefaults(suiteName: Store.appGroupID)?.set(accentName, forKey: "accentName")
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
    @Published var weekStartsMonday: Bool {
        didSet {
            UserDefaults.standard.set(weekStartsMonday, forKey: "weekStartsMonday")
            UserDefaults(suiteName: Store.appGroupID)?.set(weekStartsMonday, forKey: "weekStartsMonday")
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
    @Published var defaultFocusMinutes: Int {
        didSet { UserDefaults.standard.set(defaultFocusMinutes, forKey: "defaultFocusMinutes") }
    }
    @Published var haptics: Bool {
        didSet { UserDefaults.standard.set(haptics, forKey: "haptics") }
    }
    @Published var sound: Bool {
        didSet { UserDefaults.standard.set(sound, forKey: "sound") }
    }

    init() {
        let d = UserDefaults.standard
        accentName = d.string(forKey: "accentName") ?? Accent.orange.rawValue
        weekStartsMonday = d.object(forKey: "weekStartsMonday") as? Bool ?? true
        let minutes = d.integer(forKey: "defaultFocusMinutes")
        defaultFocusMinutes = minutes > 0 ? minutes : 25
        haptics = d.object(forKey: "haptics") as? Bool ?? true
        sound = d.object(forKey: "sound") as? Bool ?? false
    }
}
