import ActivityKit
import AppIntents
import Foundation
import WidgetKit

// MARK: - AppEnums for Home Screen Widget Configuration

public enum DeckSelectionEnum: String, AppEnum {
    case allActive
    case a1Review
    case a2Core
    case dailyTopics
    case separableVerbs
    case genderTraps
    case bridgeB1

    public static var typeDisplayRepresentation: TypeDisplayRepresentation {
        TypeDisplayRepresentation(name: "Bộ từ vựng")
    }

    public static var caseDisplayRepresentations: [DeckSelectionEnum: DisplayRepresentation] {
        [
            .allActive: DisplayRepresentation(title: "Goethe A1 + A2 (Tổng hợp ~1.300 từ)"),
            .a1Review: DisplayRepresentation(title: "Con người, Gia đình & Nền tảng A1"),
            .a2Core: DisplayRepresentation(title: "Hành chính, Học tập & Công việc A2"),
            .dailyTopics: DisplayRepresentation(title: "Nhà cửa, Ẩm thực, Đi lại & Y tế"),
            .separableVerbs: DisplayRepresentation(title: "Động từ tách & Phản thân"),
            .genderTraps: DisplayRepresentation(title: "Bẫy mạo từ & Cặp tính từ"),
            .bridgeB1: DisplayRepresentation(title: "Bước đệm Goethe B1 (~300 từ)"),
        ]
    }

    public var deckIds: Set<String> {
        switch self {
        case .allActive:
            return VocabCatalog.shared.defaultEnabledDeckIds()
        case .a1Review:
            return ["goethe_a1_review"]
        case .a2Core:
            return ["goethe_a2_core", "work_school_a1_a2"]
        case .dailyTopics:
            return ["housing_furniture_a1_a2", "food_shopping_a1_a2", "travel_transport_a1_a2", "health_body_a1_a2", "leisure_media_a1_a2"]
        case .separableVerbs:
            return ["separable_verbs_a1_a2"]
        case .genderTraps:
            return ["gender_traps_a1_a2", "adjectives_connectors_a1_a2"]
        case .bridgeB1:
            return ["bridge_b1"]
        }
    }
}

public enum DefinitionModeEnum: String, AppEnum {
    case bilingual
    case vietnamese
    case germanDaF

    public static var typeDisplayRepresentation: TypeDisplayRepresentation {
        TypeDisplayRepresentation(name: "Kiểu giải nghĩa")
    }

    public static var caseDisplayRepresentations: [DefinitionModeEnum: DisplayRepresentation] {
        [
            .bilingual: DisplayRepresentation(title: "Song ngữ gọn (Việt + Đức)"),
            .vietnamese: DisplayRepresentation(title: "Tiếng Việt trau chuốt"),
            .germanDaF: DisplayRepresentation(title: "Thuần Đức 1 câu (DaF)"),
        ]
    }

    public var modelValue: DefinitionMode {
        DefinitionMode(rawValue: rawValue) ?? .bilingual
    }
}

public enum WidgetThemeEnum: String, AppEnum {
    case warmKartei
    case oledDark
    case pastelMinimal

    public static var typeDisplayRepresentation: TypeDisplayRepresentation {
        TypeDisplayRepresentation(name: "Chủ đề Widget")
    }

    public static var caseDisplayRepresentations: [WidgetThemeEnum: DisplayRepresentation] {
        [
            .warmKartei: DisplayRepresentation(title: "Giấy ấm Kartei"),
            .oledDark: DisplayRepresentation(title: "Đêm tối OLED"),
            .pastelMinimal: DisplayRepresentation(title: "Tối giản Pastel"),
        ]
    }

    public var modelValue: WidgetTheme {
        WidgetTheme(rawValue: rawValue) ?? .warmKartei
    }
}

// MARK: - Home Screen Widget Configuration Intent

public struct WortBlickWidgetConfigIntent: WidgetConfigurationIntent {
    public static var title: LocalizedStringResource = "Cấu hình Widget WortBlick"
    public static var description = IntentDescription("Chọn chủ đề từ vựng Goethe A1–B1, kiểu giải nghĩa và màu nền Widget.")

    @Parameter(title: "Bộ từ", default: .allActive)
    public var deck: DeckSelectionEnum

    @Parameter(title: "Kiểu giải nghĩa", default: .bilingual)
    public var definitionMode: DefinitionModeEnum

    @Parameter(title: "Chủ đề màu", default: .warmKartei)
    public var theme: WidgetThemeEnum

    public init() {}
}

// MARK: - Live Activity Interactive Intents (Run on Locked Screen without Face ID & in Main App Process)

private func isSpoilerEnabledInDefaults(_ defaults: UserDefaults) -> Bool {
    if defaults.object(forKey: UserDefaultsKeys.lockSpoilerEnabled) == nil {
        return true
    }
    return defaults.bool(forKey: UserDefaultsKeys.lockSpoilerEnabled)
}

public struct RevealLockMeaningIntent: LiveActivityIntent {
    public static var title: LocalizedStringResource = "Mở nghĩa tiếng Việt trên Lock Screen"
    public static var description = IntentDescription("Gỡ mờ dòng nghĩa tiếng Việt để kiểm tra kết quả tự đoán ngay trên màn hình khóa.")
    public static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed

    public init() {}

    public func perform() async throws -> some IntentResult {
        let defaults = UserDefaults.standard
        defaults.set(true, forKey: UserDefaultsKeys.lockMeaningRevealed)

        let savedDecks = defaults.stringArray(forKey: UserDefaultsKeys.activeDeckIds)
        let activeDecks = savedDecks.map(Set.init) ?? VocabCatalog.shared.defaultEnabledDeckIds()
        let knownIds = Set(defaults.stringArray(forKey: UserDefaultsKeys.alreadyKnownIds) ?? [])
        let modeRaw = defaults.string(forKey: UserDefaultsKeys.definitionMode) ?? DefinitionMode.bilingual.rawValue
        let mode = DefinitionMode(rawValue: modeRaw) ?? .bilingual

        let pool = VocabCatalog.shared.words(forDeckIds: activeDecks, excludingKnown: knownIds)
        guard !pool.isEmpty else { return .result() }
        let idx = defaults.integer(forKey: UserDefaultsKeys.lockCursorIndex) % pool.count
        let word = pool[max(0, idx)]

        let newState = WortBlickActivityAttributes.ContentState.from(
            word: word,
            mode: mode,
            deckTitle: VocabCatalog.shared.deckTitle(for: word),
            isMeaningRevealed: true
        )

        for activity in Activity<WortBlickActivityAttributes>.activities {
            await activity.update(ActivityContent(state: newState, staleDate: nil))
        }
        return .result()
    }
}

public struct NextLockWordIntent: LiveActivityIntent {
    public static var title: LocalizedStringResource = "Đổi từ tiếp theo trên Lock Screen"
    public static var description = IntentDescription("Chuyển sang từ vựng tiếp theo và làm mờ lại nghĩa tiếng Việt để đoán mới.")
    public static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed

    public init() {}

    public func perform() async throws -> some IntentResult {
        let defaults = UserDefaults.standard
        let savedDecks = defaults.stringArray(forKey: UserDefaultsKeys.activeDeckIds)
        let activeDecks = savedDecks.map(Set.init) ?? VocabCatalog.shared.defaultEnabledDeckIds()
        let knownIds = Set(defaults.stringArray(forKey: UserDefaultsKeys.alreadyKnownIds) ?? [])
        let modeRaw = defaults.string(forKey: UserDefaultsKeys.definitionMode) ?? DefinitionMode.bilingual.rawValue
        let mode = DefinitionMode(rawValue: modeRaw) ?? .bilingual
        let spoilerOn = isSpoilerEnabledInDefaults(defaults)

        let pool = VocabCatalog.shared.words(forDeckIds: activeDecks, excludingKnown: knownIds)
        guard !pool.isEmpty else { return .result() }

        let nextIndex = (defaults.integer(forKey: UserDefaultsKeys.lockCursorIndex) + 1) % pool.count
        defaults.set(nextIndex, forKey: UserDefaultsKeys.lockCursorIndex)
        defaults.set(!spoilerOn, forKey: UserDefaultsKeys.lockMeaningRevealed)

        let nextWord = pool[nextIndex]
        let deckTitle = VocabCatalog.shared.deckTitle(for: nextWord)
        let newState = WortBlickActivityAttributes.ContentState.from(
            word: nextWord,
            mode: mode,
            deckTitle: deckTitle,
            isMeaningRevealed: !spoilerOn
        )

        for activity in Activity<WortBlickActivityAttributes>.activities {
            await activity.update(ActivityContent(state: newState, staleDate: nil))
        }
        return .result()
    }
}

public struct ToggleLockModeIntent: LiveActivityIntent {
    public static var title: LocalizedStringResource = "Đổi kiểu giải nghĩa trên Lock Screen"
    public static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed

    public init() {}

    public func perform() async throws -> some IntentResult {
        let defaults = UserDefaults.standard
        let currentRaw = defaults.string(forKey: UserDefaultsKeys.definitionMode) ?? DefinitionMode.bilingual.rawValue
        let current = DefinitionMode(rawValue: currentRaw) ?? .bilingual
        let all = DefinitionMode.allCases
        let next = all[(all.firstIndex(of: current).map { $0 + 1 } ?? 0) % all.count]
        defaults.set(next.rawValue, forKey: UserDefaultsKeys.definitionMode)

        let savedDecks = defaults.stringArray(forKey: UserDefaultsKeys.activeDeckIds)
        let activeDecks = savedDecks.map(Set.init) ?? VocabCatalog.shared.defaultEnabledDeckIds()
        let knownIds = Set(defaults.stringArray(forKey: UserDefaultsKeys.alreadyKnownIds) ?? [])
        let spoilerOn = isSpoilerEnabledInDefaults(defaults)
        let pool = VocabCatalog.shared.words(forDeckIds: activeDecks, excludingKnown: knownIds)
        let idx = defaults.integer(forKey: UserDefaultsKeys.lockCursorIndex) % max(1, pool.count)
        guard let word = pool.indices.contains(idx) ? pool[idx] : pool.first else { return .result() }

        let newState = WortBlickActivityAttributes.ContentState.from(
            word: word,
            mode: next,
            deckTitle: VocabCatalog.shared.deckTitle(for: word),
            isMeaningRevealed: !spoilerOn
        )
        for activity in Activity<WortBlickActivityAttributes>.activities {
            await activity.update(ActivityContent(state: newState, staleDate: nil))
        }
        return .result()
    }
}

// MARK: - Interactive Home Screen Quiz Intent

public struct AnswerQuizWidgetIntent: AppIntent {
    public static var title: LocalizedStringResource = "Trả lời nhanh der/die/das trên Widget"

    @Parameter(title: "Word ID")
    public var wordId: String

    @Parameter(title: "Guessed Article")
    public var guessedArticle: String

    public init() {
        self.wordId = ""
        self.guessedArticle = ""
    }

    public init(wordId: String, guessedArticle: String) {
        self.wordId = wordId
        self.guessedArticle = guessedArticle
    }

    public func perform() async throws -> some IntentResult {
        let defaults = UserDefaults.standard
        defaults.set(wordId, forKey: UserDefaultsKeys.widgetQuizWordId)
        defaults.set(guessedArticle, forKey: UserDefaultsKeys.widgetQuizSelectedArticle)
        WidgetCenter.shared.reloadTimelines(ofKind: "WortBlickQuizWidget")
        return .result()
    }
}

public struct NextQuizWidgetIntent: AppIntent {
    public static var title: LocalizedStringResource = "Đổi câu đố der/die/das tiếp theo"

    public init() {}

    public func perform() async throws -> some IntentResult {
        let defaults = UserDefaults.standard
        let nextSeed = defaults.integer(forKey: UserDefaultsKeys.widgetQuizSeed) + 1
        defaults.set(nextSeed, forKey: UserDefaultsKeys.widgetQuizSeed)
        defaults.removeObject(forKey: UserDefaultsKeys.widgetQuizWordId)
        defaults.removeObject(forKey: UserDefaultsKeys.widgetQuizSelectedArticle)
        WidgetCenter.shared.reloadTimelines(ofKind: "WortBlickQuizWidget")
        return .result()
    }
}
