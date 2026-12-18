import SwiftUI

/// Windows 11 のアプリアイコンに似せて自作したアイコン。
/// 本物素材は公開リポジトリに入れられないため、図形で描く。
struct AppIconView: View {
    let app: AppKind
    var size: CGFloat = 40

    var body: some View {
        ZStack {
            switch app {
            case .edge:
                edgeIcon
            case .explorer:
                explorerIcon
            case .store:
                storeIcon
            case .settings:
                ZStack {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: size * 0.92))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [Color(red: 0.55, green: 0.62, blue: 0.72),
                                         Color(red: 0.32, green: 0.4, blue: 0.52)],
                                startPoint: .top, endPoint: .bottom))
                    Circle()
                        .fill(Color(red: 0.15, green: 0.45, blue: 0.85))
                        .frame(width: size * 0.3, height: size * 0.3)
                }
            case .notepad:
                notepadIcon
            case .paint:
                ZStack {
                    RoundedRectangle(cornerRadius: size * 0.18)
                        .fill(Color.white)
                        .shadow(color: .black.opacity(0.15), radius: 2, y: 1)
                    Image(systemName: "paintpalette.fill")
                        .font(.system(size: size * 0.68))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [Color(red: 0.95, green: 0.45, blue: 0.65),
                                         Color(red: 0.65, green: 0.35, blue: 0.85)],
                                startPoint: .topLeading, endPoint: .bottomTrailing))
                }
                .frame(width: size * 0.92, height: size * 0.92)
            case .recycleBin:
                Image(systemName: "trash")
                    .font(.system(size: size * 0.88, weight: .light))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color(red: 0.75, green: 0.85, blue: 0.95),
                                     Color(red: 0.45, green: 0.6, blue: 0.78)],
                            startPoint: .top, endPoint: .bottom))
            case .thisPC:
                VStack(spacing: size * 0.04) {
                    RoundedRectangle(cornerRadius: size * 0.06)
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 0.35, green: 0.65, blue: 0.95),
                                         Color(red: 0.1, green: 0.35, blue: 0.8)],
                                startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: size * 0.95, height: size * 0.66)
                        .overlay(
                            RoundedRectangle(cornerRadius: size * 0.06)
                                .stroke(Color(red: 0.25, green: 0.3, blue: 0.38),
                                        lineWidth: size * 0.05))
                    Rectangle()
                        .fill(Color(red: 0.35, green: 0.4, blue: 0.48))
                        .frame(width: size * 0.34, height: size * 0.07)
                    Rectangle()
                        .fill(Color(red: 0.35, green: 0.4, blue: 0.48))
                        .frame(width: size * 0.55, height: size * 0.06)
                }
            case .terminal:
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: size * 0.16)
                        .fill(Color(red: 0.08, green: 0.08, blue: 0.1))
                    Text("> _")
                        .font(.system(size: size * 0.34, weight: .bold, design: .monospaced))
                        .foregroundStyle(.white)
                        .padding(size * 0.14)
                }
                .frame(width: size * 0.95, height: size * 0.85)
            case .calculator:
                ZStack {
                    RoundedRectangle(cornerRadius: size * 0.14)
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 0.45, green: 0.52, blue: 0.65),
                                         Color(red: 0.28, green: 0.34, blue: 0.46)],
                                startPoint: .top, endPoint: .bottom))
                    VStack(spacing: size * 0.08) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color.white.opacity(0.9))
                            .frame(width: size * 0.62, height: size * 0.2)
                        LazyVGrid(columns: Array(repeating: GridItem(.fixed(size * 0.14)), count: 3),
                                  spacing: size * 0.07) {
                            ForEach(0..<6, id: \.self) { _ in
                                Circle().fill(Color.white.opacity(0.85))
                                    .frame(width: size * 0.11, height: size * 0.11)
                            }
                        }
                    }
                }
                .frame(width: size * 0.82, height: size * 0.95)
            case .photos:
                ZStack {
                    RoundedRectangle(cornerRadius: size * 0.16)
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 0.55, green: 0.8, blue: 0.98),
                                         Color(red: 0.95, green: 0.65, blue: 0.4)],
                                startPoint: .top, endPoint: .bottom))
                    Circle()
                        .fill(Color.yellow)
                        .frame(width: size * 0.26, height: size * 0.26)
                        .offset(x: size * 0.2, y: -size * 0.2)
                    Path { path in
                        path.move(to: CGPoint(x: 0, y: size * 0.92))
                        path.addLine(to: CGPoint(x: size * 0.36, y: size * 0.45))
                        path.addLine(to: CGPoint(x: size * 0.58, y: size * 0.68))
                        path.addLine(to: CGPoint(x: size * 0.78, y: size * 0.5))
                        path.addLine(to: CGPoint(x: size * 0.92, y: size * 0.92))
                        path.closeSubpath()
                    }
                    .fill(Color(red: 0.25, green: 0.55, blue: 0.4))
                }
                .frame(width: size * 0.92, height: size * 0.92)
                .clipShape(RoundedRectangle(cornerRadius: size * 0.16))
            case .minesweeper:
                ZStack {
                    RoundedRectangle(cornerRadius: size * 0.14)
                        .fill(Color(red: 0.78, green: 0.8, blue: 0.84))
                    Circle()
                        .fill(Color(red: 0.15, green: 0.15, blue: 0.18))
                        .frame(width: size * 0.48, height: size * 0.48)
                    Image(systemName: "flag.fill")
                        .font(.system(size: size * 0.4))
                        .foregroundStyle(.red)
                        .offset(x: size * 0.14, y: -size * 0.14)
                }
                .frame(width: size * 0.92, height: size * 0.92)
            }
        }
        .frame(width: size, height: size)
    }

    private var edgeIcon: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [Color(red: 0.1, green: 0.75, blue: 0.65),
                                 Color(red: 0.05, green: 0.45, blue: 0.9),
                                 Color(red: 0.05, green: 0.3, blue: 0.75)],
                        startPoint: .topLeading, endPoint: .bottomTrailing))
            Ellipse()
                .fill(Color.white.opacity(0.92))
                .frame(width: size * 0.95, height: size * 0.42)
                .rotationEffect(.degrees(-18))
                .offset(x: -size * 0.08, y: size * 0.16)
            Ellipse()
                .fill(Color(red: 0.05, green: 0.5, blue: 0.85))
                .frame(width: size * 0.8, height: size * 0.34)
                .rotationEffect(.degrees(-18))
                .offset(x: size * 0.04, y: size * 0.24)
        }
        .frame(width: size * 0.95, height: size * 0.95)
        .clipShape(Circle())
    }

    private var explorerIcon: some View {
        ZStack(alignment: .bottom) {
            // フォルダ背面とタブ
            Path { path in
                let w = size, h = size
                path.move(to: CGPoint(x: w * 0.04, y: h * 0.22))
                path.addLine(to: CGPoint(x: w * 0.4, y: h * 0.22))
                path.addLine(to: CGPoint(x: w * 0.5, y: h * 0.34))
                path.addLine(to: CGPoint(x: w * 0.96, y: h * 0.34))
                path.addLine(to: CGPoint(x: w * 0.96, y: h * 0.86))
                path.addLine(to: CGPoint(x: w * 0.04, y: h * 0.86))
                path.closeSubpath()
            }
            .fill(Color(red: 0.92, green: 0.68, blue: 0.2))
            // 前面
            Path { path in
                let w = size, h = size
                path.move(to: CGPoint(x: w * 0.04, y: h * 0.42))
                path.addLine(to: CGPoint(x: w * 0.96, y: h * 0.42))
                path.addLine(to: CGPoint(x: w * 0.9, y: h * 0.9))
                path.addLine(to: CGPoint(x: w * 0.1, y: h * 0.9))
                path.closeSubpath()
            }
            .fill(
                LinearGradient(
                    colors: [Color(red: 1.0, green: 0.85, blue: 0.4),
                             Color(red: 0.98, green: 0.72, blue: 0.22)],
                    startPoint: .top, endPoint: .bottom))
            // 青いクリップ
            Rectangle()
                .fill(Color(red: 0.15, green: 0.45, blue: 0.85))
                .frame(width: size * 0.5, height: size * 0.09)
                .offset(y: -size * 0.02)
        }
        .frame(width: size, height: size)
    }

    private var storeIcon: some View {
        ZStack {
            Path { path in
                let w = size, h = size
                path.move(to: CGPoint(x: w * 0.16, y: h * 0.3))
                path.addLine(to: CGPoint(x: w * 0.84, y: h * 0.3))
                path.addLine(to: CGPoint(x: w * 0.9, y: h * 0.92))
                path.addLine(to: CGPoint(x: w * 0.1, y: h * 0.92))
                path.closeSubpath()
            }
            .fill(
                LinearGradient(
                    colors: [Color.white, Color(red: 0.85, green: 0.9, blue: 0.97)],
                    startPoint: .top, endPoint: .bottom))
            .shadow(color: .black.opacity(0.18), radius: 2, y: 1)
            // 取っ手
            Path { path in
                path.addArc(center: CGPoint(x: size * 0.5, y: size * 0.32),
                            radius: size * 0.2,
                            startAngle: .degrees(180), endAngle: .degrees(0),
                            clockwise: false)
            }
            .stroke(Color(red: 0.4, green: 0.5, blue: 0.65), lineWidth: size * 0.06)
            WindowsLogo(size: size * 0.42)
                .offset(y: size * 0.14)
        }
        .frame(width: size, height: size)
    }

    private var notepadIcon: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: size * 0.1)
                .fill(Color.white)
                .shadow(color: .black.opacity(0.18), radius: 2, y: 1)
            VStack(alignment: .leading, spacing: size * 0.09) {
                Rectangle()
                    .fill(Color(red: 0.15, green: 0.5, blue: 0.9))
                    .frame(width: size * 0.55, height: size * 0.09)
                ForEach(0..<3, id: \.self) { _ in
                    Rectangle()
                        .fill(Color(red: 0.55, green: 0.7, blue: 0.9))
                        .frame(width: size * 0.58, height: size * 0.06)
                }
            }
            .padding(size * 0.16)
        }
        .frame(width: size * 0.8, height: size * 0.95)
    }
}
