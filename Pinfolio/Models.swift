import SwiftUI
import WidgetKit
import UserNotifications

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
            TaskItem(title: "買い物", details: "牛乳、卵、野菜", project: "生活", day: day(0), minutesOfDay: 10 * 60, color: .mint, pinned: true),
            TaskItem(title: "友達と昼食", project: "約束", day: day(0), minutesOfDay: 12 * 60 + 30, color: .pink, pinned: true),
            TaskItem(title: "洗濯", project: "生活", day: day(0), minutesOfDay: 15 * 60, color: .yellow),
            TaskItem(title: "部屋の片付け", project: "生活", day: day(0), minutesOfDay: 17 * 60, color: .blue),
            TaskItem(title: "歯医者", details: "保険証を持っていく", project: "健康", day: day(2), minutesOfDay: 9 * 60 + 30, color: .yellow, pinned: true),
            TaskItem(title: "散歩", details: "川沿いの道を歩く", project: "休日", day: day(4), minutesOfDay: 9 * 60, color: .blue, pinned: true),
            TaskItem(title: "映画を見る", project: "休日", day: day(5), minutesOfDay: 14 * 60, color: .mint, pinned: true),
            TaskItem(title: "支払い", project: "生活", day: day(-3), minutesOfDay: 11 * 60, color: .blue, pinned: true, done: true),
            TaskItem(title: "誕生日プレゼントを買う", project: "約束", day: day(7), minutesOfDay: 12 * 60 + 30, color: .mint, pinned: true),
            TaskItem(title: "本を返す", project: "生活", day: day(9), minutesOfDay: 16 * 60 + 30, color: .peach),
            TaskItem(title: "朝のストレッチ", project: "健康", day: day(1), minutesOfDay: 7 * 60 + 30, color: .peach, done: true),
            TaskItem(title: "会議", project: "仕事", day: day(3), minutesOfDay: 13 * 60, color: .lavender)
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

    private var endDate: Date? = nil
    private static let noticeID = "pinfolio-focus-finished"

    var timeText: String {
        String(format: "%d:%02d", remaining / 60, remaining % 60)
    }

    var started: Bool { remaining != minutes * 60 }

    func setMinutes(_ value: Int) {
        guard !running else { return }
        minutes = min(60, max(1, value))
        remaining = minutes * 60
        shareState()
    }

    // タイマーウィジェット用に状態を共有する
    func shareState() {
        let shared = UserDefaults(suiteName: Store.appGroupID)
        shared?.set(minutes, forKey: "focusMinutes")
        shared?.set(remaining, forKey: "focusRemaining")
        shared?.set(running, forKey: "focusRunning")
        if let end = endDate {
            shared?.set(end.timeIntervalSince1970, forKey: "focusEndAt")
        } else {
            shared?.removeObject(forKey: "focusEndAt")
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    func startPause() {
        if running {
            if let end = endDate {
                remaining = max(0, Int(ceil(end.timeIntervalSinceNow)))
            }
            endDate = nil
            running = false
            cancelNotice()
            shareState()
        } else {
            if remaining <= 0 { remaining = minutes * 60 }
            endDate = Date().addingTimeInterval(TimeInterval(remaining))
            running = true
            scheduleNotice(after: remaining)
            shareState()
        }
    }

    func reset() {
        running = false
        endDate = nil
        remaining = minutes * 60
        cancelNotice()
        shareState()
    }

    // 終了した瞬間だけtrueを返す。閉じている間も終了時刻から数える
    func tick() -> Bool {
        guard running, let end = endDate else { return false }
        remaining = max(0, Int(ceil(end.timeIntervalSinceNow)))
        if remaining <= 0 {
            running = false
            endDate = nil
            shareState()
            return true
        }
        return false
    }

    // アプリを閉じていても知らせる通知
    private func scheduleNotice(after seconds: Int) {
        cancelNotice()
        guard UserDefaults.standard.bool(forKey: "sound"), seconds > 0 else { return }
        let content = UNMutableNotificationContent()
        content.title = "集中が終わりました"
        content.body = "お疲れさまでした"
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: TimeInterval(seconds), repeats: false)
        let request = UNNotificationRequest(
            identifier: FocusEngine.noticeID, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    private func cancelNotice() {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [FocusEngine.noticeID])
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

// 日本の祝日
enum Holidays {
    static func name(for date: Date) -> String? {
        let cal = Calendar.current
        let day = cal.startOfDay(for: date)
        if let name = baseName(for: day) { return name }
        // 振替休日: 日曜の祝日の翌日以降の最初の平日
        var cursor = cal.date(byAdding: .day, value: -1, to: day) ?? day
        while baseName(for: cursor) != nil {
            if cal.component(.weekday, from: cursor) == 1 {
                return "振替休日"
            }
            cursor = cal.date(byAdding: .day, value: -1, to: cursor) ?? cursor
        }
        // 国民の休日: 前後が祝日の平日
        let prev = cal.date(byAdding: .day, value: -1, to: day) ?? day
        let next = cal.date(byAdding: .day, value: 1, to: day) ?? day
        if baseName(for: prev) != nil && baseName(for: next) != nil
            && cal.component(.weekday, from: day) != 1 {
            return "国民の休日"
        }
        return nil
    }

    private static func baseName(for date: Date) -> String? {
        let cal = Calendar.current
        let y = cal.component(.year, from: date)
        let m = cal.component(.month, from: date)
        let d = cal.component(.day, from: date)
        let weekday = cal.component(.weekday, from: date)
        let nth = (d - 1) / 7 + 1

        switch (m, d) {
        case (1, 1): return "元日"
        case (2, 11): return "建国記念の日"
        case (2, 23): return "天皇誕生日"
        case (4, 29): return "昭和の日"
        case (5, 3): return "憲法記念日"
        case (5, 4): return "みどりの日"
        case (5, 5): return "こどもの日"
        case (8, 11): return "山の日"
        case (11, 3): return "文化の日"
        case (11, 23): return "勤労感謝の日"
        default: break
        }
        if weekday == 2 {
            switch (m, nth) {
            case (1, 2): return "成人の日"
            case (7, 3): return "海の日"
            case (9, 3): return "敬老の日"
            case (10, 2): return "スポーツの日"
            default: break
            }
        }
        if m == 3 && d == equinoxDay(year: y, spring: true) { return "春分の日" }
        if m == 9 && d == equinoxDay(year: y, spring: false) { return "秋分の日" }
        return nil
    }

    private static func equinoxDay(year: Int, spring: Bool) -> Int {
        let base = spring ? 20.8431 : 23.2488
        let diff = Double(year - 1980)
        return Int(base + 0.242194 * diff - Double((year - 1980) / 4))
    }
}
