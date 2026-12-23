import SwiftUI

struct CalendarView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var settings: AppSettings
    @Binding var month: Date
    @Binding var selectedDay: Date
    var onOpenDay: (Date) -> Void

    @State private var tearingMonth: Date? = nil
    @State private var underMonth: Date? = nil
    @State private var tearProgress: CGFloat = 0
    @State private var dragX: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // 先月へ戻るときは、今の月が下に残り、前の月のページが戻ってくる
                page(for: underMonth ?? month, interactive: tearingMonth == nil && underMonth == nil,
                     size: geo.size)
                    .offset(x: tearingMonth == nil && underMonth == nil ? dragX * 0.55 : 0,
                            y: tearingMonth == nil && underMonth == nil ? abs(dragX) * 0.06 : 0)
                    .rotationEffect(.degrees(Double(dragX) * 0.012),
                                    anchor: dragX < 0 ? .topLeading : .topTrailing)
                    .shadow(color: .black.opacity(dragX == 0 ? 0 : 0.22),
                            radius: 12, x: dragX < 0 ? 6 : -6, y: 8)

                if let overlay = tearingMonth {
                    if underMonth == nil {
                        // 来月: 今のページが破れて飛んでいく
                        page(for: overlay, interactive: false, size: geo.size)
                            .rotationEffect(.degrees(Double(-9 * tearProgress)), anchor: .topLeading)
                            .offset(x: -geo.size.width * 0.85 * tearProgress,
                                    y: geo.size.height * 0.35 * tearProgress)
                            .opacity(1 - Double(tearProgress) * 0.25)
                            .shadow(color: .black.opacity(0.25), radius: 14, x: 6, y: 10)
                    } else {
                        // 先月: 前のページが戻ってきて重なる
                        page(for: overlay, interactive: false, size: geo.size)
                            .rotationEffect(.degrees(Double(-9 * (1 - tearProgress))), anchor: .topLeading)
                            .offset(x: -geo.size.width * 0.85 * (1 - tearProgress),
                                    y: geo.size.height * 0.35 * (1 - tearProgress))
                            .shadow(color: .black.opacity(0.25), radius: 14, x: 6, y: 10)
                    }
                }
            }
        }
        .gesture(
            DragGesture(minimumDistance: 18)
                .onChanged { value in
                    guard tearingMonth == nil else { return }
                    let w = value.translation.width
                    // 端では抵抗感を付けて、指に付いてくる感じにする
                    dragX = w > 0 ? min(w, 90 + (w - 90) * 0.35) : max(w, -90 + (w + 90) * 0.35)
                }
                .onEnded { value in
                    guard tearingMonth == nil else { return }
                    let predicted = value.predictedEndTranslation.width
                    if predicted < -110 {
                        changeMonth(by: 1)
                    } else if predicted > 110 {
                        changeMonth(by: -1)
                    } else {
                        withAnimation(.spring(response: 0.38, dampingFraction: 0.82)) {
                            dragX = 0
                        }
                    }
                }
        )
    }

    func changeMonth(by n: Int) {
        let cal = Calendar.current
        guard tearingMonth == nil,
              let next = cal.date(byAdding: .month, value: n, to: month) else { return }
        PaperSound.play()
        if n > 0 {
            tearingMonth = month
            underMonth = nil
            // 指で引いた分から続きをめくる
            tearProgress = min(0.45, abs(dragX) / 420)
        } else {
            underMonth = month
            tearingMonth = next.monthStart
            tearProgress = min(0.45, abs(dragX) / 420)
        }
        dragX = 0
        month = next.monthStart
        withAnimation(.timingCurve(0.25, 0.7, 0.3, 1.0, duration: 0.62)) {
            tearProgress = 1
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.68) {
            tearingMonth = nil
            underMonth = nil
            tearProgress = 0
        }
    }

    private func page(for pageMonth: Date, interactive: Bool, size: CGSize) -> some View {
        let headerH = max(40, size.height * 0.17)
        return VStack(spacing: 0) {
            SpiralRings(count: 16)
                .frame(height: 14)
                .padding(.horizontal, 18)
                .offset(y: 6)
                .zIndex(2)

            VStack(spacing: 0) {
                ZStack(alignment: .bottomLeading) {
                    HeaderArt(month: Calendar.current.component(.month, from: pageMonth))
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
        return GeometryReader { geo in
            let rowH = geo.size.height / 6
            VStack(spacing: 0) {
                ForEach(0..<6, id: \.self) { week in
                    HStack(spacing: 0) {
                        ForEach(0..<7, id: \.self) { dow in
                            let day = first.addingDays(week * 7 + dow)
                            cell(day: day, inMonth: cal.isDate(day, equalTo: pageMonth, toGranularity: .month),
                                 interactive: interactive, height: rowH)
                        }
                    }
                    .frame(height: rowH)
                }
            }
        }
    }

    private func cell(day: Date, inMonth: Bool, interactive: Bool, height: CGFloat) -> some View {
        let dayTasks = store.tasks(on: day)
        let holiday = Holidays.name(for: day)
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
                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 3) {
                        ZStack {
                            if isToday {
                                Circle().fill(Theme.accent).frame(width: 17, height: 17)
                            }
                            Text("\(Calendar.current.component(.day, from: day))")
                                .font(.system(size: 10.5, weight: isToday ? .bold : .semibold, design: .rounded))
                                .foregroundColor(isToday ? .white
                                    : (holiday != nil ? Theme.danger
                                       : (inMonth ? Theme.ink : Theme.muted.opacity(0.55))))
                        }
                        if let holiday {
                            Text(holiday)
                                .font(.system(size: 7.5, weight: .semibold))
                                .foregroundColor(Theme.danger)
                                .lineLimit(1)
                        }
                        if dayTasks.count > noteSlots(height) {
                            Text("+\(dayTasks.count - noteSlots(height))")
                                .font(.system(size: 8.5, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                                .padding(.horizontal, 4)
                                .padding(.vertical, 1)
                                .background(Capsule().fill(Theme.muted.opacity(0.75)))
                        }
                        Spacer(minLength: 0)
                    }
                    .frame(height: 18)
                    .padding(.leading, 4)
                    .padding(.top, 2)

                    ForEach(Array(dayTasks.prefix(noteSlots(height)).enumerated()), id: \.element.id) { index, task in
                        StickyNote(task: task, compact: true)
                            .frame(height: 19)
                            .rotationEffect(.degrees(index % 2 == 0 ? -1.0 : 0.8))
                            .padding(.horizontal, 3)
                    }
                    Spacer(minLength: 0)
                }
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .frame(height: height, alignment: .topLeading)
            .clipped()
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .trailing) {
            Rectangle().fill(Theme.line.opacity(0.5)).frame(width: 1)
        }
        .overlay(alignment: .bottom) {
            Rectangle().fill(Theme.line.opacity(0.7)).frame(height: 1)
        }
    }

    // 枠の高さに入る付箋の枚数
    private func noteSlots(_ height: CGFloat) -> Int {
        let available = height - 22
        if available >= 42 { return 2 }
        if available >= 21 { return 1 }
        return 0
    }
}
