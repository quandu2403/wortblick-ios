import Foundation

/// Dictionary part-of-speech classification rendered as crisp italic symbols (`n.`, `adj.`, `v.`).
public enum PartOfSpeech: String, Codable, CaseIterable, Sendable {
    case noun = "n"
    case adjective = "adj"
    case verb = "v"

    public var symbol: String {
        "\(rawValue)."
    }

    public var vietnameseLabel: String {
        switch self {
        case .noun: return "Danh từ"
        case .adjective: return "Tính từ"
        case .verb: return "Động từ"
        }
    }
}

/// Grammatical gender for German nouns.
public enum GrammaticalGender: String, Codable, CaseIterable, Sendable {
    case der
    case die
    case das

    public var vietnameseName: String {
        switch self {
        case .der: return "Giống đực"
        case .die: return "Giống cái"
        case .das: return "Giống trung"
        }
    }

    public var latinName: String {
        switch self {
        case .der: return "Maskulin"
        case .die: return "Feminin"
        case .das: return "Neutrum"
        }
    }
}

/// Visual accent category for the glowing left rail and typography highlights.
public enum AccentKind: String, Codable, Hashable, Sendable {
    case masculine
    case feminine
    case neuter
    case adjective
    case verb
}

/// Definition style shown on the Lock Screen & Home Screen widgets.
public enum DefinitionMode: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case bilingual
    case vietnamese
    case germanDaF

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .bilingual: return "Song ngữ gọn"
        case .vietnamese: return "Việt trau chuốt"
        case .germanDaF: return "Thuần Đức (DaF)"
        }
    }

    public var subtitle: String {
        switch self {
        case .bilingual: return "Nghĩa tiếng Việt + 1 câu giải nghĩa Đức in nghiêng"
        case .vietnamese: return "Chỉ hiển thị nghĩa tiếng Việt mượt mà"
        case .germanDaF: return "1 câu giải nghĩa tiếng Đức ngắn chuẩn A1–A2"
        }
    }
}

/// Wallpaper presets for live Lock Screen preview inside Widget Studio.
public enum LockWallpaperPreset: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case nordicAurora
    case cosmosAlpine
    case velvetPlum

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .nordicAurora: return "Nordic Aurora"
        case .cosmosAlpine: return "Cosmos Alpine"
        case .velvetPlum: return "Velvet Plum"
        }
    }
}

/// Surface theme for Home Screen widgets.
public enum WidgetTheme: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case warmKartei
    case oledDark
    case pastelMinimal

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .warmKartei: return "Giấy ấm Kartei"
        case .oledDark: return "Đêm tối OLED"
        case .pastelMinimal: return "Tối giản Pastel"
        }
    }
}

/// Core German vocabulary entry shared between App and WidgetKit targets.
public struct VocabWord: Codable, Identifiable, Equatable, Hashable, Sendable {
    public let id: String
    public let deckId: String
    public let cefr: String
    public let pos: PartOfSpeech
    public let article: GrammaticalGender?
    public let headword: String
    public let ipa: String
    public let plural: String?
    public let verbForms: String?
    public let comparative: String?
    public let meaningVi: String
    public let definitionDe: String
    public let synonym: String?
    public let antonym: String?
    public let exampleDe: String
    public let exampleVi: String
    public let genderRuleTip: String?
    public let structureNote: String?

    public var accentKind: AccentKind {
        switch pos {
        case .noun:
            switch article {
            case .der: return .masculine
            case .die: return .feminine
            case .das, .none: return .neuter
            }
        case .adjective:
            return .adjective
        case .verb:
            return .verb
        }
    }

    public var displayTitle: String {
        if let article {
            return "\(article.rawValue) \(headword)"
        }
        return headword
    }

    /// Clean spoken form with interpunct separator stripped (`an·fangen` -> `anfangen`).
    public var spokenWord: String {
        headword.replacingOccurrences(of: "·", with: "")
    }

    public var spokenDisplayTitle: String {
        if let article {
            return "\(article.rawValue) \(spokenWord)"
        }
        return spokenWord
    }

    public var pluralDisplay: String? {
        guard let plural, !plural.isEmpty else { return nil }
        if plural == "kein Pl." {
            return "kein Pl."
        }
        return "Pl. \(plural)"
    }

    public var relationsLine: String {
        var parts: [String] = []
        if let pluralDisplay {
            parts.append(pluralDisplay)
        } else if let verbForms, !verbForms.isEmpty {
            parts.append(verbForms)
        }
        if let synonym, !synonym.isEmpty {
            parts.append("≈ \(synonym)")
        }
        if let antonym, !antonym.isEmpty {
            parts.append("↔ \(antonym)")
        }
        if let comparative, !comparative.isEmpty, pos == .adjective {
            let shortComp = comparative.components(separatedBy: " · ").first ?? comparative
            parts.append(shortComp)
        }
        return parts.joined(separator: "  ·  ")
    }
}

public struct VocabDeck: Codable, Identifiable, Equatable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let cefrRange: String
    public let badgeText: String
    public let defaultEnabled: Bool
}

public struct VocabBundle: Codable, Sendable {
    public let version: Int
    public let title: String
    public let decks: [VocabDeck]
    public let words: [VocabWord]
}

/// Lightweight SM-2-inspired spaced repetition state per word ID.
public struct SRSRecord: Codable, Equatable, Sendable {
    public var repetitions: Int
    public var intervalDays: Double
    public var easeFactor: Double
    public var nextReviewDate: Date
    public var lastReviewedAt: Date

    public init(
        repetitions: Int = 0,
        intervalDays: Double = 0,
        easeFactor: Double = 2.5,
        nextReviewDate: Date = .now,
        lastReviewedAt: Date = .now
    ) {
        self.repetitions = repetitions
        self.intervalDays = intervalDays
        self.easeFactor = easeFactor
        self.nextReviewDate = nextReviewDate
        self.lastReviewedAt = lastReviewedAt
    }
}

public enum UserDefaultsKeys {
    public static let activeDeckIds = "wortblick.activeDeckIds"
    public static let definitionMode = "wortblick.definitionMode"
    public static let wallpaperPreset = "wortblick.wallpaperPreset"
    public static let widgetTheme = "wortblick.widgetTheme"
    public static let rotationMinutes = "wortblick.rotationMinutes"
    public static let srsRecords = "wortblick.srsRecords"
    public static let alreadyKnownIds = "wortblick.alreadyKnownIds"
    public static let starredIds = "wortblick.starredIds"
    public static let streakDays = "wortblick.streakDays"
    public static let lastStudyDate = "wortblick.lastStudyDate"
    public static let todayReviewedCount = "wortblick.todayReviewedCount"
    public static let dailyGoal = "wortblick.dailyGoal"
    public static let lockCursorIndex = "wortblick.lockCursorIndex"
    public static let lockSpoilerEnabled = "wortblick.lockSpoilerEnabled"
    public static let lockMeaningRevealed = "wortblick.lockMeaningRevealed"
    public static let widgetQuizWordId = "wortblick.widgetQuizWordId"
    public static let widgetQuizSelectedArticle = "wortblick.widgetQuizSelectedArticle"
    public static let widgetQuizSeed = "wortblick.widgetQuizSeed"
}
