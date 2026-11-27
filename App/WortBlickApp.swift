import SwiftUI

public enum AppTab: String, CaseIterable, Identifiable {
    case today
    case decks
    case quiz
    case widgets

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .today: return "Hôm nay"
        case .decks: return "Kho từ"
        case .quiz: return "Phản xạ"
        case .widgets: return "Widgets"
        }
    }

    public var systemImage: String {
        switch self {
        case .today: return "calendar"
        case .decks: return "rectangle.stack"
        case .quiz: return "bolt.fill"
        case .widgets: return "square.grid.2x2"
        }
    }
}

@main
struct WortBlickApp: App {
    @StateObject private var store = StudyStore()
    @StateObject private var liveActivityManager = LiveActivityManager.shared
    @State private var selectedTab: AppTab = .today
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            MainTabView(selectedTab: $selectedTab)
                .environmentObject(store)
                .environmentObject(liveActivityManager)
                .preferredColorScheme(.light)
                .onAppear {
                    let args = CommandLine.arguments
                    if let idx = args.firstIndex(of: "-qaUrl"),
                       args.indices.contains(idx + 1),
                       let url = URL(string: args[idx + 1]) {
                        handleDeepLink(url)
                    }
                }
                .onOpenURL { url in
                    handleDeepLink(url)
                }
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase == .active {
                        liveActivityManager.refreshStatus()
                    }
                }
        }
    }

    private func handleDeepLink(_ url: URL) {
        guard url.scheme == "wortblick" else { return }
        switch url.host {
        case "today":
            selectedTab = .today
        case "word":
            let wordId = url.pathComponents.dropFirst().first
            if let wordId, VocabCatalog.shared.word(withId: wordId) != nil {
                store.focusedWordId = wordId
                selectedTab = .today
            }
        case "quiz":
            selectedTab = .quiz
        case "widgets":
            selectedTab = .widgets
        case "decks":
            selectedTab = .decks
        case "pinlock":
            let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            if let modeRaw = items.first(where: { $0.name == "mode" })?.value,
               let mode = DefinitionMode(rawValue: modeRaw) {
                store.definitionMode = mode
            }
            if let wpRaw = items.first(where: { $0.name == "wallpaper" })?.value,
               let preset = LockWallpaperPreset(rawValue: wpRaw) {
                store.wallpaperPreset = preset
            }
            if let wordId = items.first(where: { $0.name == "word" })?.value,
               let word = VocabCatalog.shared.word(withId: wordId) {
                store.pinWordToLockScreen(word)
            } else {
                store.pinWordToLockScreen(store.currentLockWord)
            }
            selectedTab = .widgets
        default:
            break
        }
    }
}
