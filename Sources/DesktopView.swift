import SwiftUI

struct DesktopView: View {
    @State private var phase: ShellPhase = .boot
    @State private var windows: [WindowState] = []
    @State private var activeID: UUID? = nil
    @State private var selectedIcon: AppKind? = nil
    @State private var startMenuOpen = false
    @State private var calendarOpen = false
    @State private var quickSettingsOpen = false
    @State private var powerMenuOpen = false
    @State private var shutdownMessage = "シャットダウンしています"

    private let taskbarHeight: CGFloat = 48

    var body: some View {
        GeometryReader { geo in
            ZStack {
                switch phase {
                case .boot:
                    BootView { phase = .login }
                case .login:
                    LoginView { phase = .desktop }
                case .shuttingDown:
                    ShutdownView(message: shutdownMessage) { phase = .off }
                case .off:
                    OffView { phase = .boot }
                case .desktop:
                    desktop(in: geo.size)
                }
            }
        }
        .statusBarHidden(true)
    }

    // MARK: - デスクトップ

    private func desktop(in size: CGSize) -> some View {
        ZStack {
            WallpaperView()
                .onTapGesture {
                    selectedIcon = nil
                    closeFlyouts()
                }

            desktopIcons

            ForEach(windows) { window in
                if !window.minimized {
                    AppWindowView(
                        window: window,
                        isActive: activeID == window.id,
                        desktopSize: size,
                        onActivate: { activate(window.id) },
                        onClose: { close(window.id) },
                        onMinimize: { minimize(window.id) },
                        onToggleMaximize: { toggleMaximize(window.id, in: size) },
                        onFrameChange: { frame in updateFrame(window.id, frame) },
                        onDragEnd: { snap(window.id, in: size) }
                    )
                }
            }

            if startMenuOpen {
                startMenu(in: size)
            }
            if calendarOpen {
                calendarFlyout(in: size)
            }
            if quickSettingsOpen {
                quickSettingsFlyout(in: size)
            }

            taskbar(in: size)
        }
    }

    private var desktopIcons: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(AppKind.desktopIcons) { app in
                VStack(spacing: 4) {
                    Image(systemName: app.icon)
                        .font(.system(size: 34))
                        .foregroundStyle(app.iconColor)
                        .shadow(color: .black.opacity(0.45), radius: 2, x: 0, y: 1)
                        .frame(width: 48, height: 48)
                    Text(app.rawValue)
                        .font(.caption)
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.8), radius: 2, x: 0, y: 1)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .padding(.horizontal, 4)
                        .background(selectedIcon == app
                                    ? Color.blue.opacity(0.45) : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 3))
                }
                .frame(width: 88, height: 84)
                .background(selectedIcon == app
                            ? Color.white.opacity(0.18) : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 4))
                .onTapGesture(count: 2) {
                    open(app)
                }
                .onTapGesture(count: 1) {
                    selectedIcon = app
                    closeFlyouts()
                }
            }
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(.top, 10)
        .padding(.leading, 6)
        .padding(.bottom, taskbarHeight + 6)
    }

    // MARK: - タスクバー

    private func taskbar(in size: CGSize) -> some View {
        ZStack {
            Rectangle()
                .fill(.ultraThinMaterial)
                .overlay(alignment: .top) {
                    Rectangle().fill(Color.white.opacity(0.35)).frame(height: 0.5)
                }

            // 中央のアイコン群
            HStack(spacing: 4) {
                taskbarButton {
                    WindowsLogo(size: 22)
                } action: {
                    startMenuOpen.toggle()
                    calendarOpen = false
                    quickSettingsOpen = false
                }

                // 検索
                Button {
                    startMenuOpen = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "magnifyingglass")
                            .font(.callout)
                        Text("検索")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                        Spacer()
                    }
                    .padding(.horizontal, 12)
                    .frame(width: 170, height: 36)
                    .background(Color.white.opacity(0.75))
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(Color.black.opacity(0.08), lineWidth: 1))
                }
                .buttonStyle(.plain)

                taskbarAppButton(.edge, in: size)
                taskbarAppButton(.explorer, in: size)
                taskbarAppButton(.store, in: size)
                taskbarAppButton(.settings, in: size)
            }

            // 右側トレイ
            HStack(spacing: 2) {
                Spacer()
                Button {
                    quickSettingsOpen.toggle()
                    startMenuOpen = false
                    calendarOpen = false
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "wifi")
                        Image(systemName: "speaker.wave.2.fill")
                        Image(systemName: "battery.75percent")
                    }
                    .font(.callout)
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 12)
                    .frame(height: 40)
                    .background(quickSettingsOpen
                                ? Color.white.opacity(0.55) : Color.clear)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                .buttonStyle(.plain)

                Button {
                    calendarOpen.toggle()
                    startMenuOpen = false
                    quickSettingsOpen = false
                } label: {
                    TimelineView(.periodic(from: .now, by: 1)) { _ in
                        VStack(alignment: .trailing, spacing: 0) {
                            Text(Date.now, format: .dateTime.hour().minute())
                                .font(.caption)
                            Text(Date.now, format: .dateTime.year().month().day())
                                .font(.caption)
                        }
                        .foregroundStyle(.primary)
                    }
                    .padding(.horizontal, 10)
                    .frame(height: 40)
                    .background(calendarOpen
                                ? Color.white.opacity(0.55) : Color.clear)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                .buttonStyle(.plain)

                // デスクトップ表示
                Rectangle()
                    .fill(Color.white.opacity(0.4))
                    .frame(width: 6, height: taskbarHeight)
                    .onTapGesture {
                        for index in windows.indices {
                            windows[index].minimized = true
                        }
                        activeID = nil
                    }
            }
            .padding(.trailing, 2)
        }
        .frame(height: taskbarHeight)
        .position(x: size.width / 2, y: size.height - taskbarHeight / 2)
    }

    private func taskbarButton<Content: View>(@ViewBuilder content: () -> Content,
                                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            content()
                .frame(width: 44, height: 40)
                .background(Color.white.opacity(0.0))
                .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .buttonStyle(.plain)
    }

    private func taskbarAppButton(_ app: AppKind, in size: CGSize) -> some View {
        let isOpen = windows.contains { $0.app == app }
        let isActive = windows.first { $0.id == activeID }?.app == app
        return Button {
            if let window = windows.first(where: { $0.app == app }) {
                if window.minimized || !isActive {
                    activate(window.id)
                } else {
                    minimize(window.id)
                }
            } else {
                open(app, in: size)
            }
            closeFlyouts()
        } label: {
            VStack(spacing: 2) {
                Image(systemName: app.icon)
                    .font(.system(size: 22))
                    .foregroundStyle(app.iconColor)
                Rectangle()
                    .fill(isOpen ? Color(red: 0.1, green: 0.45, blue: 0.85) : Color.clear)
                    .frame(width: isActive ? 16 : 6, height: 3)
                    .clipShape(Capsule())
            }
            .frame(width: 44, height: 44)
            .background(isActive ? Color.white.opacity(0.6) : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .buttonStyle(.plain)
    }

    // MARK: - スタートメニュー

    private func startMenu(in size: CGSize) -> some View {
        VStack(spacing: 0) {
            // 検索ボックス
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                Text("ここに入力して検索")
                    .foregroundStyle(.secondary)
                Spacer()
            }
            .font(.callout)
            .padding(.horizontal, 14)
            .frame(height: 36)
            .background(Color.white.opacity(0.85))
            .clipShape(Capsule())
            .overlay(Capsule().stroke(Color.black.opacity(0.1), lineWidth: 1))
            .padding(24)

            HStack {
                Text("ピン留め済み")
                    .font(.subheadline.bold())
                Spacer()
                Text("すべてのアプリ >")
                    .font(.caption)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.white.opacity(0.7))
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            }
            .padding(.horizontal, 32)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6),
                      spacing: 14) {
                ForEach(AppKind.pinnedApps) { app in
                    Button {
                        open(app, in: size)
                        startMenuOpen = false
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: app.icon)
                                .font(.system(size: 30))
                                .foregroundStyle(app.iconColor)
                                .frame(height: 36)
                            Text(app.rawValue)
                                .font(.caption2)
                                .foregroundStyle(.primary)
                                .lineLimit(2)
                                .multilineTextAlignment(.center)
                                .frame(height: 28, alignment: .top)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 10)

            HStack {
                Text("おすすめ")
                    .font(.subheadline.bold())
                Spacer()
            }
            .padding(.horizontal, 32)
            .padding(.top, 12)

            HStack(spacing: 24) {
                recommendedItem("Microsoft Edge", detail: "最近追加")
                recommendedItem("エクスプローラー", detail: "最近使用")
                Spacer()
            }
            .padding(.horizontal, 32)
            .padding(.vertical, 12)

            Divider()

            HStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(Color(red: 0.35, green: 0.5, blue: 0.75))
                        .frame(width: 34, height: 34)
                    Image(systemName: "person.fill")
                        .foregroundStyle(.white)
                }
                Text("遠藤")
                    .font(.callout)
                Spacer()
                Button {
                    powerMenuOpen.toggle()
                } label: {
                    Image(systemName: "power")
                        .foregroundStyle(.primary)
                        .frame(width: 36, height: 36)
                }
                .buttonStyle(.plain)
                .popover(isPresented: $powerMenuOpen) {
                    VStack(alignment: .leading, spacing: 0) {
                        powerItem("スリープ", icon: "moon") {
                            powerMenuOpen = false
                            startMenuOpen = false
                            phase = .login
                        }
                        powerItem("シャットダウン", icon: "power") {
                            powerMenuOpen = false
                            startMenuOpen = false
                            shutdownMessage = "シャットダウンしています"
                            phase = .shuttingDown
                        }
                        powerItem("再起動", icon: "arrow.clockwise") {
                            powerMenuOpen = false
                            startMenuOpen = false
                            shutdownMessage = "再起動しています"
                            phase = .shuttingDown
                        }
                    }
                    .padding(8)
                    .frame(width: 200)
                }
            }
            .padding(.horizontal, 32)
            .frame(height: 64)
            .background(Color.white.opacity(0.35))
        }
        .frame(width: min(size.width * 0.62, 640))
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.white.opacity(0.5), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.3), radius: 24, x: 0, y: 10)
        .position(x: size.width / 2, y: size.height - taskbarHeight - 310)
    }

    private func recommendedItem(_ title: String, detail: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "doc.fill")
                .font(.title3)
                .foregroundStyle(Color(red: 0.3, green: 0.55, blue: 0.9))
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.callout)
                Text(detail).font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private func powerItem(_ label: String, icon: String,
                           action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon).frame(width: 20)
                Text(label)
                Spacer()
            }
            .foregroundStyle(.primary)
            .padding(.vertical, 8)
            .padding(.horizontal, 8)
        }
        .buttonStyle(.plain)
    }

    // MARK: - カレンダー / クイック設定

    private func calendarFlyout(in size: CGSize) -> some View {
        let calendar = Calendar.current
        let now = Date.now
        let range = calendar.range(of: .day, in: .month, for: now) ?? 1..<31
        let first = calendar.date(from: calendar.dateComponents([.year, .month], from: now)) ?? now
        let firstWeekday = calendar.component(.weekday, from: first) - 1
        let today = calendar.component(.day, from: now)

        return VStack(alignment: .leading, spacing: 12) {
            Text(now, format: .dateTime.year().month(.wide))
                .font(.headline)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7),
                      spacing: 6) {
                ForEach(["日", "月", "火", "水", "木", "金", "土"], id: \.self) { day in
                    Text(day).font(.caption).foregroundStyle(.secondary)
                }
                ForEach(0..<firstWeekday, id: \.self) { _ in
                    Text("").font(.callout)
                }
                ForEach(Array(range), id: \.self) { day in
                    Text("\(day)")
                        .font(.callout)
                        .frame(width: 36, height: 36)
                        .background(day == today
                                    ? Color(red: 0.05, green: 0.45, blue: 0.85)
                                    : Color.clear)
                        .foregroundStyle(day == today ? Color.white : Color.primary)
                        .clipShape(Circle())
                }
            }
        }
        .padding(20)
        .frame(width: 340)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10)
            .stroke(Color.white.opacity(0.5), lineWidth: 1))
        .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 8)
        .position(x: size.width - 190, y: size.height - taskbarHeight - 230)
    }

    private func quickSettingsFlyout(in size: CGSize) -> some View {
        VStack(spacing: 14) {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()),
                                GridItem(.flexible())], spacing: 10) {
                quickToggle("Wi-Fi", icon: "wifi", on: true)
                quickToggle("Bluetooth", icon: "antenna.radiowaves.left.and.right", on: false)
                quickToggle("機内モード", icon: "airplane", on: false)
                quickToggle("夜間モード", icon: "moon.fill", on: false)
                quickToggle("集中モード", icon: "bell.slash", on: false)
                quickToggle("アクセシビリティ", icon: "figure", on: false)
            }
            HStack(spacing: 10) {
                Image(systemName: "sun.max")
                Slider(value: .constant(0.8))
            }
            HStack(spacing: 10) {
                Image(systemName: "speaker.wave.2.fill")
                Slider(value: .constant(0.6))
            }
            HStack {
                Image(systemName: "battery.75percent")
                Text("75%")
                    .font(.callout)
                Spacer()
                Image(systemName: "gearshape")
            }
        }
        .padding(20)
        .frame(width: 360)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10)
            .stroke(Color.white.opacity(0.5), lineWidth: 1))
        .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 8)
        .position(x: size.width - 200, y: size.height - taskbarHeight - 190)
    }

    private func quickToggle(_ label: String, icon: String, on: Bool) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.callout)
            Text(label)
                .font(.caption2)
                .lineLimit(1)
        }
        .foregroundStyle(on ? Color.white : Color.primary)
        .frame(maxWidth: .infinity)
        .frame(height: 56)
        .background(on ? Color(red: 0.05, green: 0.45, blue: 0.85)
                       : Color.white.opacity(0.65))
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }

    // MARK: - ウィンドウ操作

    private func open(_ app: AppKind) {
        open(app, in: UIScreen.main.bounds.size)
    }

    private func open(_ app: AppKind, in size: CGSize) {
        if let window = windows.first(where: { $0.app == app }) {
            activate(window.id)
            return
        }
        let width = min(size.width * 0.78, 980)
        let height = min(size.height * 0.78, 680)
        let cascade = CGFloat(windows.count % 5) * 30
        let frame = CGRect(
            x: (size.width - width) / 2 + cascade - 60,
            y: max(24, (size.height - taskbarHeight - height) / 2 + cascade - 40),
            width: width,
            height: height
        )
        let window = WindowState(app: app, frame: frame)
        windows.append(window)
        activeID = window.id
        selectedIcon = nil
    }

    private func activate(_ id: UUID) {
        guard let index = windows.firstIndex(where: { $0.id == id }) else { return }
        windows[index].minimized = false
        let window = windows.remove(at: index)
        windows.append(window)
        activeID = id
    }

    private func close(_ id: UUID) {
        windows.removeAll { $0.id == id }
        if activeID == id {
            activeID = windows.last?.id
        }
    }

    private func minimize(_ id: UUID) {
        guard let index = windows.firstIndex(where: { $0.id == id }) else { return }
        windows[index].minimized = true
        if activeID == id {
            activeID = windows.last(where: { !$0.minimized })?.id
        }
    }

    private func toggleMaximize(_ id: UUID, in size: CGSize) {
        guard let index = windows.firstIndex(where: { $0.id == id }) else { return }
        if windows[index].maximized {
            windows[index].frame = windows[index].restoreFrame ?? windows[index].frame
            windows[index].maximized = false
        } else {
            windows[index].restoreFrame = windows[index].frame
            windows[index].frame = CGRect(
                x: 0, y: 0,
                width: size.width,
                height: size.height - taskbarHeight
            )
            windows[index].maximized = true
        }
        activate(id)
    }

    private func updateFrame(_ id: UUID, _ frame: CGRect) {
        guard let index = windows.firstIndex(where: { $0.id == id }) else { return }
        windows[index].frame = frame
    }

    private func snap(_ id: UUID, in size: CGSize) {
        guard let index = windows.firstIndex(where: { $0.id == id }),
              !windows[index].maximized else { return }
        let frame = windows[index].frame
        let usableHeight = size.height - taskbarHeight
        if frame.origin.y <= 4 {
            toggleMaximize(id, in: size)
        } else if frame.origin.x <= 4 {
            windows[index].restoreFrame = frame
            windows[index].frame = CGRect(x: 0, y: 0,
                                          width: size.width / 2,
                                          height: usableHeight)
        } else if frame.maxX >= size.width - 4 {
            windows[index].restoreFrame = frame
            windows[index].frame = CGRect(x: size.width / 2, y: 0,
                                          width: size.width / 2,
                                          height: usableHeight)
        }
    }

    private func closeFlyouts() {
        startMenuOpen = false
        calendarOpen = false
        quickSettingsOpen = false
    }
}
