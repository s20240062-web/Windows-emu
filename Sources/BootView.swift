import SwiftUI

/// Windows 11 Bloom 風の壁紙（似せて自作。差し替え口は設定で用意する）
struct WallpaperView: View {
    var body: some View {
        GeometryReader { geo in
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.78, green: 0.87, blue: 0.96),
                        Color(red: 0.62, green: 0.76, blue: 0.93),
                        Color(red: 0.55, green: 0.7, blue: 0.9),
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                // Bloom の布のようなうねり
                bloomShape(color: Color(red: 0.05, green: 0.35, blue: 0.9),
                           width: geo.size.width * 0.62, height: geo.size.height * 0.75,
                           x: geo.size.width * 0.58, y: geo.size.height * 0.42,
                           rotation: -24)
                bloomShape(color: Color(red: 0.1, green: 0.5, blue: 1.0),
                           width: geo.size.width * 0.5, height: geo.size.height * 0.62,
                           x: geo.size.width * 0.5, y: geo.size.height * 0.55,
                           rotation: 18)
                bloomShape(color: Color(red: 0.02, green: 0.22, blue: 0.72),
                           width: geo.size.width * 0.45, height: geo.size.height * 0.55,
                           x: geo.size.width * 0.68, y: geo.size.height * 0.68,
                           rotation: -42)
                bloomShape(color: Color(red: 0.35, green: 0.65, blue: 1.0),
                           width: geo.size.width * 0.34, height: geo.size.height * 0.42,
                           x: geo.size.width * 0.42, y: geo.size.height * 0.38,
                           rotation: 36)
            }
        }
        .ignoresSafeArea()
    }

    private func bloomShape(color: Color, width: CGFloat, height: CGFloat,
                            x: CGFloat, y: CGFloat, rotation: Double) -> some View {
        Ellipse()
            .fill(
                LinearGradient(
                    colors: [color.opacity(0.95), color.opacity(0.55)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .frame(width: width, height: height)
            .rotationEffect(.degrees(rotation))
            .blur(radius: 28)
            .position(x: x, y: y)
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
    let onSignIn: () -> Void

    var body: some View {
        ZStack {
            WallpaperView()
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
