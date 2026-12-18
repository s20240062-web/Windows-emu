import SwiftUI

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

    @State private var dragBase: CGRect? = nil
    @State private var resizeBase: CGRect? = nil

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
        .position(x: window.frame.midX, y: window.frame.midY)
        .overlay(alignment: .bottomTrailing) {
            if !window.maximized {
                Color.clear
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
                    .gesture(resizeGesture)
                    .offset(x: window.frame.width / 2 - 12,
                            y: window.frame.height / 2 - 12)
            }
        }
        .onTapGesture { onActivate() }
    }

    private var titleBar: some View {
        HStack(spacing: 8) {
            Image(systemName: window.app.icon)
                .font(.caption)
                .foregroundStyle(window.app.iconColor)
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
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(Color.primary)
                .frame(width: 46, height: 36)
                .background(isClose ? Color.red.opacity(0.0) : Color.clear)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var content: some View {
        switch window.app {
        case .edge:
            EdgeView()
        case .explorer, .thisPC:
            ExplorerView()
        default:
            PlaceholderAppView(app: window.app)
        }
    }

    private var dragGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                onActivate()
                if window.maximized { return }
                if dragBase == nil { dragBase = window.frame }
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

    private var resizeGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                onActivate()
                if resizeBase == nil { resizeBase = window.frame }
                guard let base = resizeBase else { return }
                var frame = base
                frame.size.width = max(360, base.width + value.translation.width)
                frame.size.height = max(260, base.height + value.translation.height)
                frame.size.height = min(frame.size.height,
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
            Image(systemName: app.icon)
                .font(.system(size: 56))
                .foregroundStyle(app.iconColor)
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
