import SwiftUI

@main
struct ComicWritingRoomApp: App {
    init() {
        WritingSyncRegistry.shared.useLocalOnly()
    }

    var body: some Scene {
        WindowGroup {
            WebAppView()
        }
        #if os(macOS)
        .defaultSize(width: 1100, height: 760)
        .commands {
            CommandGroup(replacing: .newItem) {}
        }
        #endif
    }
}
