import SwiftUI
import WidgetKit

struct TodayView: View {
    var entry: Entry
    @Environment(\.widgetFamily) var family

    var body: some View {
        let todayTasks = tasks(on: entry.date, from: entry.tasks)
        let done = todayTasks.filter { $0.done }.count
        let limit = family == .systemLarge ? 7 : 3
        VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .top, spacing: 9) {
                Text("\(Calendar.current.component(.day, from: entry.date))")
                    .font(.system(size: 34, weight: .bold, design: .serif))
                    .foregroundColor(Shared.accent)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Today")
                        .font(.system(size: 15, weight: .bold, design: .serif))
                        .foregroundColor(WTheme.ink)
                    Text(entry.date.text("M月d日 EEEE"))
                        .font(.system(size: 11))
                        .foregroundColor(WTheme.muted)
                }
                Spacer()
                Image(systemName: "pin.fill")
                    .font(.system(size: 13))
                    .foregroundColor(Shared.accent)
                    .rotationEffect(.degrees(35))
            }

            if todayTasks.isEmpty {
                Spacer()
                Text(entry.tasks.isEmpty ? "アプリを開くと予定が表示されます" : "今日の予定はありません")
                    .font(.system(size: 12.5, weight: .medium, design: .rounded))
                    .foregroundColor(WTheme.muted)
                Spacer()
            } else {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(WTheme.line.opacity(0.8))
                        Capsule().fill(Shared.accent)
                            .frame(width: geo.size.width * CGFloat(done) / CGFloat(todayTasks.count))
                    }
                }
                .frame(height: 4)

                VStack(alignment: .leading, spacing: 6) {
                    ForEach(todayTasks.prefix(limit)) { task in
                        HStack(spacing: 8) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 4)
                                    .stroke(task.done ? WTheme.green : WTheme.muted.opacity(0.7), lineWidth: 1.3)
                                    .background(RoundedRectangle(cornerRadius: 4)
                                        .fill(task.done ? WTheme.green : Color.clear))
                                    .frame(width: 16, height: 16)
                                if task.done {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundColor(.white)
                                }
                            }
                            if let t = task.timeText {
                                Text(t)
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(WTheme.muted)
                                    .frame(width: 40, alignment: .leading)
                            }
                            Text(task.title)
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundColor(WTheme.ink)
                                .strikethrough(task.done)
                                .lineLimit(1)
                            Spacer(minLength: 0)
                            Circle().fill(task.pinColor).frame(width: 8, height: 8)
                        }
                    }
                    if todayTasks.count > limit {
                        Text("他 \(todayTasks.count - limit) 件")
                            .font(.system(size: 11))
                            .foregroundColor(WTheme.muted)
                    }
                }
                Spacer(minLength: 0)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(WTheme.paper)
    }
}

struct CalendarWidgetView: View {
    var entry: Entry
    @Environment(\.widgetFamily) var family

    var body: some View {
        let cal = Calendar.current
        let monthStart = cal.date(from: cal.dateComponents([.year, .month], from: entry.date)) ?? entry.date
        let weekday = cal.component(.weekday, from: monthStart)
        let offset = Shared.weekStartsMonday ? (weekday + 5) % 7 : weekday - 1
        let first = cal.date(byAdding: .day, value: -offset, to: monthStart) ?? monthStart
        let labels = Shared.weekStartsMonday
            ? ["月", "火", "水", "木", "金", "土", "日"]
            : ["日", "月", "火", "水", "木", "金", "土"]
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US")
        f.dateFormat = "MMMM"

        let large = family == .systemLarge
        return GeometryReader { geo in
            let headerH: CGFloat = large ? 30 : 20
            let weekdayH: CGFloat = large ? 14 : 11
            let rowH = max(14, (geo.size.height - headerH - weekdayH - 8) / 6)
            VStack(spacing: 2) {
                HStack(alignment: .lastTextBaseline, spacing: 7) {
                    Text(f.string(from: entry.date))
                        .font(.system(size: large ? 24 : 16, weight: .bold, design: .serif))
                        .foregroundColor(WTheme.ink)
                        .lineLimit(1)
                    Text(entry.date.text("yyyy"))
                        .font(.system(size: large ? 11 : 9.5, weight: .semibold, design: .monospaced))
                        .foregroundColor(WTheme.muted)
                    Spacer()
                    Circle().fill(Shared.accent).frame(width: large ? 13 : 10, height: large ? 13 : 10)
                }
                .frame(height: headerH)

                HStack(spacing: 0) {
                    ForEach(labels, id: \.self) { label in
                        Text(label)
                            .font(.system(size: large ? 9.5 : 8.5, weight: .bold))
                            .foregroundColor(label == "日" ? Shared.accent : WTheme.muted)
                            .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: weekdayH)

                ForEach(0..<6, id: \.self) { week in
                    HStack(spacing: 0) {
                        ForEach(0..<7, id: \.self) { dow in
                            let day = cal.date(byAdding: .day, value: week * 7 + dow, to: first) ?? first
                            dayCell(day: day, inMonth: cal.isDate(day, equalTo: entry.date, toGranularity: .month),
                                    height: rowH)
                        }
                    }
                    .frame(height: rowH)
                }
            }
            .padding(large ? 13 : 10)
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .background(WTheme.paper)
    }

    private func dayCell(day: Date, inMonth: Bool, height: CGFloat) -> some View {
        let dayTasks = tasks(on: day, from: entry.tasks)
        let isToday = Calendar.current.isDate(day, inSameDayAs: entry.date)
        let large = family == .systemLarge
        return VStack(spacing: 1) {
            ZStack {
                if isToday {
                    Circle().fill(Shared.accent)
                        .frame(width: large ? 23 : 16, height: large ? 23 : 16)
                }
                Text("\(Calendar.current.component(.day, from: day))")
                    .font(.system(size: large ? 12.5 : 9.5,
                                  weight: isToday ? .bold : .semibold, design: .rounded))
                    .foregroundColor(isToday ? .white
                        : (WHolidays.isHoliday(day) ? Color(red: 0.89, green: 0.23, blue: 0.18)
                           : (inMonth ? WTheme.ink : WTheme.muted.opacity(0.5))))
            }
            .frame(height: large ? 24 : 16)
            HStack(spacing: 2.5) {
                ForEach(dayTasks.prefix(3)) { task in
                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(task.noteColor)
                        .overlay(RoundedRectangle(cornerRadius: 1.5).stroke(task.pinColor.opacity(0.55), lineWidth: 0.7))
                        .frame(width: large ? 8 : 6, height: large ? 6 : 4)
                        .rotationEffect(.degrees(-4))
                }
            }
            .frame(height: large ? 7 : 4)
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .clipped()
    }
}

struct StickyWidgetView: View {
    var entry: Entry

    var body: some View {
        let upcoming = entry.tasks
            .filter { !$0.done && $0.day >= Calendar.current.startOfDay(for: entry.date) }
            .sorted { ($0.pinned ? 0 : 1, $0.day, $0.minutesOfDay ?? 24 * 60)
                    < ($1.pinned ? 0 : 1, $1.day, $1.minutesOfDay ?? 24 * 60) }
        ZStack {
            WTheme.paper
            if let task = upcoming.first {
                VStack(alignment: .leading, spacing: 5) {
                    HStack(alignment: .top) {
                        Text(task.title)
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundColor(WTheme.ink)
                            .lineLimit(3)
                        Spacer(minLength: 0)
                        if let t = task.timeText {
                            Text(t)
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundColor(WTheme.ink.opacity(0.55))
                        }
                    }
                    if !task.details.isEmpty {
                        Text(task.details)
                            .font(.system(size: 11.5, design: .rounded))
                            .foregroundColor(WTheme.ink.opacity(0.65))
                            .lineLimit(3)
                    }
                    Spacer(minLength: 0)
                    HStack {
                        if !task.project.isEmpty {
                            Text(task.project)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(WTheme.ink.opacity(0.55))
                        }
                        Spacer()
                        Text(task.day.text("M/d E"))
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(WTheme.ink.opacity(0.5))
                    }
                }
                .padding(13)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(task.noteColor)
                .rotationEffect(.degrees(-1.4))
                .shadow(color: .black.opacity(0.20), radius: 6, x: 0, y: 4)
                .padding(11)
                .overlay(alignment: .top) {
                    ZStack {
                        Circle().fill(task.pinColor)
                        Circle().fill(Color.white.opacity(0.55))
                            .frame(width: 5, height: 5)
                            .offset(x: -2.5, y: -2.5)
                    }
                    .frame(width: 14, height: 14)
                    .shadow(color: .black.opacity(0.3), radius: 2, x: 0, y: 2)
                    .offset(y: 5)
                }
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "pin.fill")
                        .font(.system(size: 20))
                        .foregroundColor(Shared.accent)
                        .rotationEffect(.degrees(35))
                    Text(entry.tasks.isEmpty ? "アプリを開くと\n付箋が表示されます" : "貼る付箋が\nありません")
                        .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                        .foregroundColor(WTheme.muted)
                        .multilineTextAlignment(.center)
                }
                .padding(12)
            }
        }
    }
}

struct TimerWidgetView: View {
    var entry: Entry

    var body: some View {
        let remaining = Shared.focusRemaining(at: entry.date)
        let total = max(1, Shared.focusMinutes * 60)
        let ratio = Double(remaining) / Double(total)
        VStack(spacing: 6) {
            ZStack {
                Circle().stroke(WTheme.line, lineWidth: 7)
                Circle()
                    .trim(from: 0, to: ratio)
                    .stroke(Shared.accent, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Capsule()
                    .fill(Shared.accent)
                    .frame(width: 3, height: 30)
                    .offset(y: -15)
                    .rotationEffect(.degrees(ratio * 360))
                Circle().fill(WTheme.ink).frame(width: 7, height: 7)
            }
            .frame(width: 84, height: 84)
            Text(String(format: "%d:%02d", remaining / 60, remaining % 60))
                .font(.system(size: 19, weight: .bold, design: .rounded))
                .foregroundColor(WTheme.ink)
                .monospacedDigit()
            Text(Shared.focusRunning ? "集中しています" : "集中タイマー")
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundColor(WTheme.muted)
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(WTheme.paper)
    }
}

struct WeekWidgetView: View {
    var entry: Entry

    var body: some View {
        let cal = Calendar.current
        let today = cal.startOfDay(for: entry.date)
        let weekday = cal.component(.weekday, from: today)
        let offset = Shared.weekStartsMonday ? (weekday + 5) % 7 : weekday - 1
        let first = cal.date(byAdding: .day, value: -offset, to: today) ?? today
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Text("今週の予定")
                    .font(.system(size: 13, weight: .bold, design: .serif))
                    .foregroundColor(WTheme.ink)
                Text("\(first.text("M/d")) – \(cal.date(byAdding: .day, value: 6, to: first)?.text("M/d") ?? "")")
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundColor(WTheme.muted)
                Spacer()
                Image(systemName: "pin.fill")
                    .font(.system(size: 11))
                    .foregroundColor(Shared.accent)
                    .rotationEffect(.degrees(35))
            }
            HStack(alignment: .top, spacing: 4) {
                ForEach(0..<7, id: \.self) { i in
                    let day = cal.date(byAdding: .day, value: i, to: first) ?? first
                    dayColumn(day: day, isToday: cal.isDate(day, inSameDayAs: today))
                }
            }
            .frame(maxHeight: .infinity)
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(WTheme.paper)
    }

    private func dayColumn(day: Date, isToday: Bool) -> some View {
        let dayTasks = tasks(on: day, from: entry.tasks)
        let holiday = WHolidays.isHoliday(day)
        return VStack(spacing: 3) {
            Text(day.text("E"))
                .font(.system(size: 9.5, weight: .bold))
                .foregroundColor(holiday ? Color(red: 0.89, green: 0.23, blue: 0.18) : WTheme.muted)
            ZStack {
                if isToday {
                    Circle().fill(Shared.accent).frame(width: 20, height: 20)
                }
                Text("\(Calendar.current.component(.day, from: day))")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(isToday ? .white
                        : (holiday ? Color(red: 0.89, green: 0.23, blue: 0.18) : WTheme.ink))
            }
            .frame(height: 20)
            ForEach(dayTasks.prefix(2)) { task in
                Text(task.title)
                    .font(.system(size: 8.5, weight: .semibold, design: .rounded))
                    .foregroundColor(WTheme.ink)
                    .strikethrough(task.done)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 3)
                    .padding(.vertical, 2)
                    .frame(maxWidth: .infinity)
                    .background(RoundedRectangle(cornerRadius: 4).fill(task.noteColor))
            }
            if dayTasks.count > 2 {
                Text("+\(dayTasks.count - 2)")
                    .font(.system(size: 8.5, weight: .bold))
                    .foregroundColor(WTheme.muted)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        .background(RoundedRectangle(cornerRadius: 8)
            .fill(isToday ? Shared.accent.opacity(0.10) : Color.clear))
    }
}
