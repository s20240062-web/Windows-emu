import SwiftUI

// Windows 95 風デスクトップ・シェル。
// エミュレータコア（CPU8086 / PC）は裏で育てつつ、
// まず「Windows の画面」として触れるものにするためのホスト側 UI。

private let teal = Color(red: 0, green: 0.5, blue: 0.5)
private let winGray = Color(red: 0.75, green: 0.75, blue: 0.75)
private let titleBlue = Color(red: 0, green: 0, blue: 0.5)
private let titleGray = Color(red: 0.5, green: 0.5, blue: 0.5)

enum DesktopApp: String, CaseIterable, Identifiable {
    case myComputer = "マイ コンピュータ"
    case explorer = "エクスプローラー"
    case notepad = "メモ帳"
    case emulator = "Windows-emu"
    case recycleBin = "ごみ箱"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .myComputer: return "desktopcomputer"
        case .explorer: return "folder.fill"
        case .notepad: return "note.text"
        case .emulator: return "cpu"
        case .recycleBin: return "trash"
        }
    }

    var iconColor: Color {
        switch self {
        case .myComputer: return Color(red: 0.85, green: 0.8, blue: 0.6)
        case .explorer: return Color(red: 1.0, green: 0.85, blue: 0.3)
        case .notepad: return .white
        case .emulator: return Color(red: 0.3, green: 0.7, blue: 0.4)
        case .recycleBin: return Color(red: 0.8, green: 0.85, blue: 0.9)
        }
    }
}

struct DesktopWindowState: Identifiable {
    let app: DesktopApp
    var offset: CGSize
    var minimized = false
    var id: String { app.id }
}

/// Win95 風の立体枠（上が白、下が黒）
struct BevelBox<Content: View>: View {
    var sunken = false
    @ViewBuilder var content: Content

    var body: some View {
        content
            .background(winGray)
            .overlay(
                Rectangle()
                    .stroke(sunken ? Color.black : Color.white, lineWidth: 1)
                    .offset(x: -0.5, y: -0.5)
            )
            .overlay(
                Rectangle()
                    .stroke(sunken ? Color.white : Color.black, lineWidth: 1)
                    .offset(x: 0.5, y: 0.5)
            )
    }
}

struct DesktopView: View {
    @State private var windows: [DesktopWindowState] = []
    @State private var activeApp: DesktopApp? = nil
    @State private var startMenuOpen = false
    @State private var shutdown = false
    @State private var notepadText = ""
    @State private var consoleText = ""
    @State private var selectedIcon: DesktopApp? = nil
    @State private var dragBase: CGSize? = nil

    var body: some View {
        GeometryReader { geo in
            ZStack {
                teal.ignoresSafeArea()

                if shutdown {
                    Color.black.ignoresSafeArea()
                    VStack(spacing: 16) {
                        Text("電源を切る準備ができました。")
                            .foregroundStyle(Color(red: 1, green: 0.55, blue: 0))
                            .font(.title3.bold())
                        Button("再起動") { shutdown = false }
                            .foregroundStyle(.white)
                    }
                } else {
                    desktopIcons
                    ForEach(windows) { window in
                        if !window.minimized {
                            windowView(window, in: geo.size)
                        }
                    }
                    if startMenuOpen {
                        startMenu(in: geo.size)
                    }
                    taskbar(in: geo.size)
                }
            }
        }
        .statusBarHidden(true)
    }

    // MARK: - デスクトップアイコン

    private var desktopIcons: some View {
        VStack(alignment: .leading, spacing: 18) {
            ForEach(DesktopApp.allCases) { app in
                Button {
                    if selectedIcon == app {
                        open(app)
                    } else {
                        selectedIcon = app
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: app.icon)
                            .font(.system(size: 34))
                            .foregroundStyle(app.iconColor)
                            .shadow(color: .black.opacity(0.5), radius: 1, x: 1, y: 1)
                            .padding(4)
                            .background(selectedIcon == app ? titleBlue.opacity(0.6) : Color.clear)
                        Text(app.rawValue)
                            .font(.caption)
                            .foregroundStyle(.white)
                            .shadow(color: .black, radius: 1, x: 1, y: 1)
                            .padding(.horizontal, 2)
                            .background(selectedIcon == app ? titleBlue : Color.clear)
                    }
                    .frame(width: 96)
                }
            }
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(.top, 16)
        .padding(.leading, 8)
        .padding(.bottom, 48)
        .onTapGesture {
            selectedIcon = nil
            startMenuOpen = false
        }
    }

    // MARK: - ウィンドウ

    private func windowView(_ window: DesktopWindowState, in size: CGSize) -> some View {
        let isActive = activeApp == window.app
        let width = min(size.width * 0.72, 640)
        let height = min(size.height * 0.68, 480)
        return BevelBox {
            VStack(spacing: 0) {
                // タイトルバー
                HStack(spacing: 6) {
                    Image(systemName: window.app.icon)
                        .font(.caption)
                        .foregroundStyle(.white)
                    Text(window.app.rawValue)
                        .font(.subheadline.bold())
                        .foregroundStyle(.white)
                    Spacer()
                    titleButton("_") { minimize(window.app) }
                    titleButton("□") { }
                    titleButton("×") { close(window.app) }
                }
                .padding(.horizontal, 6)
                .frame(height: 26)
                .background(isActive ? titleBlue : titleGray)
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            if dragBase == nil { dragBase = window.offset }
                            move(window.app, base: dragBase ?? window.offset,
                                 by: value.translation, in: size)
                        }
                        .onEnded { _ in dragBase = nil }
                )

                // メニューバー風
                HStack(spacing: 14) {
                    Text("ファイル").font(.caption)
                    Text("編集").font(.caption)
                    Text("表示").font(.caption)
                    Text("ヘルプ").font(.caption)
                    Spacer()
                }
                .padding(.horizontal, 8)
                .frame(height: 22)

                windowContent(window.app)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(4)
            }
            .padding(3)
        }
        .frame(width: width, height: height)
        .offset(window.offset)
        .shadow(color: .black.opacity(0.4), radius: 6, x: 3, y: 3)
        .onTapGesture { activate(window.app) }
    }

    private func titleButton(_ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.caption.bold())
                .foregroundStyle(.black)
                .frame(width: 20, height: 18)
                .background(winGray)
                .overlay(Rectangle().stroke(Color.white, lineWidth: 1).offset(x: -0.5, y: -0.5))
                .overlay(Rectangle().stroke(Color.black, lineWidth: 1).offset(x: 0.5, y: 0.5))
        }
    }

    @ViewBuilder
    private func windowContent(_ app: DesktopApp) -> some View {
        switch app {
        case .myComputer:
            BevelBox(sunken: true) {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 96))], spacing: 16) {
                    driveIcon("3.5 インチ FD (A:)", icon: "opticaldisc")
                    driveIcon("ローカル ディスク (C:)", icon: "internaldrive")
                    driveIcon("CD-ROM (D:)", icon: "opticaldisc.fill")
                    driveIcon("コントロール パネル", icon: "gearshape")
                }
                .padding(16)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(Color.white)
            }
        case .explorer:
            BevelBox(sunken: true) {
                List {
                    Label("Program Files", systemImage: "folder.fill")
                    Label("Windows", systemImage: "folder.fill")
                    Label("マイドキュメント", systemImage: "folder.fill")
                    Label("autoexec.bat", systemImage: "doc.text")
                    Label("config.sys", systemImage: "doc.text")
                    Label("command.com", systemImage: "terminal")
                }
                .listStyle(.plain)
                .background(Color.white)
            }
        case .notepad:
            BevelBox(sunken: true) {
                TextEditor(text: $notepadText)
                    .font(.system(.body, design: .monospaced))
                    .background(Color.white)
            }
        case .emulator:
            VStack(alignment: .leading, spacing: 8) {
                Text("8086 エミュレータコア")
                    .font(.subheadline.bold())
                BevelBox(sunken: true) {
                    Text(consoleText.isEmpty ? "（まだ実行していません）" : consoleText)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(consoleText.isEmpty ? .gray : .green)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        .padding(8)
                        .background(Color.black)
                }
                Button("テストROM実行") {
                    let pc = IBMPC()
                    pc.runTestROM()
                    consoleText = pc.screenText
                }
                .buttonStyle(.bordered)
            }
            .padding(8)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        case .recycleBin:
            BevelBox(sunken: true) {
                Text("ごみ箱は空です。")
                    .foregroundStyle(.gray)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.white)
            }
        }
    }

    private func driveIcon(_ label: String, icon: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 36))
                .foregroundStyle(Color(red: 0.4, green: 0.45, blue: 0.55))
            Text(label)
                .font(.caption)
                .multilineTextAlignment(.center)
        }
        .frame(width: 96)
    }

    // MARK: - スタートメニュー / タスクバー

    private func startMenu(in size: CGSize) -> some View {
        HStack(spacing: 0) {
            ZStack(alignment: .bottom) {
                titleBlue
                Text("Windows-emu")
                    .font(.headline.bold())
                    .foregroundStyle(.white)
                    .rotationEffect(.degrees(-90))
                    .fixedSize()
                    .padding(.bottom, 60)
            }
            .frame(width: 32)

            VStack(alignment: .leading, spacing: 0) {
                ForEach(DesktopApp.allCases) { app in
                    Button {
                        open(app)
                        startMenuOpen = false
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: app.icon)
                                .frame(width: 28)
                            Text(app.rawValue)
                            Spacer()
                        }
                        .padding(.vertical, 10)
                        .padding(.horizontal, 10)
                        .foregroundStyle(.black)
                    }
                }
                Divider()
                Button {
                    startMenuOpen = false
                    shutdown = true
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "power")
                            .frame(width: 28)
                        Text("Windows の終了")
                        Spacer()
                    }
                    .padding(.vertical, 10)
                    .padding(.horizontal, 10)
                    .foregroundStyle(.black)
                }
            }
            .frame(width: 260)
        }
        .background(winGray)
        .overlay(Rectangle().stroke(Color.white, lineWidth: 1).offset(x: -0.5, y: -0.5))
        .overlay(Rectangle().stroke(Color.black, lineWidth: 1).offset(x: 0.5, y: 0.5))
        .shadow(color: .black.opacity(0.4), radius: 6, x: 3, y: 3)
        .position(x: 150, y: size.height - 44 - 190)
    }

    private func taskbar(in size: CGSize) -> some View {
        HStack(spacing: 6) {
            Button {
                startMenuOpen.toggle()
            } label: {
                HStack(spacing: 6) {
                    // 4色の窓ロゴ風
                    VStack(spacing: 1) {
                        HStack(spacing: 1) {
                            Rectangle().fill(Color.red).frame(width: 7, height: 7)
                            Rectangle().fill(Color.green).frame(width: 7, height: 7)
                        }
                        HStack(spacing: 1) {
                            Rectangle().fill(Color.blue).frame(width: 7, height: 7)
                            Rectangle().fill(Color.yellow).frame(width: 7, height: 7)
                        }
                    }
                    Text("スタート")
                        .font(.subheadline.bold())
                        .foregroundStyle(.black)
                }
                .padding(.horizontal, 10)
                .frame(height: 32)
                .background(winGray)
                .overlay(Rectangle().stroke(startMenuOpen ? Color.black : Color.white, lineWidth: 1).offset(x: -0.5, y: -0.5))
                .overlay(Rectangle().stroke(startMenuOpen ? Color.white : Color.black, lineWidth: 1).offset(x: 0.5, y: 0.5))
            }

            ForEach(windows) { window in
                Button {
                    if window.minimized || activeApp != window.app {
                        activate(window.app)
                    } else {
                        minimize(window.app)
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: window.app.icon)
                            .font(.caption)
                        Text(window.app.rawValue)
                            .font(.caption)
                            .lineLimit(1)
                    }
                    .foregroundStyle(.black)
                    .padding(.horizontal, 8)
                    .frame(height: 32)
                    .frame(maxWidth: 180, alignment: .leading)
                    .background(activeApp == window.app && !window.minimized
                                ? Color(red: 0.85, green: 0.85, blue: 0.85) : winGray)
                    .overlay(Rectangle().stroke(Color.white, lineWidth: 1).offset(x: -0.5, y: -0.5))
                    .overlay(Rectangle().stroke(Color.black, lineWidth: 1).offset(x: 0.5, y: 0.5))
                }
            }

            Spacer()

            BevelBox(sunken: true) {
                TimelineView(.periodic(from: .now, by: 1)) { _ in
                    Text(Date.now, format: .dateTime.hour().minute())
                        .font(.caption)
                        .padding(.horizontal, 10)
                        .frame(height: 32)
                }
            }
        }
        .padding(.horizontal, 4)
        .frame(height: 44)
        .background(winGray)
        .overlay(alignment: .top) {
            Rectangle().fill(Color.white).frame(height: 1)
        }
        .position(x: size.width / 2, y: size.height - 22)
    }

    // MARK: - ウィンドウ操作

    private func open(_ app: DesktopApp) {
        if let index = windows.firstIndex(where: { $0.app == app }) {
            windows[index].minimized = false
            let window = windows.remove(at: index)
            windows.append(window)
        } else {
            let cascade = CGFloat(windows.count) * 28
            windows.append(DesktopWindowState(
                app: app,
                offset: CGSize(width: 40 + cascade, height: -20 + cascade)
            ))
        }
        activeApp = app
        selectedIcon = nil
    }

    private func activate(_ app: DesktopApp) {
        if let index = windows.firstIndex(where: { $0.app == app }) {
            windows[index].minimized = false
            let window = windows.remove(at: index)
            windows.append(window)
        }
        activeApp = app
    }

    private func minimize(_ app: DesktopApp) {
        if let index = windows.firstIndex(where: { $0.app == app }) {
            windows[index].minimized = true
        }
        if activeApp == app { activeApp = nil }
    }

    private func close(_ app: DesktopApp) {
        windows.removeAll { $0.app == app }
        if activeApp == app { activeApp = windows.last?.app }
    }

    private func move(_ app: DesktopApp, base: CGSize, by translation: CGSize, in size: CGSize) {
        guard let index = windows.firstIndex(where: { $0.app == app }) else { return }
        windows[index].offset = CGSize(
            width: min(max(base.width + translation.width, -size.width * 0.3), size.width * 0.45),
            height: min(max(base.height + translation.height, -size.height * 0.42), size.height * 0.35)
        )
        activeApp = app
    }
}
