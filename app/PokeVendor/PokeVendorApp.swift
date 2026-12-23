import SwiftUI

@main
struct PokeVendorApp: App {
    @State private var store = GameStore()
    @State private var nav = AppNav()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        // Card images come from the TCGplayer CDN. Keep them on disk between launches.
        URLCache.shared = URLCache(memoryCapacity: 64 << 20, diskCapacity: 512 << 20)
        #if DEBUG
        if !Verify.isOn { HangReports.shared.start() }
        #endif
    }

    private var game: some View {
        HubView()
            .environment(store)
            .environment(nav)
            .preferredColorScheme(.dark)
            .tint(Theme.cyan)
    }

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            // Guardrail aid: `-verify` checks the rules of the game and shows no game screen (Verify/Verify.swift).
            if Verify.isOn {
                VerifyView()
            } else if let i = ProcessInfo.processInfo.arguments.firstIndex(of: "-marks") {
                let args = ProcessInfo.processInfo.arguments
                MarkGallery(page: i + 1 < args.count ? Int(args[i + 1]) ?? 0 : 0)
            } else if let i = ProcessInfo.processInfo.arguments.firstIndex(of: "-foils") {
                let args = ProcessInfo.processInfo.arguments
                let num = { (k: Int) in k < args.count ? Double(args[k]) : nil }
                FoilGallery(page: Int(num(i + 1) ?? 0), tilt: (num(i + 2) ?? 0, num(i + 3) ?? 0))
                    .preferredColorScheme(.dark)
                    .tint(Theme.cyan)
            } else {
                game
            }
            #else
            game
            #endif
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { store.saveNow() }
        }
    }
}
