import SwiftUI

struct WeekView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var settings: AppSettings
    @Binding var selectedDay: Date
    var onOpenDay: (Date) -> Void
    var onNewTask: (Date) -> Void

    @State private var weekStart: Date = Date().weekStart(monday: UserDefaults.standard.object(forKey: "weekStartsMonday") as? Bool ?? true)

    var body: some View {
        GeometryReader { geo in
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                Text("\(weekStart.text("yyyy年M月d日")) – \(weekStart.addingDays(6).text("M月d日"))")
                    .font(.system(size: 15, weight: .bold, design: .serif))
                    .foregroundColor(Theme.ink)
                Spacer()
                Button { weekStart = weekStart.addingDays(-7) } label: {
                    Image(systemName: "chevron.left")
                }
                Button("今週") { weekStart = Date().weekStart(monday: settings.weekStartsMonday) }
                    .font(.system(size: 12, weight: .semibold))
                Button { weekStart = weekStart.addingDays(7) } label: {
                    Image(systemName: "chevron.right")
                }
            }
            .foregroundColor(Theme.ink)
            .padding(.horizontal, 6)

            ZStack {
                RoundedRectangle(cornerRadius: 12).fill(Theme.green)
                    .shadow(color: .black.opacity(0.20), radius: 10, x: 0, y: 5)

                if geo.size.height > geo.size.width {
                    VStack(spacing: 0) {
                        page(days: Array(0..<4))
                        SpiralRings(count: 11)
                            .frame(height: 16)
                            .padding(.horizontal, 10)
                        page(days: Array(4..<7), withProgress: true)
                    }
                    .padding(7)
                } else {
                    HStack(spacing: 0) {
                        page(days: Array(0..<4))
                        SpiralRings(count: 11, vertical: true)
                            .frame(width: 18)
                            .padding(.vertical, 10)
                        page(days: Array(4..<7), withProgress: true)
                    }
                    .padding(7)
                }
            }
        }
        }
    }

    private func page(days: [Int], withProgress: Bool = false) -> some View {
        VStack(spacing: 0) {
            ForEach(days, id: \.self) { offset in
                dayRow(weekStart.addingDays(offset))
                if offset != days.last {
                    Rectangle().fill(Theme.line).frame(height: 1)
                }
            }
            if withProgress {
                Rectangle().fill(Theme.line).frame(height: 1)
                progressRow
            }
        }
        .background(RoundedRectangle(cornerRadius: 8).fill(Theme.paper))
    }

    private func dayRow(_ day: Date) -> some View {
        let dayTasks = store.tasks(on: day)
        let isToday = Calendar.current.isDateInToday(day)
        return HStack(alignment: .top, spacing: 10) {
            VStack(spacing: 1) {
                Text(day.text("E"))
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(Holidays.name(for: day) != nil ? Theme.danger : Theme.muted)
                ZStack {
                    if isToday {
                        Circle().stroke(Theme.accent, lineWidth: 2).frame(width: 30, height: 30)
                    }
                    Text("\(Calendar.current.component(.day, from: day))")
                        .font(.system(size: 19, weight: .bold, design: .serif))
                        .foregroundColor(isToday ? Theme.accent
                                         : (Holidays.name(for: day) != nil ? Theme.danger : Theme.ink))
                }
            }
            .frame(width: 38)
            .padding(.top, 6)

            VStack(alignment: .leading, spacing: 3) {
                if dayTasks.isEmpty {
                    Button {
                        onNewTask(day.dayStart)
                    } label: {
                        Text("予定を追加")
                            .font(.system(size: 12, design: .rounded))
                            .foregroundColor(Theme.muted.opacity(0.75))
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 8)
                }
                ForEach(dayTasks.prefix(2)) { task in
                    HStack(spacing: 7) {
                        CheckBox(done: task.done) { store.toggleDone(task) }
                        if let t = task.timeText {
                            Text(t)
                                .font(.system(size: 10.5, design: .monospaced))
                                .foregroundColor(Theme.muted)
                                .frame(width: 38, alignment: .leading)
                        }
                        Button {
                            selectedDay = day.dayStart
                            onOpenDay(day.dayStart)
                        } label: {
                            HStack(spacing: 6) {
                                Circle().fill(task.color.pin).frame(width: 7, height: 7)
                                Text(task.title)
                                    .font(.system(size: 13.5, weight: .medium, design: .rounded))
                                    .foregroundColor(Theme.ink)
                                    .strikethrough(task.done)
                                    .lineLimit(1)
                                if task.pinned {
                                    Image(systemName: "pin.fill")
                                        .font(.system(size: 9))
                                        .foregroundColor(Theme.accent)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        Spacer(minLength: 0)
                        if !task.project.isEmpty {
                            Text(task.project)
                                .font(.system(size: 10.5))
                                .foregroundColor(Theme.muted)
                        }
                    }
                }
                if dayTasks.count > 2 {
                    Text("他 \(dayTasks.count - 2) 件")
                        .font(.system(size: 10.5))
                        .foregroundColor(Theme.muted)
                }
            }
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity, alignment: .leading)

            Button {
                onNewTask(day.dayStart)
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(Theme.muted)
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
        .padding(.horizontal, 10)
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private var progressRow: some View {
        let weekTasks = (0..<7).flatMap { store.tasks(on: weekStart.addingDays($0)) }
        let done = weekTasks.filter { $0.done }.count
        let ratio = weekTasks.isEmpty ? 0.0 : Double(done) / Double(weekTasks.count)
        return HStack(spacing: 12) {
            ZStack {
                Circle().stroke(Theme.line, lineWidth: 5)
                Circle()
                    .trim(from: 0, to: ratio)
                    .stroke(Theme.green, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text("\(Int(ratio * 100))%")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundColor(Theme.ink)
            }
            .frame(width: 40, height: 40)

            VStack(alignment: .leading, spacing: 2) {
                Text("今週の進み具合")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundColor(Theme.ink)
                Text("\(weekTasks.count) 件中 \(done) 件が完了")
                    .font(.system(size: 11.5))
                    .foregroundColor(Theme.muted)
            }
            Spacer()
        }
        .padding(.horizontal, 14)
        .frame(maxHeight: .infinity)
    }
}
