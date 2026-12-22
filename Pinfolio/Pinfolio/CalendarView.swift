import SwiftUI

struct CalendarView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var settings: AppSettings
    @Binding var month: Date
    @Binding var selectedDay: Date
    var onOpenDay: (Date) -> Void

    @State private var tearingMonth: Date? = nil
    @State private var tearProgress: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            ZStack {
                page(for: month, interactive: true, size: geo.size)

                if let old = tearingMonth {
                    page(for: old, interactive: false, size: geo.size)
                        .rotationEffect(.degrees(Double(-9 * tearProgress)), anchor: .topLeading)
                        .offset(x: -geo.size.width * 0.85 * tearProgress,
                                y: geo.size.height * 0.35 * tearProgress)
                        .opacity(1 - Double(tearProgress) * 0.25)
                        .shadow(color: .black.opacity(0.25), radius: 14, x: 6, y: 10)
                }
            }
        }
        .gesture(
            DragGesture(minimumDistance: 60)
                .onEnded { value in
                    if value.translation.width < -60 {
                        changeMonth(by: 1)
                    } else if value.translation.width > 60 {
                        changeMonth(by: -1)
                    }
                }
        )
    }

    func changeMonth(by n: Int) {
        let cal = Calendar.current
        guard let next = cal.date(byAdding: .month, value: n, to: month) else { return }
        tearingMonth = month
        tearProgress = 0
        month = next.monthStart
        withAnimation(.easeIn(duration: 0.55)) {
            tearProgress = 1
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            tearingMonth = nil
            tearProgress = 0
        }
    }

    private func page(for pageMonth: Date, interactive: Bool, size: CGSize) -> some View {
        let headerH = max(46, size.height * 0.20)
        return VStack(spacing: 0) {
            SpiralRings(count: 16)
                .frame(height: 14)
                .padding(.horizontal, 18)
                .offset(y: 6)
                .zIndex(2)

            VStack(spacing: 0) {
                ZStack(alignment: .bottomLeading) {
                    HeaderArt()
                    HStack(alignment: .lastTextBaseline, spacing: 8) {
                        Text(pageMonth.monthNameEN)
                            .font(.system(size: headerH * 0.52, weight: .bold, design: .serif))
                            .foregroundColor(Theme.ink)
                        Text(pageMonth.text("yyyy"))
                            .font(.system(size: 13, weight: .semibold, design: .monospaced))
                            .foregroundColor(Theme.ink.opacity(0.6))
                        Spacer()
                        if interactive {
                            HStack(spacing: 6) {
                                navButton("chevron.left") { changeMonth(by: -1) }
                                Button("今月") {
                                    month = Date().monthStart
                                    selectedDay = Date().dayStart
                                }
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(Theme.ink)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(Color.white.opacity(0.75)))
                                navButton("chevron.right") { changeMonth(by: 1) }
                            }
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.bottom, 6)
                }
                .frame(height: headerH)

                weekdayRow
                grid(for: pageMonth, interactive: interactive)
            }
            .background(RoundedRectangle(cornerRadius: 10).fill(Theme.paper))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line, lineWidth: 1))
            .shadow(color: .black.opacity(0.12), radius: 8, x: 0, y: 4)
        }
    }

    private func navButton(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(Theme.ink)
                .frame(width: 24, height: 24)
                .background(Circle().fill(Color.white.opacity(0.75)))
        }
        .buttonStyle(.plain)
    }

    private var weekdayRow: some View {
        let labels = settings.weekStartsMonday
            ? ["月", "火", "水", "木", "金", "土", "日"]
            : ["日", "月", "火", "水", "木", "金", "土"]
        return HStack(spacing: 0) {
            ForEach(labels, id: \.self) { d in
                Text(d)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(d == "日" ? Theme.accent : (d == "土" ? Color(red: 0.2, green: 0.4, blue: 0.8) : Theme.muted))
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.vertical, 4)
        .overlay(alignment: .bottom) { Rectangle().fill(Theme.line).frame(height: 1) }
    }

    private func grid(for pageMonth: Date, interactive: Bool) -> some View {
        let first = pageMonth.monthStart.weekStart(monday: settings.weekStartsMonday)
        let cal = Calendar.current
        return VStack(spacing: 0) {
            ForEach(0..<6, id: \.self) { week in
                HStack(spacing: 0) {
                    ForEach(0..<7, id: \.self) { dow in
                        let day = first.addingDays(week * 7 + dow)
                        cell(day: day, inMonth: cal.isDate(day, equalTo: pageMonth, toGranularity: .month),
                             interactive: interactive)
                    }
                }
                .frame(maxHeight: .infinity)
                if week < 5 {
                    Rectangle().fill(Theme.line.opacity(0.7)).frame(height: 1)
                }
            }
        }
    }

    private func cell(day: Date, inMonth: Bool, interactive: Bool) -> some View {
        let dayTasks = store.tasks(on: day)
        let isToday = Calendar.current.isDateInToday(day)
        let isSelected = Calendar.current.isDate(day, inSameDayAs: selectedDay)
        return Button {
            guard interactive else { return }
            selectedDay = day.dayStart
            onOpenDay(day.dayStart)
        } label: {
            ZStack(alignment: .topLeading) {
                if isSelected {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Theme.accent.opacity(0.13))
                        .padding(2)
                }
                VStack(alignment: .leading, spacing: 2) {
                    ZStack {
                        if isToday {
                            Circle().fill(Theme.accent).frame(width: 19, height: 19)
                        }
                        Text("\(Calendar.current.component(.day, from: day))")
                            .font(.system(size: 11, weight: isToday ? .bold : .semibold, design: .rounded))
                            .foregroundColor(isToday ? .white : (inMonth ? Theme.ink : Theme.muted.opacity(0.55)))
                    }
                    .padding(.leading, 4)
                    .padding(.top, 3)

                    ForEach(Array(dayTasks.prefix(2).enumerated()), id: \.element.id) { index, task in
                        StickyNote(task: task, compact: true)
                            .frame(height: 24)
                            .rotationEffect(.degrees(index % 2 == 0 ? -1.2 : 1.0))
                            .padding(.horizontal, 3)
                    }
                    if dayTasks.count > 2 {
                        Text("他 \(dayTasks.count - 2) 件")
                            .font(.system(size: 8.5, weight: .medium))
                            .foregroundColor(Theme.muted)
                            .padding(.leading, 5)
                    }
                    Spacer(minLength: 0)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .trailing) {
            Rectangle().fill(Theme.line.opacity(0.5)).frame(width: 1)
        }
    }
}
