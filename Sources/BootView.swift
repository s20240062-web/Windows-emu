import SwiftUI
import UIKit

/// Windows 11 Bloom 風の壁紙（似せて自作）。
/// 設定から自分の画像（本物壁紙など）を選ぶとそちらを表示する。
struct WallpaperView: View {
    var customImage: UIImage? = nil

    var body: some View {
        GeometryReader { geo in
            if let customImage {
                Image(uiImage: customImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
            } else {
                bloom(in: geo.size)
            }
        }
        .ignoresSafeArea()
    }

    private func bloom(in size: CGSize) -> some View {
        let cx = size.width * 0.56
        let cy = size.height * 0.5
        return ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.82, green: 0.89, blue: 0.97),
                    Color(red: 0.68, green: 0.8, blue: 0.94),
                    Color(red: 0.6, green: 0.74, blue: 0.92),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            // 布の花びら状の折り目。ぼかさず、グラデーションと影で立体感を出す
            petal(angle: -70, length: 0.52, width: 0.3,
                  colors: [Color(red: 0.45, green: 0.7, blue: 1.0),
                           Color(red: 0.08, green: 0.4, blue: 0.92)],
                  in: size, cx: cx, cy: cy)
            petal(angle: -25, length: 0.58, width: 0.34,
                  colors: [Color(red: 0.25, green: 0.6, blue: 1.0),
                           Color(red: 0.04, green: 0.3, blue: 0.85)],
                  in: size, cx: cx, cy: cy)
            petal(angle: 25, length: 0.55, width: 0.32,
                  colors: [Color(red: 0.15, green: 0.5, blue: 0.98),
                           Color(red: 0.02, green: 0.2, blue: 0.7)],
                  in: size, cx: cx, cy: cy)
            petal(angle: 75, length: 0.5, width: 0.3,
                  colors: [Color(red: 0.08, green: 0.38, blue: 0.9),
                           Color(red: 0.01, green: 0.14, blue: 0.58)],
                  in: size, cx: cx, cy: cy)
            petal(angle: 130, length: 0.52, width: 0.3,
                  colors: [Color(red: 0.3, green: 0.62, blue: 1.0),
                           Color(red: 0.05, green: 0.32, blue: 0.85)],
                  in: size, cx: cx, cy: cy)
            petal(angle: 175, length: 0.48, width: 0.28,
                  colors: [Color(red: 0.55, green: 0.78, blue: 1.0),
                           Color(red: 0.12, green: 0.45, blue: 0.95)],
                  in: size, cx: cx, cy: cy)
            // 中心の渦
            Ellipse()
                .fill(
                    RadialGradient(
                        colors: [Color(red: 0.02, green: 0.18, blue: 0.62),
                                 Color(red: 0.1, green: 0.42, blue: 0.92)],
                        center: .center, startRadius: 4,
                        endRadius: size.width * 0.16))
                .frame(width: size.width * 0.3, height: size.height * 0.34)
                .rotationEffect(.degrees(-30))
                .position(x: cx, y: cy)
                .shadow(color: .black.opacity(0.25), radius: 18, x: 0, y: 8)
        }
        .drawingGroup()
    }

    private func petal(angle: Double, length: CGFloat, width: CGFloat,
                       colors: [Color], in size: CGSize,
                       cx: CGFloat, cy: CGFloat) -> some View {
        let w = size.width * width
        let h = size.height * length
        let radians = angle * .pi / 180
        let offsetX = CGFloat(cos(radians)) * h * 0.32
        let offsetY = CGFloat(sin(radians)) * h * 0.32
        return Ellipse()
            .fill(
                LinearGradient(colors: colors,
                               startPoint: .top, endPoint: .bottom))
            .frame(width: w, height: h)
            .overlay(
                Ellipse()
                    .stroke(Color.white.opacity(0.35), lineWidth: 1.5)
                    .blur(radius: 1)
            )
            .rotationEffect(.degrees(angle + 90))
            .shadow(color: Color(red: 0.02, green: 0.15, blue: 0.5).opacity(0.45),
                    radius: 16, x: 0, y: 10)
            .position(x: cx + offsetX, y: cy + offsetY)
    }
}

/// Windows ロゴ風（4枚の窓）
struct WindowsLogo: View {
    var size: CGFloat = 22
    var color: Color = Color(red: 0.05, green: 0.45, blue: 0.85)

    var body: some View {
        let cell = size / 2 - 1
        VStack(spacing: 2) {
            HStack(spacing: 2) {
                Rectangle().fill(color).frame(width: cell, height: cell)
                Rectangle().fill(color).frame(width: cell, height: cell)
            }
            HStack(spacing: 2) {
                Rectangle().fill(color).frame(width: cell, height: cell)
                Rectangle().fill(color).frame(width: cell, height: cell)
            }
        }
        .frame(width: size, height: size)
    }
}

struct BootView: View {
    let onFinished: () -> Void

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 48) {
                WindowsLogo(size: 110, color: Color(red: 0.1, green: 0.55, blue: 0.95))
                ProgressView()
                    .progressViewStyle(.circular)
                    .tint(.white)
                    .scaleEffect(1.4)
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                onFinished()
            }
        }
    }
}

struct LoginView: View {
    var customWallpaper: UIImage? = nil
    let onSignIn: () -> Void

    var body: some View {
        ZStack {
            WallpaperView(customImage: customWallpaper)
                .blur(radius: 24)
                .overlay(Color.black.opacity(0.18))
            VStack(spacing: 18) {
                TimelineView(.periodic(from: .now, by: 1)) { _ in
                    VStack(spacing: 2) {
                        Text(Date.now, format: .dateTime.hour().minute())
                            .font(.system(size: 72, weight: .semibold))
                            .foregroundStyle(.white)
                        Text(Date.now, format: .dateTime.month().day().weekday(.wide))
                            .font(.title3)
                            .foregroundStyle(.white)
                    }
                }
                Spacer().frame(height: 36)
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.9))
                        .frame(width: 110, height: 110)
                    Image(systemName: "person.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(Color(red: 0.35, green: 0.5, blue: 0.75))
                }
                Text("遠藤")
                    .font(.largeTitle)
                    .foregroundStyle(.white)
                Button {
                    onSignIn()
                } label: {
                    Text("サインイン")
                        .font(.callout)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 36)
                        .padding(.vertical, 10)
                        .background(Color.white.opacity(0.22))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(Color.white.opacity(0.5), lineWidth: 1)
                        )
                }
            }
            .padding(.bottom, 60)
        }
    }
}

struct ShutdownView: View {
    let message: String
    let onFinished: () -> Void

    var body: some View {
        ZStack {
            Color(red: 0.02, green: 0.35, blue: 0.75).ignoresSafeArea()
            VStack(spacing: 28) {
                ProgressView()
                    .progressViewStyle(.circular)
                    .tint(.white)
                    .scaleEffect(1.5)
                Text(message)
                    .font(.title2)
                    .foregroundStyle(.white)
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                onFinished()
            }
        }
    }
}

struct OffView: View {
    let onPowerOn: () -> Void

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            Button {
                onPowerOn()
            } label: {
                VStack(spacing: 12) {
                    Image(systemName: "power")
                        .font(.system(size: 44))
                    Text("電源を入れる")
                        .font(.callout)
                }
                .foregroundStyle(Color.white.opacity(0.65))
            }
        }
    }
}
