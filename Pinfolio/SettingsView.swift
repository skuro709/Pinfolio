import SwiftUI
import UIKit
import WidgetKit
import UserNotifications

struct SettingsView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var engine: FocusEngine
    @EnvironmentObject var settings: AppSettings
    var onClose: () -> Void

    @State private var section: Int = 0
    @State private var confirmAction: Int = 0
    @State private var iconMessage: String? = nil

    private let sections = [
        ("テーマ", "paintpalette"),
        ("表示", "calendar"),
        ("集中タイマー", "timer"),
        ("アイコン", "app.badge"),
        ("ウィジェット", "rectangle.3.group"),
        ("データ", "tray.full"),
        ("使い方", "questionmark.circle"),
        ("情報", "info.circle")
    ]

    var body: some View {
        GeometryReader { geo in
            if geo.size.height > geo.size.width {
                VStack(spacing: 10) {
                    PaperCard {
                        VStack(alignment: .leading, spacing: 8) {
                            headerRow
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(Array(sections.enumerated()), id: \.offset) { index, item in
                                        menuButton(index: index, item: item, compact: true)
                                    }
                                }
                            }
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    detailCard
                }
            } else {
                HStack(spacing: 14) {
                    PaperCard {
                        VStack(alignment: .leading, spacing: 4) {
                            headerRow
                                .padding(.bottom, 8)
                            ScrollView(showsIndicators: false) {
                                VStack(alignment: .leading, spacing: 4) {
                                    ForEach(Array(sections.enumerated()), id: \.offset) { index, item in
                                        menuButton(index: index, item: item, compact: false)
                                    }
                                }
                            }
                            Spacer(minLength: 4)
                            Text("バージョン \(versionText)")
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundColor(Theme.muted)
                                .padding(.leading, 8)
                        }
                        .padding(14)
                        .frame(width: 176, alignment: .leading)
                        .frame(maxHeight: .infinity, alignment: .top)
                    }
                    detailCard
                }
            }
        }
        .confirmationDialog(confirmTitle, isPresented: confirmBinding, titleVisibility: .visible) {
            Button(confirmButton, role: .destructive) { runConfirm() }
            Button("キャンセル", role: .cancel) { confirmAction = 0 }
        } message: {
            Text(confirmMessage)
        }
        .alert("アイコン", isPresented: iconAlertBinding) {
            Button("OK") { iconMessage = nil }
        } message: {
            Text(iconMessage ?? "")
        }
    }

    private var headerRow: some View {
        HStack(spacing: 8) {
            Button {
                onClose()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(Theme.ink)
                    .frame(width: 30, height: 30)
                    .background(Circle().fill(Theme.bg))
            }
            .buttonStyle(.plain)
            Text("設定")
                .font(.system(size: 19, weight: .bold, design: .serif))
                .foregroundColor(Theme.ink)
            Spacer()
            Text("バージョン \(versionText)")
                .font(.system(size: 11, design: .monospaced))
                .foregroundColor(Theme.muted)
        }
    }

    private func menuButton(index: Int, item: (String, String), compact: Bool) -> some View {
        Button {
            section = index
        } label: {
            HStack(spacing: compact ? 6 : 9) {
                Image(systemName: item.1)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(section == index ? .white : Theme.accent)
                    .frame(width: 26, height: 26)
                    .background(RoundedRectangle(cornerRadius: 7)
                        .fill(section == index ? Theme.accent : Theme.accent.opacity(0.13)))
                Text(item.0)
                    .font(.system(size: 13.5, weight: section == index ? .bold : .medium))
                    .foregroundColor(Theme.ink)
                    .lineLimit(1)
                    .fixedSize()
                if !compact {
                    Spacer()
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(RoundedRectangle(cornerRadius: 10)
                .fill(section == index ? Theme.accent.opacity(0.12) : Color.clear))
        }
        .buttonStyle(.plain)
    }

    private var detailCard: some View {
        PaperCard {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    switch section {
                    case 0: themeSection
                    case 1: displaySection
                    case 2: focusSection
                    case 3: iconSection
                    case 4: widgetSection
                    case 5: dataSection
                    case 6: helpSection
                    default: infoSection
                    }
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var versionText: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }

    private func heading(_ text: String, _ note: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(text)
                .font(.system(size: 18, weight: .bold, design: .serif))
                .foregroundColor(Theme.ink)
            Text(note)
                .font(.system(size: 12))
                .foregroundColor(Theme.muted)
        }
    }

    private var themeSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            heading("テーマカラー", "ボタンやダイヤル、今日の印などの色が変わります。付箋の色はそのままです。")
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 118), spacing: 12)], spacing: 12) {
                ForEach(Accent.allCases, id: \.self) { accent in
                    Button {
                        settings.accentName = accent.rawValue
                    } label: {
                        VStack(spacing: 8) {
                            ZStack {
                                Circle().fill(accent.color).frame(width: 44, height: 44)
                                Capsule().fill(Color.white)
                                    .frame(width: 3, height: 15)
                                    .offset(y: -8)
                                    .rotationEffect(.degrees(50))
                                if settings.accentName == accent.rawValue {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 17))
                                        .foregroundColor(Theme.ink)
                                        .background(Circle().fill(Color.white))
                                        .offset(x: 17, y: 17)
                                }
                            }
                            Text(accent.label)
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundColor(Theme.ink)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 92)
                        .background(RoundedRectangle(cornerRadius: 12)
                            .fill(settings.accentName == accent.rawValue ? accent.color.opacity(0.14) : Theme.bg.opacity(0.6)))
                        .overlay(RoundedRectangle(cornerRadius: 12)
                            .stroke(settings.accentName == accent.rawValue ? accent.color : Theme.line,
                                    lineWidth: settings.accentName == accent.rawValue ? 2 : 1))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var displaySection: some View {
        VStack(alignment: .leading, spacing: 14) {
            heading("表示", "カレンダーと週間ページの並びを決めます。")
            row(title: "週の始まり", note: "カレンダーの左端の曜日です") {
                Picker("", selection: $settings.weekStartsMonday) {
                    Text("月曜日").tag(true)
                    Text("日曜日").tag(false)
                }
                .pickerStyle(.segmented)
                .frame(width: 190)
            }
            row(title: "画面の向き", note: "起動時は横画面で、端末を回すと縦画面にもなります") {
                Text("横・縦対応")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(Theme.muted)
            }
        }
    }

    private var focusSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            heading("集中タイマー", "ダイヤルの最初の時間と、終わったときの知らせ方です。")
            VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("最初の時間")
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundColor(Theme.ink)
                    Text("アプリを開いたときのダイヤルの位置です")
                        .font(.system(size: 11.5))
                        .foregroundColor(Theme.muted)
                }
                HStack(spacing: 6) {
                    ForEach([5, 15, 25, 45, 60], id: \.self) { m in
                        Button("\(m)分") {
                            settings.defaultFocusMinutes = m
                            if !engine.running && !engine.started {
                                engine.setMinutes(m)
                            }
                        }
                        .font(.system(size: 12, weight: .semibold))
                        .lineLimit(1)
                        .fixedSize()
                        .foregroundColor(settings.defaultFocusMinutes == m ? .white : Theme.ink)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(settings.defaultFocusMinutes == m ? Theme.accent : Theme.bg))
                        .buttonStyle(.plain)
                    }
                    Spacer(minLength: 0)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.bg.opacity(0.55)))
            row(title: "振動で知らせる", note: "集中が終わったときに震えます") {
                Toggle("", isOn: $settings.haptics).labelsHidden()
            }
            row(title: "音で知らせる", note: "アプリを閉じていても、終わったときに通知で知らせます") {
                Toggle("", isOn: $settings.sound).labelsHidden()
                    .onChange(of: settings.sound) { on in
                        if on {
                            UNUserNotificationCenter.current()
                                .requestAuthorization(options: [.alert, .sound]) { _, _ in }
                        }
                    }
            }
        }
    }

    private var iconSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            heading("アプリアイコン", "ホーム画面のアイコンの色を選べます。")
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 118), spacing: 12)], spacing: 12) {
                ForEach(iconChoices, id: \.name) { choice in
                    Button {
                        setIcon(choice)
                    } label: {
                        VStack(spacing: 8) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 14).fill(Theme.paper)
                                    .frame(width: 58, height: 58)
                                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line, lineWidth: 1))
                                Circle().fill(choice.color).frame(width: 26, height: 26)
                                    .offset(x: 8, y: -9)
                                Image(systemName: "mountain.2.fill")
                                    .font(.system(size: 30))
                                    .foregroundColor(Color(red: 0.20, green: 0.28, blue: 0.42))
                                    .offset(y: 9)
                                PinDot(color: choice.color, size: 13)
                                    .offset(x: -17, y: -18)
                            }
                            Text(choice.label)
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundColor(Theme.ink)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.bg.opacity(0.6)))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
            Text("アイコンの切り替えが使えない場合は、その旨を表示します。")
                .font(.system(size: 11.5))
                .foregroundColor(Theme.muted)
        }
    }

    private struct IconChoice {
        var name: String?
        var label: String
        var color: Color
    }

    private var iconChoices: [IconChoice] {
        [
            IconChoice(name: nil, label: "オレンジ", color: Accent.orange.color),
            IconChoice(name: "AppIconGreen", label: "グリーン", color: Accent.green.color),
            IconChoice(name: "AppIconBlue", label: "ブルー", color: Accent.blue.color),
            IconChoice(name: "AppIconPurple", label: "パープル", color: Accent.purple.color)
        ]
    }

    private func setIcon(_ choice: IconChoice) {
        guard UIApplication.shared.supportsAlternateIcons else {
            iconMessage = "この環境ではアイコンを切り替えられませんでした。"
            return
        }
        // 成功時はシステム側の確認が出るので、ここでは失敗したときだけ知らせる
        UIApplication.shared.setAlternateIconName(choice.name) { error in
            if error != nil {
                DispatchQueue.main.async {
                    iconMessage = "アイコンを切り替えられませんでした。"
                }
            }
        }
    }

    private var iconAlertBinding: Binding<Bool> {
        Binding(get: { iconMessage != nil }, set: { if !$0 { iconMessage = nil } })
    }

    private var widgetSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            heading("ホーム画面ウィジェット", "ホーム画面を長押しして「＋」からPinfolioを選ぶと置けます。")
            helpRow("calendar", "今日の予定（中・大）", "今日の予定と進み具合を表示します。")
            helpRow("calendar", "カレンダー（大）", "今月のカレンダーに、予定のある日へ付箋の印が付きます。テーマカラーと週の始まりも反映されます。")
            helpRow("pin", "付箋（中）", "ピン留めした次の予定が付箋の形で表示されます。")
            helpRow("timer", "集中タイマー（小）", "ダイヤルと残り時間を表示します。")
            helpRow("note.text", "今週の予定（中）", "1週間の予定を曜日ごとに表示します。")
            row(title: "表示を更新", note: "予定を変えたのにウィジェットが古いときに押してください") {
                Button {
                    store.save()
                    WidgetCenter.shared.reloadAllTimelines()
                } label: {
                    Text("今すぐ更新")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(Theme.accent))
                }
                .buttonStyle(.plain)
            }
            Text("ウィジェットに予定が出ない場合は、アプリを一度開いてから、ホーム画面でウィジェットを置き直してください。")
                .font(.system(size: 11.5))
                .foregroundColor(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var dataSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            heading("データ", "予定と集中の記録はこの端末の中だけに保存されます。")
            row(title: "予定", note: "ピン留め \(store.tasks.filter { $0.pinned }.count) 件、完了 \(store.tasks.filter { $0.done }.count) 件") {
                Text("\(store.tasks.count) 件")
                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                    .foregroundColor(Theme.ink)
            }
            row(title: "集中の記録", note: "完了した集中の履歴です") {
                Text("\(store.sessions.count) 件")
                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                    .foregroundColor(Theme.ink)
            }
            row(title: "保存データの大きさ", note: "予定と記録を合わせた大きさです") {
                Text(store.dataSizeText)
                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                    .foregroundColor(Theme.ink)
            }
            Divider()
            HStack(spacing: 10) {
                dangerButton("予定をすべて削除") { confirmAction = 1 }
                dangerButton("集中の記録を削除") { confirmAction = 2 }
                Button {
                    confirmAction = 3
                } label: {
                    Text("サンプルの予定に戻す")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundColor(Theme.ink)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(Capsule().fill(Theme.bg))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func dangerButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundColor(Theme.danger)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(Capsule().fill(Theme.danger.opacity(0.10)))
        }
        .buttonStyle(.plain)
    }

    private var confirmBinding: Binding<Bool> {
        Binding(get: { confirmAction != 0 }, set: { if !$0 { confirmAction = 0 } })
    }

    private var confirmTitle: String {
        switch confirmAction {
        case 1: return "予定をすべて削除しますか"
        case 2: return "集中の記録を削除しますか"
        default: return "サンプルの予定に戻しますか"
        }
    }

    private var confirmMessage: String {
        switch confirmAction {
        case 1: return "すべての予定が消えます。元には戻せません。"
        case 2: return "完了した集中の履歴が消えます。"
        default: return "今の予定はサンプルの予定に置き換わります。"
        }
    }

    private var confirmButton: String {
        confirmAction == 3 ? "戻す" : "削除する"
    }

    private func runConfirm() {
        switch confirmAction {
        case 1: store.clearTasks()
        case 2: store.clearSessions()
        case 3: store.restoreSeed()
        default: break
        }
        confirmAction = 0
    }

    private var helpSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            heading("使い方", "紙の手帳に付箋を貼る感覚で予定を置けます。")
            helpRow("calendar", "Calendar",
                    "月ごとの手帳です。日をタップするとその日が大きく開き、付箋の色・時刻・ピン留めを変えられます。左右に払うと、ページを破るように月が変わります。右側には選んだ日の予定と集中タイマーが出ます。")
            helpRow("note.text", "Week",
                    "見開きの週間ページです。チェックで完了にでき、＋からその日の予定を足せます。右下に今週の進み具合が出ます。")
            helpRow("pin", "Pinboard",
                    "コルクボードに付箋が貼られます。ピン留めした予定だけ、すべて、完了したもの、で切り替えられ、プロジェクトでも絞り込めます。付箋を長押しすると完了・ピン・削除ができます。")
            helpRow("timer", "Focus",
                    "赤いダイヤルを回して集中する時間を決め、取り組む予定を選んで始めます。終わると記録に残ります。")
            helpRow("magnifyingglass", "検索",
                    "右上の虫眼鏡から、予定・メモ・プロジェクトで探せます。")
        }
    }

    private func helpRow(_ icon: String, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(Theme.accent)
                .frame(width: 30, height: 30)
                .background(RoundedRectangle(cornerRadius: 8).fill(Theme.accent.opacity(0.13)))
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundColor(Theme.ink)
                Text(text)
                    .font(.system(size: 12.5))
                    .foregroundColor(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var infoSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            heading("情報", "Pinfolio \(versionText)")
            if !AppConfig.repositoryURL.isEmpty {
                linkCard(icon: "chevron.left.forwardslash.chevron.right",
                         title: "リポジトリ", note: "最新版と変更内容",
                         url: AppConfig.repositoryURL)
            }
            if !AppConfig.communityURL.isEmpty {
                linkCard(icon: "bubble.left.and.bubble.right",
                         title: "Discord", note: "要望・不具合の連絡先",
                         url: AppConfig.communityURL)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("ライセンス")
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundColor(Theme.ink)
                Text("このアプリの再配布は認めていません。詳しくは同梱のライセンス文書を確認してください。")
                    .font(.system(size: 12.5))
                    .foregroundColor(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.bg.opacity(0.6)))
        }
    }

    private func linkCard(icon: String, title: String, note: String, url: String) -> some View {
        Button {
            if let link = URL(string: url) {
                UIApplication.shared.open(link)
            }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 36, height: 36)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Theme.ink))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(Theme.ink)
                    Text(note)
                        .font(.system(size: 11.5))
                        .foregroundColor(Theme.muted)
                }
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(Theme.muted)
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.bg.opacity(0.6)))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func row<Content: View>(title: String, note: String, @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundColor(Theme.ink)
                Text(note)
                    .font(.system(size: 11.5))
                    .foregroundColor(Theme.muted)
            }
            Spacer()
            content()
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.bg.opacity(0.55)))
    }
}
