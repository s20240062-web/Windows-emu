import SwiftUI
import PhotosUI

struct AppWindowView: View {
    let window: WindowState
    let isActive: Bool
    let desktopSize: CGSize
    let onActivate: () -> Void
    let onClose: () -> Void
    let onMinimize: () -> Void
    let onToggleMaximize: () -> Void
    let onFrameChange: (CGRect) -> Void
    let onDragEnd: () -> Void
    var onWallpaperChange: (Data?) -> Void = { _ in }

    @State private var dragBase: CGRect? = nil
    @State private var resizeBase: CGRect? = nil
    @State private var resizeEdge: ResizeEdge = .corner

    private let taskbarHeight: CGFloat = 48

    var body: some View {
        VStack(spacing: 0) {
            titleBar
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: window.maximized ? 0 : 8))
        .overlay(
            RoundedRectangle(cornerRadius: window.maximized ? 0 : 8)
                .stroke(Color.black.opacity(isActive ? 0.25 : 0.12), lineWidth: 1)
        )
        .shadow(color: .black.opacity(isActive ? 0.35 : 0.2),
                radius: isActive ? 18 : 10, x: 0, y: 6)
        .frame(width: window.frame.width, height: window.frame.height)
        .overlay {
            if !window.maximized {
                resizeHandles
            }
        }
        .position(x: window.frame.midX, y: window.frame.midY)
    }

    private var titleBar: some View {
        HStack(spacing: 8) {
            AppIconView(app: window.app, size: 18)
            Text(window.app.rawValue)
                .font(.caption)
                .foregroundStyle(isActive ? Color.primary : Color.secondary)
            Spacer()
            captionButton("minus") { onMinimize() }
            captionButton(window.maximized ? "square.on.square" : "square") {
                onToggleMaximize()
            }
            captionButton("xmark", isClose: true) { onClose() }
        }
        .padding(.leading, 12)
        .frame(height: 36)
        .background(Color(red: 0.96, green: 0.97, blue: 0.99))
        .contentShape(Rectangle())
        .gesture(dragGesture)
        .onTapGesture(count: 2) { onToggleMaximize() }
    }

    private func captionButton(_ icon: String, isClose: Bool = false,
                               action: @escaping () -> Void) -> some View {
        CaptionButton(icon: icon, isClose: isClose, action: action)
    }

    @ViewBuilder
    private var content: some View {
        switch window.app {
        case .edge:
            EdgeView()
        case .explorer, .thisPC:
            ExplorerView()
        case .settings:
            SettingsView(onWallpaperChange: onWallpaperChange)
        default:
            PlaceholderAppView(app: window.app)
        }
    }

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 1)
            .onChanged { value in
                if window.maximized { return }
                if dragBase == nil {
                    dragBase = window.frame
                    onActivate()
                }
                guard let base = dragBase else { return }
                var frame = base
                frame.origin.x += value.translation.width
                frame.origin.y += value.translation.height
                frame.origin.y = max(frame.origin.y, 0)
                frame.origin.x = min(max(frame.origin.x, -frame.width + 120),
                                     desktopSize.width - 80)
                onFrameChange(frame)
            }
            .onEnded { _ in
                dragBase = nil
                onDragEnd()
            }
    }

    enum ResizeEdge {
        case right, bottom, corner, left, top
    }

    private var resizeHandles: some View {
        ZStack {
            // 右端
            Color.clear
                .frame(width: 14)
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(resizeGesture(edge: .right))
                .frame(maxWidth: .infinity, alignment: .trailing)
            // 左端
            Color.clear
                .frame(width: 14)
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(resizeGesture(edge: .left))
                .frame(maxWidth: .infinity, alignment: .leading)
            // 下端
            Color.clear
                .frame(height: 14)
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
                .gesture(resizeGesture(edge: .bottom))
                .frame(maxHeight: .infinity, alignment: .bottom)
            // 右下角
            Color.clear
                .frame(width: 28, height: 28)
                .contentShape(Rectangle())
                .gesture(resizeGesture(edge: .corner))
                .frame(maxWidth: .infinity, maxHeight: .infinity,
                       alignment: .bottomTrailing)
        }
    }

    private func resizeGesture(edge: ResizeEdge) -> some Gesture {
        DragGesture(minimumDistance: 1)
            .onChanged { value in
                if resizeBase == nil {
                    resizeBase = window.frame
                    resizeEdge = edge
                    onActivate()
                }
                guard let base = resizeBase else { return }
                var frame = base
                let dx = value.translation.width
                let dy = value.translation.height
                switch resizeEdge {
                case .right, .corner:
                    frame.size.width = max(360, base.width + dx)
                case .left:
                    let newWidth = max(360, base.width - dx)
                    frame.origin.x = base.maxX - newWidth
                    frame.size.width = newWidth
                case .bottom, .top:
                    break
                }
                switch resizeEdge {
                case .bottom, .corner:
                    frame.size.height = max(260, base.height + dy)
                case .top:
                    let newHeight = max(260, base.height - dy)
                    frame.origin.y = base.maxY - newHeight
                    frame.size.height = newHeight
                case .right, .left:
                    break
                }
                frame.size.width = min(frame.size.width,
                                       desktopSize.width - frame.origin.x)
                frame.size.height = min(
                    frame.size.height,
                    desktopSize.height - taskbarHeight - frame.origin.y)
                onFrameChange(frame)
            }
            .onEnded { _ in resizeBase = nil }
    }
}

struct PlaceholderAppView: View {
    let app: AppKind

    var body: some View {
        VStack(spacing: 14) {
            AppIconView(app: app, size: 64)
            Text(app.rawValue)
                .font(.title3)
            Text("準備中です。次の段階で実装します。")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(red: 0.98, green: 0.98, blue: 1.0))
    }
}

/// エクスプローラー（第一段階: アプリの Documents を実ファイル表示）
struct ExplorerView: View {
    @State private var files: [URL] = []

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                sidebarItem("ホーム", icon: "house", selected: true)
                sidebarItem("デスクトップ", icon: "menubar.dock.rectangle", selected: false)
                sidebarItem("ダウンロード", icon: "arrow.down.circle", selected: false)
                sidebarItem("ドキュメント", icon: "doc", selected: false)
                sidebarItem("ピクチャ", icon: "photo", selected: false)
                sidebarItem("ミュージック", icon: "music.note", selected: false)
                Divider().padding(.vertical, 6)
                sidebarItem("PC", icon: "desktopcomputer", selected: false)
                Spacer()
            }
            .padding(10)
            .frame(width: 190)
            .background(Color(red: 0.95, green: 0.96, blue: 0.98))

            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    Image(systemName: "chevron.left").foregroundStyle(.secondary)
                    Image(systemName: "chevron.right").foregroundStyle(.secondary)
                    Image(systemName: "arrow.up").foregroundStyle(.secondary)
                    HStack(spacing: 6) {
                        Image(systemName: "house").font(.caption)
                        Text("ホーム").font(.callout)
                        Spacer()
                    }
                    .padding(.horizontal, 10)
                    .frame(height: 30)
                    .background(Color(red: 0.95, green: 0.96, blue: 0.98))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                .padding(10)

                if files.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "folder")
                            .font(.system(size: 44))
                            .foregroundStyle(Color(red: 1.0, green: 0.78, blue: 0.25))
                        Text("このフォルダーは空です。")
                            .foregroundStyle(.secondary)
                        Text("メモ帳やペイントで保存したファイルがここに出ます。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 96))], spacing: 16) {
                            ForEach(files, id: \.self) { url in
                                VStack(spacing: 4) {
                                    Image(systemName: "doc.fill")
                                        .font(.system(size: 36))
                                        .foregroundStyle(Color(red: 0.4, green: 0.6, blue: 0.9))
                                    Text(url.lastPathComponent)
                                        .font(.caption)
                                        .lineLimit(2)
                                        .multilineTextAlignment(.center)
                                }
                                .frame(width: 96)
                            }
                        }
                        .padding(16)
                    }
                }
            }
        }
        .background(Color.white)
        .onAppear { reload() }
    }

    private func sidebarItem(_ label: String, icon: String, selected: Bool) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.callout)
                .foregroundStyle(Color(red: 0.2, green: 0.45, blue: 0.8))
                .frame(width: 20)
            Text(label).font(.callout)
            Spacer()
        }
        .padding(.horizontal, 8)
        .frame(height: 32)
        .background(selected ? Color.blue.opacity(0.12) : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }

    private func reload() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        files = (try? FileManager.default.contentsOfDirectory(
            at: docs, includingPropertiesForKeys: nil)) ?? []
    }
}


/// タイトルバーの最小化／最大化／閉じるボタン。
/// 閉じるはホバー・押下で赤くなる（Windows 11 の挙動）。
struct CaptionButton: View {
    let icon: String
    var isClose = false
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(isClose && hovering ? Color.white : Color.primary)
                .frame(width: 46, height: 36)
                .contentShape(Rectangle())
        }
        .buttonStyle(CaptionButtonStyle(isClose: isClose, hovering: hovering))
        .onHover { hovering = $0 }
    }
}

struct CaptionButtonStyle: ButtonStyle {
    var isClose: Bool
    var hovering: Bool

    func makeBody(configuration: Configuration) -> some View {
        let background: Color
        if isClose {
            if configuration.isPressed {
                background = Color(red: 0.72, green: 0.05, blue: 0.1)
            } else if hovering {
                background = Color(red: 0.91, green: 0.07, blue: 0.14)
            } else {
                background = Color.clear
            }
        } else if configuration.isPressed {
            background = Color.black.opacity(0.14)
        } else if hovering {
            background = Color.black.opacity(0.07)
        } else {
            background = Color.clear
        }
        return configuration.label
            .background(background)
            .animation(.easeOut(duration: 0.12),
                       value: hovering || configuration.isPressed)
    }
}

/// 設定（第一段階: 個人用設定で壁紙を自分の画像に差し替え）
struct SettingsView: View {
    var onWallpaperChange: (Data?) -> Void
    @State private var pickerItem: PhotosPickerItem? = nil
    @State private var message = ""

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(Color(red: 0.35, green: 0.5, blue: 0.75))
                            .frame(width: 44, height: 44)
                        Image(systemName: "person.fill")
                            .foregroundStyle(.white)
                    }
                    VStack(alignment: .leading) {
                        Text("遠藤").font(.headline)
                        Text("ローカル アカウント")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.bottom, 16)

                settingsItem("システム", icon: "laptopcomputer", selected: false)
                settingsItem("個人用設定", icon: "paintbrush", selected: true)
                settingsItem("アプリ", icon: "square.grid.2x2", selected: false)
                settingsItem("アカウント", icon: "person.circle", selected: false)
                settingsItem("Windows Update", icon: "arrow.triangle.2.circlepath", selected: false)
                Spacer()
            }
            .padding(16)
            .frame(width: 230)
            .background(Color(red: 0.95, green: 0.96, blue: 0.98))

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("個人用設定")
                        .font(.title2.bold())
                    Text("背景")
                        .font(.headline)
                    Text("自分の画像を壁紙にできます。送ってくれた本物の Bloom 壁紙も、写真から選べばそのまま使えます。")
                        .font(.callout)
                        .foregroundStyle(.secondary)

                    PhotosPicker(selection: $pickerItem, matching: .images) {
                        Label("写真から壁紙を選ぶ", systemImage: "photo.on.rectangle")
                            .padding(.horizontal, 16)
                            .padding(.vertical, 9)
                            .background(Color(red: 0.05, green: 0.45, blue: 0.85))
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                    }

                    Button("既定の壁紙に戻す") {
                        onWallpaperChange(nil)
                        message = "既定の壁紙に戻しました。"
                    }
                    .buttonStyle(.bordered)

                    if !message.isEmpty {
                        Text(message)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(24)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .background(Color.white)
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self) {
                    onWallpaperChange(data)
                    message = "壁紙を変更しました。"
                }
            }
        }
    }

    private func settingsItem(_ label: String, icon: String, selected: Bool) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .frame(width: 20)
                .foregroundStyle(Color(red: 0.2, green: 0.45, blue: 0.8))
            Text(label).font(.callout)
            Spacer()
        }
        .padding(.horizontal, 10)
        .frame(height: 36)
        .background(selected ? Color.blue.opacity(0.12) : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}
