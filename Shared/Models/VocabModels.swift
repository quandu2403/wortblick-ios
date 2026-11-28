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

    public init(
        id: String,
        deckId: String,
        cefr: String,
        pos: PartOfSpeech,
        article: GrammaticalGender?,
        headword: String,
        ipa: String,
        plural: String?,
        verbForms: String?,
        comparative: String?,
        meaningVi: String,
        definitionDe: String,
        synonym: String?,
        antonym: String?,
        exampleDe: String,
        exampleVi: String,
        genderRuleTip: String?,
        structureNote: String?
    ) {
        self.id = id
        self.deckId = deckId
        self.cefr = cefr
        self.pos = pos
        self.article = article
        self.headword = headword
        self.ipa = ipa
        self.plural = plural
        self.verbForms = verbForms
        self.comparative = comparative
        self.meaningVi = meaningVi
        self.definitionDe = definitionDe
        self.synonym = synonym
        self.antonym = antonym
        self.exampleDe = exampleDe
        self.exampleVi = exampleVi
        self.genderRuleTip = genderRuleTip
        self.structureNote = structureNote
    }

    public var isCustomWord: Bool {
        deckId == UserDefaultsKeys.customDeckId
    }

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

    public init(
        id: String,
        title: String,
        subtitle: String,
        cefrRange: String,
        badgeText: String,
        defaultEnabled: Bool
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.cefrRange = cefrRange
        self.badgeText = badgeText
        self.defaultEnabled = defaultEnabled
    }

    public static let customDeck = VocabDeck(
        id: UserDefaultsKeys.customDeckId,
        title: "Từ vựng cá nhân của tôi",
        subtitle: "Từ mới bạn tự tạo hoặc dán nhanh từ vở ghi, giáo trình trên lớp",
        cefrRange: "Cá nhân",
        badgeText: "Tự tạo",
        defaultEnabled: true
    )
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
    public static let customDeckId = "custom_user_deck"
    public static let customWords = "wortblick.customWords"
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

// MARK: - Smart Custom Word & Bulk List Parser (Pure Foundation)

public enum CustomWordParser {
    /// Parses multi-line pasted vocabulary lists (`der Bahnhof (die Bahnhöfe) - Nhà ga trung tâm`).
    public static func parseBulk(_ rawText: String, defaultCefr: String = "A2") -> [VocabWord] {
        var results: [VocabWord] = []
        var seenKeys: Set<String> = []
        let lines = rawText.components(separatedBy: .newlines)

        for (idx, line) in lines.enumerated() {
            guard let word = parseLine(line, defaultCefr: defaultCefr, indexHint: idx) else { continue }
            let dedupKey = "\(word.spokenWord.lowercased()):\(word.pos.rawValue)"
            if !seenKeys.contains(dedupKey) {
                seenKeys.insert(dedupKey)
                results.append(word)
            }
        }
        return results
    }

    public static func parseLine(_ rawLine: String, defaultCefr: String = "A2", indexHint: Int = 0) -> VocabWord? {
        var line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !line.isEmpty, !line.hasPrefix("#"), !line.hasPrefix("//") else { return nil }

        // Strip leading list markers like "1. ", "- ", "• ", "* "
        if let range = line.range(of: #"^(\d+[\.\)]\s+|[-•\*]\s+)"#, options: .regularExpression) {
            line.removeSubrange(range)
        }

        // Optional 3rd column after "|" for German clue / example
        let pipeParts = line.components(separatedBy: "|").map { $0.trimmingCharacters(in: .whitespaces) }
        let mainPart = pipeParts[0]
        let extraDe = pipeParts.count > 1 ? pipeParts[1] : nil

        let separators = ["\t", " — ", " – ", " - ", " = ", " : ", " ; ", ": ", "; "]
        var germanSide = ""
        var vietSide = ""

        for sep in separators {
            if let splitRange = mainPart.range(of: sep) {
                germanSide = String(mainPart[..<splitRange.lowerBound]).trimmingCharacters(in: .whitespaces)
                vietSide = String(mainPart[splitRange.upperBound...]).trimmingCharacters(in: .whitespaces)
                break
            }
        }

        guard !germanSide.isEmpty, !vietSide.isEmpty else { return nil }

        // Extract optional morphology inside parentheses: e.g. `der Termin (die Termine)`
        var morphNote: String?
        if let openIdx = germanSide.firstIndex(of: "("),
           let closeIdx = germanSide.lastIndex(of: ")"),
           openIdx < closeIdx {
            let inside = String(germanSide[germanSide.index(after: openIdx)..<closeIdx]).trimmingCharacters(in: .whitespaces)
            if !inside.isEmpty {
                morphNote = inside
            }
            germanSide = String(germanSide[..<openIdx]).trimmingCharacters(in: .whitespaces)
        }

        // Detect article (`der`, `die`, `das`) or POS
        let tokens = germanSide.split(separator: " ").map(String.init)
        guard !tokens.isEmpty else { return nil }

        var pos: PartOfSpeech = .adjective
        var article: GrammaticalGender?
        var headword = germanSide

        let firstLower = tokens[0].lowercased()
        if tokens.count >= 2, let detectedGender = GrammaticalGender(rawValue: firstLower) {
            pos = .noun
            article = detectedGender
            headword = tokens.dropFirst().joined(separator: " ")
        } else if firstLower == "sich" && tokens.count >= 2 {
            pos = .verb
            headword = germanSide
        } else {
            let clean = germanSide.replacingOccurrences(of: "·", with: "")
            let firstChar = clean.first
            if let firstChar, firstChar.isUppercase {
                // Capitalized German word without explicit article -> default das/der/die suffix guess
                pos = .noun
                article = guessGender(for: clean)
                headword = germanSide
            } else if clean.hasSuffix("en") || clean.hasSuffix("eln") || clean.hasSuffix("ern") || clean.hasSuffix("tun") || clean.hasSuffix("sein") {
                pos = .verb
                headword = germanSide
            } else {
                pos = .adjective
                headword = germanSide
            }
        }

        return buildWord(
            pos: pos,
            article: article,
            headword: headword,
            morphology: morphNote,
            meaningVi: vietSide,
            definitionDe: extraDe,
            exampleDe: extraDe,
            exampleVi: nil,
            cefr: defaultCefr,
            indexHint: indexHint
        )
    }

    public static func buildWord(
        pos: PartOfSpeech,
        article: GrammaticalGender?,
        headword: String,
        morphology: String?,
        meaningVi: String,
        definitionDe: String?,
        exampleDe: String?,
        exampleVi: String?,
        cefr: String,
        indexHint: Int = 0
    ) -> VocabWord? {
        var cleanHead = headword.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanVi = meaningVi.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanHead.isEmpty, !cleanVi.isEmpty else { return nil }

        // Strip accidental leading article if user typed "der Bahnhof" inside noun headword box
        var resolvedArticle = article
        if pos == .noun {
            let parts = cleanHead.split(separator: " ").map(String.init)
            if parts.count >= 2, let g = GrammaticalGender(rawValue: parts[0].lowercased()) {
                resolvedArticle = g
                cleanHead = parts.dropFirst().joined(separator: " ")
            }
            if resolvedArticle == nil {
                resolvedArticle = guessGender(for: cleanHead)
            }
            // Ensure German noun starts uppercase
            if let first = cleanHead.first, first.isLowercase {
                cleanHead = first.uppercased() + cleanHead.dropFirst()
            }
        } else {
            resolvedArticle = nil
        }

        let morphTrim = morphology?.trimmingCharacters(in: .whitespacesAndNewlines)
        let plural: String?
        let verbForms: String?
        let comparative: String?

        switch pos {
        case .noun:
            if let morphTrim, !morphTrim.isEmpty {
                if morphTrim == "kein Pl." || morphTrim.hasPrefix("die ") {
                    plural = morphTrim
                } else if morphTrim.hasPrefix("-") && morphTrim.count > 1 {
                    plural = "die \(cleanHead)\(morphTrim.dropFirst())"
                } else {
                    plural = "die \(morphTrim)"
                }
            } else {
                plural = nil
            }
            verbForms = nil
            comparative = nil
        case .verb:
            plural = nil
            verbForms = (morphTrim?.isEmpty == false) ? morphTrim : "Động từ \(cefr)"
            comparative = nil
        case .adjective:
            plural = nil
            verbForms = nil
            comparative = (morphTrim?.isEmpty == false) ? morphTrim : "Tính từ \(cefr)"
        }

        let spoken = cleanHead.replacingOccurrences(of: "·", with: "")
        var defDe = (definitionDe?.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap { $0.isEmpty ? nil : $0 }
            ?? defaultGermanClue(pos: pos, article: resolvedArticle, spoken: spoken, cefr: cefr)
        if !defDe.hasSuffix(".") && !defDe.hasSuffix("?") && !defDe.hasSuffix("!") {
            defDe += "."
        }

        let exDe = (exampleDe?.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap { $0.isEmpty ? nil : $0 }
            ?? defaultExampleDe(pos: pos, article: resolvedArticle, spoken: spoken)
        let exVi = (exampleVi?.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap { $0.isEmpty ? nil : $0 }
            ?? "Từ vựng cá nhân: \(cleanVi)."

        let stamp = Int(Date().timeIntervalSince1970 * 1000) + indexHint
        let slug = cleanHead.lowercased()
            .replacingOccurrences(of: "·", with: "")
            .replacingOccurrences(of: "ä", with: "ae")
            .replacingOccurrences(of: "ö", with: "oe")
            .replacingOccurrences(of: "ü", with: "ue")
            .replacingOccurrences(of: "ß", with: "ss")
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .joined(separator: "_")

        return VocabWord(
            id: "custom_\(slug)_\(stamp)",
            deckId: UserDefaultsKeys.customDeckId,
            cefr: cefr,
            pos: pos,
            article: resolvedArticle,
            headword: cleanHead,
            ipa: approximateGermanIPA(spoken),
            plural: plural,
            verbForms: verbForms,
            comparative: comparative,
            meaningVi: cleanVi,
            definitionDe: defDe,
            synonym: nil,
            antonym: nil,
            exampleDe: exDe,
            exampleVi: exVi,
            genderRuleTip: pos == .noun ? genderTip(article: resolvedArticle, headword: spoken) : nil,
            structureNote: cleanHead.contains("·") ? "Động từ tách (trennbar): tiền tố đứng cuối câu đơn ở thì hiện tại." : nil
        )
    }

    private static func guessGender(for noun: String) -> GrammaticalGender {
        let low = noun.lowercased()
        for suf in ["ung", "heit", "keit", "schaft", "ion", "tät", "ik", "ei", "enz", "anz", "ur", "in"] {
            if low.endswith(suf) { return .die }
        }
        for suf in ["chen", "lein", "ment", "um", "ma"] {
            if low.endswith(suf) { return .das }
        }
        if low.endswith("e") { return .die }
        return .der
    }

    private static func genderTip(article: GrammaticalGender?, headword: String) -> String? {
        guard let article else { return nil }
        let low = headword.lowercased()
        if article == .die {
            for suf in ["ung", "heit", "keit", "schaft", "ion", "tät"] where low.endswith(suf) {
                return "Danh từ tận cùng bằng -\(suf) luôn mang giống cái (die)."
            }
        } else if article == .das {
            for suf in ["chen", "lein", "um", "ment"] where low.endswith(suf) {
                return "Danh từ tận cùng bằng -\(suf) mang giống trung (das)."
            }
        }
        return nil
    }

    private static func defaultGermanClue(pos: PartOfSpeech, article: GrammaticalGender?, spoken: String, cefr: String) -> String {
        switch pos {
        case .noun:
            let g = article?.latinName ?? "Nomen"
            return "Wichtiges Nomen (\(g)) aus deinem persönlichen Wortschatz (\(cefr))."
        case .verb:
            return "Wichtiges Verb für Alltag und Prüfung aus deiner eigenen Liste (\(cefr))."
        case .adjective:
            return "Nützliches Adjektiv aus deinem persönlichen Lernwortschatz (\(cefr))."
        }
    }

    private static func defaultExampleDe(pos: PartOfSpeech, article: GrammaticalGender?, spoken: String) -> String {
        switch pos {
        case .noun:
            let art = article?.rawValue ?? "das"
            return "Ich wiederhole heute das Wort „\(art) \(spoken)“ für die Prüfung."
        case .verb:
            return "Im Deutschkurs üben wir heute das Verb „\(spoken)“ im Satz."
        case .adjective:
            return "Das Wort „\(spoken)“ brauchen wir oft im Gespräch."
        }
    }

    public static func approximateGermanIPA(_ word: String) -> String {
        var s = word.lowercased()
        let pairs: [(String, String)] = [
            ("tsch", "tʃ"), ("sch", "ʃ"), ("ch", "ç"), ("ck", "k"),
            ("qu", "kv"), ("tion", "tsjoːn"), ("äu", "ɔɪ̯"), ("eu", "ɔɪ̯"),
            ("ei", "aɪ̯"), ("au", "aʊ̯"), ("ie", "iː"), ("ß", "s"),
            ("ä", "ɛ"), ("ö", "øː"), ("ü", "yː"), ("z", "ts"), ("w", "v"),
        ]
        for (k, v) in pairs {
            s = s.replacingOccurrences(of: k, with: v)
        }
        return "/\(s)/"
    }
}

private extension String {
    func endswith(_ suffix: String) -> Bool {
        hasSuffix(suffix)
    }
}
