import CoreText
import SwiftUI

enum BundledFontRegistrar {
    static let files = [
        "Bangers-Regular.ttf",
        "Fredoka-Variable.ttf",
        "Creepster-Regular.ttf",
        "Orbitron-Variable.ttf",
        "SpecialElite-Regular.ttf",
        "Karantina-Bold.ttf",
        "Rubik-Variable.ttf",
        "FrankRuhlLibre-Variable.ttf",
        "ComicNeue-Bold.ttf"
    ]

    static func register() {
        guard let fonts = BundledWebLocator.webRoot()?.appendingPathComponent("fonts", isDirectory: true) else { return }
        for name in files {
            CTFontManagerRegisterFontsForURL(fonts.appendingPathComponent(name) as CFURL, .process, nil)
        }
    }
}

@main
struct ComicWritingRoomApp: App {
    init() {
        WritingSyncRegistry.shared.useLocalOnly()
        BundledFontRegistrar.register()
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
