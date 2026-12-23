import SwiftUI
import UIKit
import AudioToolbox

enum Tab: String, CaseIterable {
    case calendar = "Calendar"
    case week = "Week"
    case pinboard = "Pinboard"
    case focus = "Focus"

    var icon: String {
        switch self {
        case .calendar: return "calendar"
        case .week: return "note.text"
        case .pinboard: return "pin"
        case .focus: return "timer"
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var engine: FocusEngine
    @EnvironmentObject var settings: AppSettings

    @State private var tab: Tab = .calendar
    @State private var month: Date = Date().monthStart
    @State private var selectedDay: Date = Date().dayStart
    @State private var zoomDay: Date? = nil
    @State private var draft: TaskItem? = nil
    @State private var searching: Bool = false
    @State private var query: String = ""
    @State private var finishedNotice: Bool = false
    @State private var showingSettings: Bool = false

    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        GeometryReader { geo in
        let portrait = geo.size.height > geo.size.width
        ZStack {
            Theme.bg.ignoresSafeArea()

            VStack(spacing: 8) {
                if portrait {
                    portraitTopBar
                } else {
                    topBar
                }
                Group {
                    if showingSettings {
                        SettingsView { showingSettings = false }
                    } else {
                        content(portrait: portrait)
                            .id("\(settings.accentName)-\(settings.weekStartsMonday)")
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                if portrait {
                    bottomTabBar
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)

            if let day = zoomDay {
                DayZoomView(day: day, draft: $draft) {
                    zoomDay = nil
                    draft = nil
                }
                .transition(.opacity.combined(with: .scale(scale: 0.96)))
            }

            if searching {
                searchPanel
                    .transition(.opacity)
            }

            if finishedNotice {
                VStack {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(Theme.green)
                        Text("集中が終わりました。お疲れさまでした")
                            .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                            .foregroundColor(Theme.ink)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(Theme.paper))
                    .shadow(color: .black.opacity(0.18), radius: 10, x: 0, y: 4)
                    Spacer()
                }
                .padding(.top, 58)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.22), value: zoomDay)
        .animation(.easeInOut(duration: 0.22), value: searching)
        .animation(.easeInOut(duration: 0.25), value: finishedNotice)
        .onReceive(ticker) { _ in
            if engine.tick() {
                let title = engine.taskID
                    .flatMap { id in store.tasks.first(where: { $0.id == id })?.title } ?? "集中"
                store.addSession(taskTitle: title, minutes: engine.minutes)
                if settings.haptics {
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                }
                if settings.sound {
                    AudioServicesPlaySystemSound(1057)
                }
                finishedNotice = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
                    finishedNotice = false
                }
            }
        }
        }
    }

    private var portraitTopBar: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 7).fill(Theme.accent)
                    .frame(width: 27, height: 27)
                Image(systemName: "pin.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.white)
                    .rotationEffect(.degrees(35))
            }
            Text("Pinfolio")
                .font(.system(size: 16, weight: .bold, design: .serif))
                .foregroundColor(Theme.ink)
            Spacer()
            Button {
                showingSettings.toggle()
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(showingSettings ? .white : Theme.ink)
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(showingSettings ? Theme.accent : Theme.paper))
                    .overlay(Circle().stroke(Theme.line, lineWidth: 1))
            }
            .buttonStyle(.plain)
            Button {
                searching = true
            } label: {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Theme.ink)
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(Theme.paper))
                    .overlay(Circle().stroke(Theme.line, lineWidth: 1))
            }
            .buttonStyle(.plain)
            Button {
                openNewTask(on: selectedDay)
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .bold))
                    Text("新しい予定")
                        .font(.system(size: 12.5, weight: .bold))
                        .lineLimit(1)
                        .fixedSize()
                }
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Capsule().fill(Theme.accent))
            }
            .buttonStyle(.plain)
        }
    }

    private var bottomTabBar: some View {
        HStack(spacing: 0) {
            ForEach(Tab.allCases, id: \.self) { item in
                Button {
                    tab = item
                    showingSettings = false
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: item.icon)
                            .font(.system(size: 17, weight: .semibold))
                        Text(item.rawValue)
                            .font(.system(size: 10, weight: .semibold))
                            .lineLimit(1)
                    }
                    .foregroundColor(tab == item && !showingSettings ? Theme.accent : Theme.muted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7)
                    .background(RoundedRectangle(cornerRadius: 12)
                        .fill(tab == item && !showingSettings ? Theme.paper : Color.clear))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.white.opacity(0.55)))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 6) {
                ZStack {
                    RoundedRectangle(cornerRadius: 7).fill(Theme.accent)
                        .frame(width: 27, height: 27)
                    Image(systemName: "pin.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                        .rotationEffect(.degrees(35))
                }
                Text("Pinfolio")
                    .font(.system(size: 16, weight: .bold, design: .serif))
                    .foregroundColor(Theme.ink)
                    .lineLimit(1)
                    .fixedSize()
            }

            Spacer(minLength: 4)

            HStack(spacing: 2) {
                ForEach(Tab.allCases, id: \.self) { item in
                    Button {
                        tab = item
                        showingSettings = false
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: item.icon)
                                .font(.system(size: 11.5, weight: .semibold))
                            Text(item.rawValue)
                                .font(.system(size: 12, weight: .semibold))
                                .lineLimit(1)
                                .fixedSize()
                        }
                        .foregroundColor(tab == item ? Theme.ink : Theme.muted)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(tab == item ? Theme.paper : Color.clear))
                        .shadow(color: tab == item ? .black.opacity(0.10) : .clear, radius: 4, x: 0, y: 2)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(3)
            .background(Capsule().fill(Color.white.opacity(0.45)))
            .overlay(Capsule().stroke(Theme.line, lineWidth: 1))

            Spacer(minLength: 4)

            Button {
                showingSettings.toggle()
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(showingSettings ? .white : Theme.ink)
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(showingSettings ? Theme.accent : Theme.paper))
                    .overlay(Circle().stroke(Theme.line, lineWidth: 1))
            }
            .buttonStyle(.plain)

            Button {
                searching = true
            } label: {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Theme.ink)
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(Theme.paper))
                    .overlay(Circle().stroke(Theme.line, lineWidth: 1))
            }
            .buttonStyle(.plain)

            Button {
                openNewTask(on: selectedDay)
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .bold))
                    Text("新しい予定")
                        .font(.system(size: 12.5, weight: .bold))
                        .lineLimit(1)
                        .fixedSize()
                }
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Capsule().fill(Theme.accent))
                .shadow(color: Theme.accent.opacity(0.35), radius: 6, x: 0, y: 3)
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private func content(portrait: Bool) -> some View {
        switch tab {
        case .calendar:
            if portrait {
                // 縦画面は画面全体にカレンダー
                CalendarView(month: $month, selectedDay: $selectedDay) { day in
                    openDay(day)
                }
            } else {
                HStack(alignment: .top, spacing: 14) {
                    CalendarView(month: $month, selectedDay: $selectedDay) { day in
                        openDay(day)
                    }
                    sidebar
                        .frame(width: 200)
                }
            }
        case .week:
            WeekView(selectedDay: $selectedDay,
                     onOpenDay: { day in openDay(day) },
                     onNewTask: { day in openNewTask(on: day) })
        case .pinboard:
            PinboardView { task in
                selectedDay = task.day.dayStart
                draft = task
                zoomDay = task.day.dayStart
            }
        case .focus:
            FocusView()
        }
    }

    private var sidebar: some View {
        let dayTasks = store.tasks(on: selectedDay)
        let doneCount = dayTasks.filter { $0.done }.count
        return VStack(spacing: 12) {
            PaperCard {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .top, spacing: 10) {
                        Text("\(Calendar.current.component(.day, from: selectedDay))")
                            .font(.system(size: 40, weight: .bold, design: .serif))
                            .foregroundColor(Theme.accent)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(Calendar.current.isDateInToday(selectedDay) ? "Today" : selectedDay.text("M月d日"))
                                .font(.system(size: 15, weight: .bold, design: .serif))
                                .foregroundColor(Theme.ink)
                            Text(selectedDay.text("EEEE")
                                 + (Holidays.name(for: selectedDay).map { "・" + $0 } ?? ""))
                                .font(.system(size: 11.5))
                                .foregroundColor(Holidays.name(for: selectedDay) != nil
                                                 ? Theme.danger : Theme.muted)
                                .lineLimit(1)
                            Text(dayTasks.isEmpty ? "予定はありません" : "\(dayTasks.count) 件中 \(doneCount) 件完了")
                                .font(.system(size: 11))
                                .foregroundColor(Theme.muted)
                        }
                        Spacer()
                    }

                    if !dayTasks.isEmpty {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Theme.line.opacity(0.7))
                                Capsule().fill(Theme.accent)
                                    .frame(width: geo.size.width * CGFloat(doneCount) / CGFloat(dayTasks.count))
                            }
                        }
                        .frame(height: 4)
                    }

                    ScrollView {
                        VStack(alignment: .leading, spacing: 7) {
                            ForEach(dayTasks) { task in
                                HStack(alignment: .top, spacing: 8) {
                                    CheckBox(done: task.done) { store.toggleDone(task) }
                                    Button {
                                        draft = task
                                        zoomDay = selectedDay
                                    } label: {
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(task.title)
                                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                                .foregroundColor(Theme.ink)
                                                .strikethrough(task.done)
                                                .lineLimit(2)
                                                .multilineTextAlignment(.leading)
                                            HStack(spacing: 6) {
                                                if let t = task.timeText {
                                                    Text(t).font(.system(size: 10.5, design: .monospaced))
                                                }
                                                if !task.project.isEmpty {
                                                    Text(task.project).font(.system(size: 10.5))
                                                }
                                            }
                                            .foregroundColor(Theme.muted)
                                        }
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                    }
                                    .buttonStyle(.plain)
                                    Circle().fill(task.color.pin).frame(width: 8, height: 8)
                                        .padding(.top, 5)
                                }
                            }
                        }
                    }
                    .frame(maxHeight: .infinity)

                    Button {
                        openNewTask(on: selectedDay)
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "plus")
                                .font(.system(size: 11, weight: .bold))
                            Text("予定を追加")
                                .font(.system(size: 12.5, weight: .semibold))
                        }
                        .foregroundColor(Theme.muted)
                    }
                    .buttonStyle(.plain)
                }
                .padding(14)
                .frame(maxHeight: .infinity, alignment: .top)
            }
            .frame(maxHeight: .infinity)

            PaperCard {
                HStack(spacing: 12) {
                    MiniDial(engine: engine)
                        .onTapGesture { tab = .focus }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Focus timer")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(Theme.muted)
                            .lineLimit(1)
                            .fixedSize()
                        Text(engine.timeText)
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .foregroundColor(Theme.ink)
                            .monospacedDigit()
                            .lineLimit(1)
                            .fixedSize()
                    }
                    Spacer()
                    Button {
                        engine.startPause()
                    } label: {
                        Image(systemName: engine.running ? "pause.fill" : "play.fill")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 38, height: 38)
                            .background(Circle().fill(Theme.ink))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
            }
        }
    }

    private var searchPanel: some View {
        let results = store.tasks
            .filter {
                query.isEmpty
                    || $0.title.localizedCaseInsensitiveContains(query)
                    || $0.details.localizedCaseInsensitiveContains(query)
                    || $0.project.localizedCaseInsensitiveContains(query)
            }
            .sorted { $0.day < $1.day }
        return ZStack(alignment: .top) {
            Color.black.opacity(0.28)
                .ignoresSafeArea()
                .onTapGesture { searching = false }

            VStack(spacing: 10) {
                HStack(spacing: 9) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(Theme.muted)
                    TextField("予定・メモ・プロジェクトを検索", text: $query)
                        .font(.system(size: 15))
                        .foregroundColor(Theme.ink)
                    Button("閉じる") { searching = false }
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(Theme.accent)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background(RoundedRectangle(cornerRadius: 12).fill(Theme.bg.opacity(0.8)))

                ScrollView {
                    VStack(spacing: 7) {
                        if results.isEmpty {
                            Text("見つかりませんでした")
                                .font(.system(size: 13))
                                .foregroundColor(Theme.muted)
                                .padding(.vertical, 18)
                        }
                        ForEach(results.prefix(30)) { task in
                            Button {
                                searching = false
                                selectedDay = task.day.dayStart
                                month = task.day.monthStart
                                draft = task
                                zoomDay = task.day.dayStart
                            } label: {
                                HStack(spacing: 10) {
                                    Circle().fill(task.color.pin).frame(width: 9, height: 9)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(task.title)
                                            .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                                            .foregroundColor(Theme.ink)
                                            .strikethrough(task.done)
                                        Text("\(task.day.text("yyyy年M月d日"))\(task.timeText.map { " " + $0 } ?? "")\(task.project.isEmpty ? "" : " ・ " + task.project)")
                                            .font(.system(size: 11))
                                            .foregroundColor(Theme.muted)
                                    }
                                    Spacer()
                                    if task.pinned {
                                        Image(systemName: "pin.fill")
                                            .font(.system(size: 11))
                                            .foregroundColor(Theme.accent)
                                    }
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(RoundedRectangle(cornerRadius: 10).fill(Theme.bg.opacity(0.55)))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .frame(maxHeight: 230)
            }
            .padding(14)
            .frame(maxWidth: 560)
            .background(RoundedRectangle(cornerRadius: 18).fill(Theme.paper))
            .shadow(color: .black.opacity(0.25), radius: 20, x: 0, y: 10)
            .padding(.top, 56)
            .padding(.horizontal, 24)
        }
    }

    private func openDay(_ day: Date) {
        selectedDay = day.dayStart
        draft = store.tasks(on: day).first ?? TaskItem(title: "", day: day.dayStart)
        zoomDay = day.dayStart
    }

    private func openNewTask(on day: Date) {
        selectedDay = day.dayStart
        draft = TaskItem(title: "", day: day.dayStart)
        zoomDay = day.dayStart
    }
}
