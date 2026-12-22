import SwiftUI

struct PinboardView: View {
    @EnvironmentObject var store: Store
    var onEdit: (TaskItem) -> Void

    @State private var filter: Int = 0
    @State private var project: String = "すべて"

    private var projects: [String] {
        ["すべて"] + Array(Set(store.tasks.map { $0.project }.filter { !$0.isEmpty })).sorted()
    }

    private var shown: [TaskItem] {
        var list = store.tasks
        switch filter {
        case 0: list = list.filter { $0.pinned && !$0.done }
        case 1: list = list.filter { !$0.done }
        default: list = list.filter { $0.done }
        }
        if project != "すべて" {
            list = list.filter { $0.project == project }
        }
        return list.sorted { ($0.day, $0.minutesOfDay ?? 24 * 60) < ($1.day, $1.minutesOfDay ?? 24 * 60) }
    }

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                Text("Pinboard")
                    .font(.system(size: 19, weight: .bold, design: .serif))
                    .foregroundColor(Theme.ink)
                Text("\(shown.count)")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Theme.accent))
                Spacer()

                Picker("", selection: $filter) {
                    Text("ピン留め").tag(0)
                    Text("すべて").tag(1)
                    Text("完了").tag(2)
                }
                .pickerStyle(.segmented)
                .frame(width: 260)

                Menu {
                    ForEach(projects, id: \.self) { name in
                        Button(name) { project = name }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "folder")
                        Text(project)
                            .font(.system(size: 12, weight: .semibold))
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9, weight: .bold))
                    }
                    .foregroundColor(Theme.ink)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Theme.paper))
                    .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
                }
            }
            .padding(.horizontal, 4)

            ZStack {
                RoundedRectangle(cornerRadius: 12).fill(Theme.cork)
                CorkSpeckles()
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color(red: 0.45, green: 0.30, blue: 0.17), lineWidth: 6)

                if shown.isEmpty {
                    VStack(spacing: 8) {
                        PinDot(size: 22)
                        Text(filter == 2 ? "完了した付箋はまだありません" : "ここに貼る付箋がありません")
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                        Text("予定を開いてピン留めすると、ここに貼られます")
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.85))
                    }
                } else {
                    ScrollView {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 168, maximum: 220), spacing: 16)], spacing: 18) {
                            ForEach(Array(shown.enumerated()), id: \.element.id) { index, task in
                                Button {
                                    onEdit(task)
                                } label: {
                                    StickyNote(task: task)
                                        .frame(height: 118)
                                        .rotationEffect(.degrees(Double((index % 5) - 2) * 0.9))
                                }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button {
                                        store.toggleDone(task)
                                    } label: {
                                        Label(task.done ? "未完了に戻す" : "完了にする",
                                              systemImage: task.done ? "arrow.uturn.backward" : "checkmark")
                                    }
                                    Button {
                                        store.togglePinned(task)
                                    } label: {
                                        Label(task.pinned ? "ピンを外す" : "ピン留めする", systemImage: "pin")
                                    }
                                    Button(role: .destructive) {
                                        store.delete(task)
                                    } label: {
                                        Label("削除", systemImage: "trash")
                                    }
                                }
                            }
                        }
                        .padding(22)
                    }
                }
            }
        }
    }
}

struct CorkSpeckles: View {
    var body: some View {
        Canvas { context, size in
            var seed: UInt64 = 88172645463325252
            func next() -> Double {
                seed ^= seed << 13
                seed ^= seed >> 7
                seed ^= seed << 17
                return Double(seed % 10000) / 10000.0
            }
            for _ in 0..<900 {
                let x = next() * size.width
                let y = next() * size.height
                let r = 0.8 + next() * 2.2
                let dark = next() > 0.5
                let color = dark
                    ? Color(red: 0.55, green: 0.38, blue: 0.22).opacity(0.35)
                    : Color(red: 0.90, green: 0.72, blue: 0.50).opacity(0.35)
                context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r, height: r * 0.7)), with: .color(color))
            }
        }
    }
}
