import FamilyControls
import SwiftUI

@main struct TrinityApp: App {
    @State private var store = Store()

    var body: some Scene {
        WindowGroup {
            Root()
                .environment(store)
                .foregroundStyle(Theme.fg)
                .tint(Theme.fg)
                .preferredColorScheme(.dark)
        }
    }
}

struct Root: View {
    @Environment(Store.self) private var store
    @ObservedObject private var center = AuthorizationCenter.shared

    var body: some View {
        #if targetEnvironment(simulator)
        let approved = true
        #else
        let approved = center.authorizationStatus == .approved
        #endif
        if !approved {
            Welcome()
        } else if let lock = store.lock {
            LockedView(lock: lock)
        } else {
            HomeView()
        }
    }
}

struct Welcome: View {
    @State private var error: String?

    var body: some View {
        ZStack {
            Backdrop()
            VStack(alignment: .leading, spacing: 0) {
                Text("Trinity").font(.system(size: 28, weight: .semibold)).padding(.top, 24)
                Spacer()
                Tile(title: "Kitchen", mode: Mode(name: "Sleep", symbol: "moon.fill", tint: 0), uid: "04:A2:1F:7C:55:61:80")
                Text("Tap a card to lock apps. Only that card unlocks them.").font(.system(size: 17, weight: .medium)).padding(.top, 32)
                Text("Trinity uses Screen Time to block apps. Nothing leaves your phone.").font(.system(size: 15)).dim().padding(.top, 8)
                if let error { Text(error).font(.system(size: 14)).foregroundStyle(.red.opacity(0.8)).padding(.top, 12) }
                Spacer()
                GlassButton(title: "Allow Screen Time", symbol: "hourglass") {
                    Task {
                        do { try await AuthorizationCenter.shared.requestAuthorization(for: .individual) } catch { self.error = error.localizedDescription }
                    }
                }
                .padding(.bottom, 8)
            }
            .padding(.horizontal, 24)
        }
    }
}
