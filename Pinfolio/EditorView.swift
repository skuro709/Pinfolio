import SwiftUI

// 日をタップしたときの拡大表示と付箋の編集
struct DayZoomView: View {
    @EnvironmentObject var store: Store
    var day: Date
    @Binding var draft: TaskItem?
    var onClose: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.28)
                .ignoresSafeArea()
                .onTapGesture { onClose() }

            GeometryReader { geo in
                Group {
                    if geo.size.height > geo.size.width {
                        ScrollView(showsIndicators: false) {
                            VStack(spacing: 14) {
                                dateCard
                                editorCard
                            }
                            .padding(16)
                        }
                    } else {
                        HStack(spacing: 16) {
                            dateCard
                            editorCard
                        }
                        .padding(16)
                        .frame(maxWidth: 640, maxHeight: 332)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(maxWidth: 640, maxHeight: 640)
            .background(RoundedRectangle(cornerRadius: 18).fill(Theme.paper.opacity(0.97)))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.line, lineWidth: 1))
            .shadow(color: .black.opacity(0.28), radius: 24, x: 0, y: 12)
            .padding(.horizontal, 24)
        }
    }

    private var dateCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(day.text("yyyy年M月"))
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(Theme.muted)
            Text("\(Calendar.current.component(.day, from: day))")
                .font(.system(size: 64, weight: .bold, design: .serif))
                .foregroundColor(Theme.ink)
            Text(day.text("EEEE"))
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(Theme.ink)
            Text("\(store.tasks(on: day).count) 件の予定")
                .font(.system(size: 12))
                .foregroundColor(Theme.muted)

            Divider().padding(.vertical, 4)

            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(store.tasks(on: day)) { task in
                        Button {
                            draft = task
                        } label: {
                            HStack(spacing: 7) {
                                Circle().fill(task.color.pin).frame(width: 8, height: 8)
                                Text(task.title)
                                    .font(.system(size: 12.5, weight: draft?.id == task.id ? .bold : .medium, design: .rounded))
                                    .foregroundColor(Theme.ink)
                                    .strikethrough(task.done)
                                    .lineLimit(1)
                                Spacer(minLength: 0)
                                if let t = task.timeText {
                                    Text(t)
                                        .font(.system(size: 10.5, design: .monospaced))
                                        .foregroundColor(Theme.muted)
                                }
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 8)
                                .fill(draft?.id == task.id ? Theme.accent.opacity(0.14) : Theme.bg.opacity(0.55)))
                        }
                        .buttonStyle(.plain)
                    }
                    Button {
                        draft = TaskItem(title: "", day: day.dayStart)
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "plus.circle.fill")
                            Text("新しい付箋")
                                .font(.system(size: 12.5, weight: .semibold))
                        }
                        .foregroundColor(Theme.accent)
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 2)
                }
            }
            .frame(maxHeight: .infinity)
        }
        .frame(width: 168, alignment: .leading)
    }

    @ViewBuilder
    private var editorCard: some View {
        if let current = draft {
            VStack(spacing: 10) {
                ZStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 8) {
                        TextField("予定を書く", text: titleBinding)
                            .font(.system(size: 19, weight: .semibold, design: .rounded))
                            .foregroundColor(Theme.ink)
                            .padding(.top, 8)
                        TextField("メモ（任意）", text: detailsBinding, axis: .vertical)
                            .font(.system(size: 13, design: .rounded))
                            .foregroundColor(Theme.ink.opacity(0.75))
                            .lineLimit(2)
                        Spacer(minLength: 0)
                        HStack(spacing: 6) {
                            Image(systemName: "folder")
                                .font(.system(size: 11))
                                .foregroundColor(Theme.ink.opacity(0.5))
                            TextField("プロジェクト（任意）", text: projectBinding)
                                .font(.system(size: 12.5))
                                .foregroundColor(Theme.ink)
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, minHeight: 138, alignment: .topLeading)
                    .background(current.color.fill)
                    .shadow(color: .black.opacity(0.18), radius: 7, x: 0, y: 5)
                    .rotationEffect(.degrees(-0.6))

                    PinDot(color: current.color.pin, size: 15)
                        .offset(y: -7)
                }
                .padding(.top, 7)

                HStack(spacing: 10) {
                    HStack(spacing: 7) {
                        ForEach(NoteColor.allCases, id: \.self) { color in
                            Button {
                                draft?.color = color
                            } label: {
                                Circle()
                                    .fill(color.fill)
                                    .frame(width: 21, height: 21)
                                    .overlay(Circle().stroke(current.color == color ? Theme.ink : Theme.line,
                                                               lineWidth: current.color == color ? 2 : 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Spacer()

                    Toggle(isOn: hasTimeBinding) {
                        Image(systemName: "clock")
                            .font(.system(size: 13))
                            .foregroundColor(Theme.muted)
                    }
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .scaleEffect(0.78)
                    .frame(width: 44)

                    if current.minutesOfDay != nil {
                        DatePicker("", selection: timeBinding, displayedComponents: .hourAndMinute)
                            .labelsHidden()
                            .scaleEffect(0.85)
                            .frame(width: 92)
                    }

                    Button {
                        draft?.pinned.toggle()
                    } label: {
                        Image(systemName: current.pinned ? "pin.fill" : "pin")
                            .font(.system(size: 15))
                            .foregroundColor(current.pinned ? Theme.accent : Theme.muted)
                            .frame(width: 32, height: 32)
                            .background(Circle().fill(Theme.bg))
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: 10) {
                    if store.tasks.contains(where: { $0.id == current.id }) {
                        Button(role: .destructive) {
                            store.delete(current)
                            onClose()
                        } label: {
                            Image(systemName: "trash")
                                .foregroundColor(Theme.danger)
                                .frame(width: 36, height: 36)
                                .background(Circle().fill(Theme.danger.opacity(0.10)))
                        }
                        .buttonStyle(.plain)

                        Button {
                            var updated = current
                            updated.done.toggle()
                            store.upsert(updated)
                            draft = updated
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: current.done ? "arrow.uturn.backward" : "checkmark")
                                Text(current.done ? "未完了に戻す" : "完了にする")
                            }
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundColor(Theme.green)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(Theme.green.opacity(0.12)))
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer()

                    Button("閉じる") { onClose() }
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(Theme.muted)

                    Button {
                        save(current)
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "checkmark")
                            Text("保存")
                        }
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 9)
                        .background(Capsule().fill(Theme.accent))
                    }
                    .buttonStyle(.plain)
                    .disabled(current.title.trimmingCharacters(in: .whitespaces).isEmpty)
                    .opacity(current.title.trimmingCharacters(in: .whitespaces).isEmpty ? 0.45 : 1)
                }
            }
            .frame(maxWidth: .infinity)
        } else {
            VStack(spacing: 10) {
                PinDot(size: 20)
                Text("付箋を選ぶか、新しく作ってください")
                    .font(.system(size: 13.5, weight: .medium, design: .rounded))
                    .foregroundColor(Theme.muted)
                Button("閉じる") { onClose() }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Theme.accent)
            }
            .frame(maxWidth: .infinity, minHeight: 220)
        }
    }

    private func save(_ task: TaskItem) {
        var updated = task
        updated.title = task.title.trimmingCharacters(in: .whitespaces)
        updated.project = task.project.trimmingCharacters(in: .whitespaces)
        updated.day = day.dayStart
        store.upsert(updated)
        onClose()
    }

    private var titleBinding: Binding<String> {
        Binding(get: { draft?.title ?? "" }, set: { draft?.title = $0 })
    }

    private var detailsBinding: Binding<String> {
        Binding(get: { draft?.details ?? "" }, set: { draft?.details = $0 })
    }

    private var projectBinding: Binding<String> {
        Binding(get: { draft?.project ?? "" }, set: { draft?.project = $0 })
    }

    private var hasTimeBinding: Binding<Bool> {
        Binding(
            get: { draft?.minutesOfDay != nil },
            set: { draft?.minutesOfDay = $0 ? 9 * 60 : nil }
        )
    }

    private var timeBinding: Binding<Date> {
        Binding(
            get: {
                let m = draft?.minutesOfDay ?? 9 * 60
                return Calendar.current.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: day) ?? day
            },
            set: { date in
                let c = Calendar.current.dateComponents([.hour, .minute], from: date)
                draft?.minutesOfDay = (c.hour ?? 9) * 60 + (c.minute ?? 0)
            }
        )
    }
}
