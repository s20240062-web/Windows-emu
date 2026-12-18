import SwiftUI

enum AppKind: String, CaseIterable, Identifiable {
    case edge = "Microsoft Edge"
    case explorer = "エクスプローラー"
    case notepad = "メモ帳"
    case paint = "ペイント"
    case settings = "設定"
    case store = "Microsoft Store"
    case terminal = "ターミナル"
    case calculator = "電卓"
    case thisPC = "PC"
    case recycleBin = "ごみ箱"
    case photos = "フォト"
    case minesweeper = "マインスイーパー"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .edge: return "globe"
        case .explorer: return "folder.fill"
        case .notepad: return "note.text"
        case .paint: return "paintpalette.fill"
        case .settings: return "gearshape.fill"
        case .store: return "bag.fill"
        case .terminal: return "terminal.fill"
        case .calculator: return "plus.forwardslash.minus"
        case .thisPC: return "desktopcomputer"
        case .recycleBin: return "trash"
        case .photos: return "photo.on.rectangle.angled"
        case .minesweeper: return "flag.fill"
        }
    }

    var iconColor: Color {
        switch self {
        case .edge: return Color(red: 0.05, green: 0.45, blue: 0.75)
        case .explorer: return Color(red: 1.0, green: 0.78, blue: 0.25)
        case .notepad: return Color(red: 0.25, green: 0.55, blue: 0.95)
        case .paint: return Color(red: 0.95, green: 0.45, blue: 0.65)
        case .settings: return Color(red: 0.45, green: 0.5, blue: 0.6)
        case .store: return Color(red: 0.1, green: 0.5, blue: 0.9)
        case .terminal: return Color(red: 0.15, green: 0.15, blue: 0.18)
        case .calculator: return Color(red: 0.35, green: 0.4, blue: 0.5)
        case .thisPC: return Color(red: 0.3, green: 0.6, blue: 0.9)
        case .recycleBin: return Color(red: 0.75, green: 0.82, blue: 0.9)
        case .photos: return Color(red: 0.95, green: 0.6, blue: 0.25)
        case .minesweeper: return Color(red: 0.85, green: 0.25, blue: 0.25)
        }
    }

    /// デスクトップに置くアイコン
    static var desktopIcons: [AppKind] {
        [.thisPC, .recycleBin, .edge, .explorer, .notepad, .paint]
    }

    /// スタートメニューのピン留め
    static var pinnedApps: [AppKind] {
        [.edge, .explorer, .notepad, .paint, .settings, .store,
         .terminal, .calculator, .photos, .minesweeper, .thisPC, .recycleBin]
    }
}

struct WindowState: Identifiable {
    let id = UUID()
    let app: AppKind
    var frame: CGRect
    var minimized = false
    var maximized = false
    var restoreFrame: CGRect? = nil
}

enum ShellPhase {
    case boot
    case login
    case desktop
    case shuttingDown
    case off
}
