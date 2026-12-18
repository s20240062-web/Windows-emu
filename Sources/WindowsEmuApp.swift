import SwiftUI

@main
struct WindowsEmuApp: App {
    @StateObject private var store = VMStore()

    var body: some Scene {
        WindowGroup {
            DesktopView()
                .environmentObject(store)
        }
    }
}
