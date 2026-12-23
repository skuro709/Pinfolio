import SwiftUI

struct FocusView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var engine: FocusEngine

    var body: some View {
        GeometryReader { geo in
            let portrait = geo.size.height > geo.size.width
            Group {
            if portrait {
                VStack(spacing: 12) {
                    dialBlock(geo: geo, portrait: true)
                    controlCard(geo: geo, portrait: true)
                }
            } else {
            HStack(spacing: 18) {
                dialBlock(geo: geo, portrait: false)
                controlCard(geo: geo, portrait: false)
            }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func dialBlock(geo: GeometryProxy, portrait: Bool) -> some View {
        let side = portrait
            ? min(geo.size.width * 0.78, geo.size.height * 0.42)
            : min(geo.size.height - 34, geo.size.width * 0.42)
        return VStack(spacing: 6) {
            Dial(engine: engine)
                .frame(width: side, height: side)
            Text(engine.running ? "集中しています" : "ダイヤルを回して時間を設定")
                .font(.system(size: 11.5, weight: .medium))
                .foregroundColor(Theme.muted)
        }
        .frame(maxWidth: .infinity)
    }

    private func controlCard(geo: GeometryProxy, portrait: Bool) -> some View {
        PaperCard {
                    ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Focus timer")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(Theme.muted)
                        Text(engine.timeText)
                            .font(.system(size: 44, weight: .bold, design: .rounded))
                            .foregroundColor(Theme.ink)
                            .monospacedDigit()

                        HStack(spacing: 6) {
                            ForEach([5, 15, 25, 45, 60], id: \.self) { m in
                                Button("\(m)分") { engine.setMinutes(m) }
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundColor(engine.minutes == m && !engine.started ? .white : Theme.ink)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(engine.minutes == m && !engine.started ? Theme.ink : Theme.bg))
                                    .buttonStyle(.plain)
                                    .disabled(engine.running)
                            }
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text("取り組む予定")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(Theme.muted)
                            Menu {
                                Button("指定なし") { engine.taskID = nil }
                                ForEach(openTasks) { task in
                                    Button("\(task.title)（\(task.day.text("M/d"))）") {
                                        engine.taskID = task.id
                                    }
                                }
                            } label: {
                                HStack {
                                    Text(selectedTitle)
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundColor(Theme.ink)
                                        .lineLimit(1)
                                    Spacer()
                                    Image(systemName: "chevron.up.chevron.down")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundColor(Theme.muted)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(RoundedRectangle(cornerRadius: 8).fill(Theme.bg.opacity(0.7)))
                            }
                        }

                        HStack(spacing: 10) {
                            Button {
                                engine.startPause()
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: engine.running ? "pause.fill" : "play.fill")
                                    Text(engine.running ? "一時停止" : (engine.started ? "再開する" : "集中を始める"))
                                }
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(Capsule().fill(Theme.ink))
                            }
                            .buttonStyle(.plain)

                            Button {
                                engine.reset()
                            } label: {
                                Image(systemName: "arrow.counterclockwise")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(Theme.ink)
                                    .frame(width: 40, height: 40)
                                    .background(Circle().fill(Theme.bg))
                            }
                            .buttonStyle(.plain)
                        }

                        Divider()

                        VStack(alignment: .leading, spacing: 5) {
                            Text("最近の集中")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(Theme.muted)
                            if store.sessions.isEmpty {
                                Text("完了した集中がここに残ります")
                                    .font(.system(size: 12))
                                    .foregroundColor(Theme.muted)
                            } else {
                                ForEach(store.sessions.prefix(3)) { session in
                                    HStack(spacing: 8) {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundColor(Theme.green)
                                            .font(.system(size: 13))
                                        Text(session.taskTitle)
                                            .font(.system(size: 12.5, weight: .medium))
                                            .foregroundColor(Theme.ink)
                                            .lineLimit(1)
                                        Spacer()
                                        Text("\(session.minutes)分")
                                            .font(.system(size: 11.5, design: .monospaced))
                                            .foregroundColor(Theme.muted)
                                        Text(session.finishedAt.text("M/d HH:mm"))
                                            .font(.system(size: 11.5, design: .monospaced))
                                            .foregroundColor(Theme.muted)
                                    }
                                }
                            }
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
        }
        .frame(width: portrait ? geo.size.width : min(360, geo.size.width * 0.46))
    }

    private var openTasks: [TaskItem] {
        store.tasks.filter { !$0.done }
            .sorted { ($0.day, $0.minutesOfDay ?? 24 * 60) < ($1.day, $1.minutesOfDay ?? 24 * 60) }
    }

    private var selectedTitle: String {
        if let id = engine.taskID, let task = store.tasks.first(where: { $0.id == id }) {
            return "\(task.title)（\(task.day.text("M/d"))）"
        }
        return "指定なし"
    }
}

struct Dial: View {
    @ObservedObject var engine: FocusEngine

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            ZStack {
                Circle()
                    .fill(Theme.paper)
                    .shadow(color: .black.opacity(0.14), radius: 10, x: 0, y: 5)
                Circle()
                    .stroke(Theme.line, lineWidth: 1)

                ForEach(0..<60, id: \.self) { i in
                    let major = i % 5 == 0
                    Capsule()
                        .fill(Theme.ink.opacity(major ? 0.85 : 0.35))
                        .frame(width: major ? 2.4 : 1.2, height: major ? size * 0.045 : size * 0.026)
                        .offset(y: -size * 0.455)
                        .rotationEffect(.degrees(Double(i) * 6))
                }

                ForEach([0, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55], id: \.self) { m in
                    let angle = Double(m) / 60.0 * 2 * Double.pi
                    Text("\(m)")
                        .font(.system(size: size * 0.045, weight: .bold, design: .rounded))
                        .foregroundColor(Theme.ink)
                        .position(x: center.x + CGFloat(sin(angle)) * size * 0.395,
                                  y: center.y - CGFloat(cos(angle)) * size * 0.395)
                }

                // 赤いダイヤル
                ZStack {
                    Circle()
                        .fill(LinearGradient(
                            colors: [Theme.accent, Theme.accentDark],
                            startPoint: .topLeading, endPoint: .bottomTrailing))
                    Circle()
                        .stroke(Color.white.opacity(0.35), lineWidth: 1.5)
                        .padding(size * 0.035)
                    // 針（時計のように滑らかに進む）
                    Capsule()
                        .fill(Color.white)
                        .frame(width: size * 0.022, height: size * 0.24)
                        .offset(y: -size * 0.17)
                        .rotationEffect(.degrees(needleDegrees))
                        .animation(engine.running ? .linear(duration: 1.0) : .easeOut(duration: 0.25),
                                   value: needleDegrees)
                        .shadow(color: .black.opacity(0.25), radius: 2, x: 0, y: 1)
                    // 秒針
                    if engine.running || engine.started {
                        Capsule()
                            .fill(Color.white.opacity(0.85))
                            .frame(width: size * 0.008, height: size * 0.30)
                            .offset(y: -size * 0.11)
                            .rotationEffect(.degrees(secondDegrees))
                            .animation(engine.running ? .linear(duration: 1.0) : nil,
                                       value: secondDegrees)
                    }
                    Circle()
                        .fill(Color.white.opacity(0.9))
                        .frame(width: size * 0.045, height: size * 0.045)
                }
                .frame(width: size * 0.68, height: size * 0.68)
                .shadow(color: Theme.accent.opacity(0.35), radius: 8, x: 0, y: 4)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .contentShape(Circle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        guard !engine.running else { return }
                        let x = value.location.x - center.x
                        let y = value.location.y - center.y
                        guard hypot(x, y) > size * 0.12 else { return }
                        var fraction = atan2(Double(x), Double(-y)) / (2 * Double.pi)
                        if fraction < 0 { fraction += 1 }
                        var minutes = Int((fraction * 60).rounded())
                        if minutes == 0 { minutes = 60 }
                        engine.setMinutes(minutes)
                    }
            )
        }
    }

    private var secondDegrees: Double {
        // 分の境目で角度が跳んで1周しないよう、経過分だけ戻し続ける
        Double(engine.remaining - engine.minutes * 60) / 60.0 * 360.0
    }

    private var needleDegrees: Double {
        if engine.running || engine.started {
            return Double(engine.remaining) / 60.0 / 60.0 * 360.0
        }
        return Double(engine.minutes) / 60.0 * 360.0
    }
}

// サイドバー用の小さいダイヤル
struct MiniDial: View {
    @ObservedObject var engine: FocusEngine

    var body: some View {
        ZStack {
            Circle().fill(Theme.paper)
                .overlay(Circle().stroke(Theme.line, lineWidth: 1))
            ForEach(0..<12, id: \.self) { i in
                Capsule()
                    .fill(Theme.ink.opacity(0.6))
                    .frame(width: 1.4, height: 4)
                    .offset(y: -19)
                    .rotationEffect(.degrees(Double(i) * 30))
            }
            Circle()
                .fill(LinearGradient(
                    colors: [Theme.accent, Theme.accentDark],
                    startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 32, height: 32)
            Capsule()
                .fill(Color.white)
                .frame(width: 2.4, height: 11)
                .offset(y: -7)
                .rotationEffect(.degrees(Double(engine.remaining) / 3600.0 * 360.0))
                .animation(engine.running ? .linear(duration: 1.0) : nil, value: engine.remaining)
        }
        .frame(width: 46, height: 46)
    }
}
