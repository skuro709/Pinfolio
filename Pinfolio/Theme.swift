import SwiftUI
import AVFoundation
import UIKit

enum Theme {
    static let bg = Color(red: 0.94, green: 0.91, blue: 0.84)
    static let paper = Color(red: 1.00, green: 0.99, blue: 0.95)
    static let ink = Color(red: 0.13, green: 0.19, blue: 0.23)
    static let muted = Color(red: 0.45, green: 0.48, blue: 0.47)
    static let danger = Color(red: 0.89, green: 0.23, blue: 0.18)

    // テーマカラー（既定はオレンジ）
    static var accent: Color { Accent.current.color }
    static var accentDark: Color { Accent.current.dark }
    static let green = Color(red: 0.12, green: 0.30, blue: 0.23)
    static let line = Color(red: 0.85, green: 0.82, blue: 0.74)
    static let cork = Color(red: 0.76, green: 0.57, blue: 0.38)
}

struct SpiralRings: View {
    var count: Int = 14
    var vertical: Bool = false

    var body: some View {
        Group {
            if vertical {
                VStack(spacing: 0) { rings }
            } else {
                HStack(spacing: 0) { rings }
            }
        }
    }

    private var rings: some View {
        ForEach(0..<count, id: \.self) { _ in
            ZStack {
                Capsule()
                    .stroke(Color(red: 0.35, green: 0.36, blue: 0.38), lineWidth: 1.6)
                    .frame(width: vertical ? 16 : 7, height: vertical ? 7 : 16)
                Circle()
                    .fill(Theme.bg)
                    .frame(width: 4, height: 4)
                    .offset(x: vertical ? -7 : 0, y: vertical ? 0 : -7)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

// 山と太陽とロープウェイの見出し絵。季節で色とモチーフが変わる
struct HeaderArt: View {
    var month: Int = Calendar.current.component(.month, from: Date())

    private var season: Int { (month % 12) / 3 } // 0冬 1春 2夏 3秋

    private var sky: [Color] {
        switch season {
        case 1: return [Color(red: 0.99, green: 0.90, blue: 0.90), Color(red: 0.98, green: 0.82, blue: 0.84)]
        case 2: return [Color(red: 0.82, green: 0.92, blue: 0.98), Color(red: 0.66, green: 0.85, blue: 0.95)]
        case 3: return [Color(red: 0.99, green: 0.88, blue: 0.72), Color(red: 0.97, green: 0.74, blue: 0.55)]
        default: return [Color(red: 0.90, green: 0.93, blue: 0.98), Color(red: 0.78, green: 0.85, blue: 0.95)]
        }
    }

    private var mountainFar: Color {
        switch season {
        case 1: return Color(red: 0.45, green: 0.52, blue: 0.62)
        case 2: return Color(red: 0.16, green: 0.42, blue: 0.38)
        case 3: return Color(red: 0.48, green: 0.30, blue: 0.28)
        default: return Color(red: 0.35, green: 0.45, blue: 0.62)
        }
    }

    private var mountainNear: Color {
        switch season {
        case 1: return Color(red: 0.58, green: 0.66, blue: 0.74)
        case 2: return Color(red: 0.24, green: 0.55, blue: 0.42)
        case 3: return Color(red: 0.66, green: 0.40, blue: 0.26)
        default: return Color(red: 0.52, green: 0.62, blue: 0.78)
        }
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            ZStack {
                LinearGradient(colors: sky, startPoint: .top, endPoint: .bottom)

                Circle()
                    .fill(season == 0 ? Color(red: 0.98, green: 0.80, blue: 0.55) : Theme.accent)
                    .frame(width: h * 0.95, height: h * 0.95)
                    .position(x: w * 0.63, y: h * 0.52)

                mountain(points: [(0.30, 1.0), (0.48, 0.18), (0.56, 0.42), (0.64, 0.10), (0.84, 1.0)],
                         w: w, h: h, color: mountainFar)
                mountain(points: [(0.44, 1.0), (0.58, 0.34), (0.66, 0.52), (0.74, 0.30), (0.92, 1.0)],
                         w: w, h: h, color: mountainNear)
                // 雪は冬と春先だけ
                if season == 0 || season == 1 {
                    mountain(points: [(0.615, 0.24), (0.64, 0.10), (0.668, 0.25), (0.648, 0.20), (0.632, 0.27)],
                             w: w, h: h, color: .white)
                    mountain(points: [(0.462, 0.30), (0.48, 0.18), (0.50, 0.31), (0.486, 0.26), (0.474, 0.33)],
                             w: w, h: h, color: .white)
                }

                // ロープウェイの線
                Path { p in
                    p.move(to: CGPoint(x: w * 0.70, y: h * 0.06))
                    p.addLine(to: CGPoint(x: w * 1.0, y: h * 0.42))
                }
                .stroke(Theme.ink.opacity(0.55), lineWidth: 1.2)

                // ゴンドラ
                VStack(spacing: 0) {
                    Rectangle().fill(Theme.ink).frame(width: 2, height: h * 0.16)
                    ZStack {
                        RoundedRectangle(cornerRadius: 3).fill(Theme.accent)
                        HStack(spacing: 2) {
                            ForEach(0..<3, id: \.self) { _ in
                                RoundedRectangle(cornerRadius: 1)
                                    .fill(Color.white.opacity(0.9))
                                    .frame(width: h * 0.13, height: h * 0.16)
                            }
                        }
                        .offset(y: -h * 0.06)
                    }
                    .frame(width: h * 0.62, height: h * 0.42)
                }
                .position(x: w * 0.855, y: h * 0.48)

                // 季節のモチーフ
                seasonalMotif(w: w, h: h)

                // 鳥
                ForEach(0..<3, id: \.self) { i in
                    Bird()
                        .stroke(Theme.ink.opacity(0.7), lineWidth: 1.4)
                        .frame(width: 14, height: 6)
                        .position(x: w * (0.34 + Double(i) * 0.045), y: h * (0.20 + Double(i % 2) * 0.10))
                }
            }
            .clipped()
        }
    }

    @ViewBuilder
    private func seasonalMotif(w: CGFloat, h: CGFloat) -> some View {
        switch season {
        case 1:
            // 桜の花びら
            ForEach(0..<14, id: \.self) { i in
                Ellipse()
                    .fill(Color(red: 0.99, green: 0.72, blue: 0.82).opacity(0.85))
                    .frame(width: 7, height: 5)
                    .rotationEffect(.degrees(Double(i * 37 % 180)))
                    .position(x: w * (0.06 + Double(i % 7) * 0.13),
                              y: h * (0.15 + Double(i / 7) * 0.45 + Double(i % 3) * 0.08))
            }
            // 桜の木
            ZStack {
                Rectangle().fill(Color(red: 0.35, green: 0.24, blue: 0.18))
                    .frame(width: 4, height: h * 0.34)
                    .offset(y: h * 0.17)
                ForEach(0..<5, id: \.self) { i in
                    Circle()
                        .fill(Color(red: 0.98, green: 0.76, blue: 0.85).opacity(0.95))
                        .frame(width: h * 0.30, height: h * 0.30)
                        .offset(x: CGFloat(i % 3 - 1) * h * 0.16,
                                y: CGFloat(i / 3) * h * 0.14 - h * 0.08)
                }
            }
            .position(x: w * 0.10, y: h * 0.62)
        case 2:
            // 入道雲
            ForEach(0..<2, id: \.self) { c in
                ZStack {
                    ForEach(0..<4, id: \.self) { i in
                        Circle().fill(Color.white.opacity(0.95))
                            .frame(width: h * (0.30 + Double(i % 2) * 0.14),
                                   height: h * (0.30 + Double(i % 2) * 0.14))
                            .offset(x: CGFloat(i) * h * 0.20, y: CGFloat(i % 2) * -h * 0.08)
                    }
                }
                .position(x: w * (0.14 + Double(c) * 0.30), y: h * (0.26 + Double(c) * 0.10))
            }
        case 3:
            // 紅葉
            ForEach(0..<12, id: \.self) { i in
                Image(systemName: "leaf.fill")
                    .font(.system(size: 9))
                    .foregroundColor(i % 2 == 0
                        ? Color(red: 0.85, green: 0.32, blue: 0.14)
                        : Color(red: 0.92, green: 0.55, blue: 0.16))
                    .rotationEffect(.degrees(Double(i * 53 % 180)))
                    .position(x: w * (0.06 + Double(i % 6) * 0.15),
                              y: h * (0.18 + Double(i / 6) * 0.42 + Double(i % 3) * 0.07))
            }
        default:
            // 雪
            ForEach(0..<18, id: \.self) { i in
                Circle().fill(Color.white.opacity(0.95))
                    .frame(width: i % 3 == 0 ? 5 : 3.5, height: i % 3 == 0 ? 5 : 3.5)
                    .position(x: w * (0.04 + Double(i % 9) * 0.11),
                              y: h * (0.12 + Double(i / 9) * 0.40 + Double(i % 4) * 0.06))
            }
        }
    }

    private func mountain(points: [(Double, Double)], w: CGFloat, h: CGFloat, color: Color) -> some View {
        Path { p in
            for (i, pt) in points.enumerated() {
                let cg = CGPoint(x: w * pt.0, y: h * pt.1)
                if i == 0 { p.move(to: cg) } else { p.addLine(to: cg) }
            }
            p.closeSubpath()
        }
        .fill(color)
    }
}

struct Bird: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.midY))
        p.addQuadCurve(to: CGPoint(x: rect.midX, y: rect.midY),
                       control: CGPoint(x: rect.minX + rect.width * 0.25, y: rect.minY))
        p.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.midY),
                       control: CGPoint(x: rect.minX + rect.width * 0.75, y: rect.minY))
        return p
    }
}

struct PinDot: View {
    var color: Color = Theme.accent
    var size: CGFloat = 11

    var body: some View {
        ZStack {
            Circle().fill(color)
            Circle().fill(Color.white.opacity(0.55))
                .frame(width: size * 0.38, height: size * 0.38)
                .offset(x: -size * 0.18, y: -size * 0.18)
        }
        .frame(width: size, height: size)
        .shadow(color: .black.opacity(0.30), radius: 1.5, x: 0, y: 1.5)
    }
}

struct CheckBox: View {
    var done: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: 4)
                    .stroke(done ? Theme.green : Theme.muted.opacity(0.7), lineWidth: 1.4)
                    .background(RoundedRectangle(cornerRadius: 4).fill(done ? Theme.green : Color.clear))
                    .frame(width: 17, height: 17)
                if done {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white)
                }
            }
        }
        .buttonStyle(.plain)
    }
}

struct StickyNote: View {
    var task: TaskItem
    var compact: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: compact ? 1 : 4) {
            HStack(alignment: .top, spacing: 4) {
                Text(task.title)
                    .font(.system(size: compact ? 9.5 : 14, weight: .semibold, design: .rounded))
                    .foregroundColor(Theme.ink)
                    .strikethrough(task.done)
                    .lineLimit(compact ? 1 : 3)
                Spacer(minLength: 0)
                if !compact, let t = task.timeText {
                    Text(t)
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundColor(Theme.ink.opacity(0.55))
                }
            }
            if !compact && !task.details.isEmpty {
                Text(task.details)
                    .font(.system(size: 11, design: .rounded))
                    .foregroundColor(Theme.ink.opacity(0.65))
                    .lineLimit(3)
            }
            if !compact {
                Spacer(minLength: 0)
                HStack {
                    if !task.project.isEmpty {
                        Text(task.project)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(Theme.ink.opacity(0.55))
                    }
                    Spacer()
                    Text(task.day.text("M/d"))
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(Theme.ink.opacity(0.45))
                    if task.done {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 13))
                            .foregroundColor(Theme.green)
                    }
                }
            }
        }
        .padding(compact ? 4 : 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(
            ZStack(alignment: .bottomTrailing) {
                task.color.fill
                // 折れた角
                Path { p in
                    let s: CGFloat = compact ? 8 : 16
                    p.move(to: CGPoint(x: 0, y: s))
                    p.addLine(to: CGPoint(x: s, y: s))
                    p.addLine(to: CGPoint(x: s, y: 0))
                    p.closeSubpath()
                }
                .fill(Color.white.opacity(0.45))
                .frame(width: compact ? 8 : 16, height: compact ? 8 : 16)
            }
        )
        .overlay(alignment: .top) {
            if task.pinned {
                PinDot(color: task.color.pin, size: compact ? 8 : 12)
                    .offset(y: compact ? -4 : -6)
            }
        }
        .shadow(color: .black.opacity(0.18), radius: compact ? 2 : 5, x: 0, y: compact ? 1.5 : 4)
        .opacity(task.done && !compact ? 0.75 : 1)
    }
}

struct PaperCard<Content: View>: View {
    var radius: CGFloat = 14
    @ViewBuilder var content: Content

    var body: some View {
        content
            .background(RoundedRectangle(cornerRadius: radius).fill(Theme.paper))
            .overlay(RoundedRectangle(cornerRadius: radius).stroke(Theme.line, lineWidth: 1))
            .shadow(color: .black.opacity(0.10), radius: 8, x: 0, y: 3)
    }
}

// ページをめくる音
enum PaperSound {
    private static var player: AVAudioPlayer?

    static func play() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        guard let url = Bundle.main.url(forResource: "paper", withExtension: "wav") else { return }
        player = try? AVAudioPlayer(contentsOf: url)
        player?.volume = 0.7
        player?.play()
    }
}
