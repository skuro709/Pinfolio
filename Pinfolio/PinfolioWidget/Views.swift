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

        return VStack(spacing: family == .systemLarge ? 5 : 3) {
            HStack(alignment: .lastTextBaseline, spacing: 7) {
                Text(f.string(from: entry.date))
                    .font(.system(size: family == .systemLarge ? 24 : 19, weight: .bold, design: .serif))
                    .foregroundColor(WTheme.ink)
                Text(entry.date.text("yyyy"))
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundColor(WTheme.muted)
                Spacer()
                Circle().fill(Shared.accent).frame(width: 13, height: 13)
            }

            HStack(spacing: 0) {
                ForEach(labels, id: \.self) { label in
                    Text(label)
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundColor(label == "日" ? Shared.accent : WTheme.muted)
                        .frame(maxWidth: .infinity)
                }
            }

            ForEach(0..<6, id: \.self) { week in
                HStack(spacing: 0) {
                    ForEach(0..<7, id: \.self) { dow in
                        let day = cal.date(byAdding: .day, value: week * 7 + dow, to: first) ?? first
                        dayCell(day: day, inMonth: cal.isDate(day, equalTo: entry.date, toGranularity: .month))
                    }
                }
                .frame(maxHeight: .infinity)
            }
        }
        .padding(13)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(WTheme.paper)
    }

    private func dayCell(day: Date, inMonth: Bool) -> some View {
        let dayTasks = tasks(on: day, from: entry.tasks)
        let isToday = Calendar.current.isDate(day, inSameDayAs: entry.date)
        return VStack(spacing: 2) {
            ZStack {
                if isToday {
                    Circle().fill(Shared.accent)
                        .frame(width: family == .systemLarge ? 23 : 19,
                               height: family == .systemLarge ? 23 : 19)
                }
                Text("\(Calendar.current.component(.day, from: day))")
                    .font(.system(size: family == .systemLarge ? 12.5 : 10.5,
                                  weight: isToday ? .bold : .semibold, design: .rounded))
                    .foregroundColor(isToday ? .white : (inMonth ? WTheme.ink : WTheme.muted.opacity(0.5)))
            }
            HStack(spacing: 2.5) {
                ForEach(dayTasks.prefix(3)) { task in
                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(task.noteColor)
                        .overlay(RoundedRectangle(cornerRadius: 1.5).stroke(task.pinColor.opacity(0.55), lineWidth: 0.7))
                        .frame(width: 8, height: 6)
                        .rotationEffect(.degrees(-4))
                }
            }
            .frame(height: 7)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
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
