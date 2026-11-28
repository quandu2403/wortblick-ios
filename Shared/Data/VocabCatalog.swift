import Foundation

/// Loads bundled `vocab_bundle.json` and merges user-created custom words cleanly across App and Intents.
public final class VocabCatalog: Sendable {
    public static let shared = VocabCatalog()

    public let bundle: VocabBundle
    public let decks: [VocabDeck]
    public let allWords: [VocabWord]
    private let wordsById: [String: VocabWord]
    private let decksById: [String: VocabDeck]

    private init() {
        let loaded = Self.loadBundle() ?? Self.fallbackBundle()
        self.bundle = loaded
        self.decks = loaded.decks
        self.allWords = loaded.words
        self.wordsById = Dictionary(uniqueKeysWithValues: loaded.words.map { ($0.id, $0) })
        self.decksById = Dictionary(uniqueKeysWithValues: loaded.decks.map { ($0.id, $0) })
    }

    public func persistedCustomWords(from defaults: UserDefaults = .standard) -> [VocabWord] {
        guard let data = defaults.data(forKey: UserDefaultsKeys.customWords),
              let decoded = try? JSONDecoder().decode([VocabWord].self, from: data) else {
            return []
        }
        return decoded
    }

    public func word(withId id: String, defaults: UserDefaults = .standard) -> VocabWord? {
        if let bundled = wordsById[id] {
            return bundled
        }
        return persistedCustomWords(from: defaults).first { $0.id == id }
    }

    public func deck(withId id: String) -> VocabDeck? {
        if id == UserDefaultsKeys.customDeckId {
            return VocabDeck.customDeck
        }
        return decksById[id]
    }

    public func deckTitle(for word: VocabWord) -> String {
        if word.deckId == UserDefaultsKeys.customDeckId {
            return VocabDeck.customDeck.title
        }
        return decksById[word.deckId]?.title ?? "Goethe \(word.cefr)"
    }

    public func defaultEnabledDeckIds() -> Set<String> {
        let defaults = decks.filter(\.defaultEnabled).map(\.id)
        var base = defaults.isEmpty ? Set(decks.map(\.id)) : Set(defaults)
        base.insert(UserDefaultsKeys.customDeckId)
        return base
    }

    public func words(
        forDeckIds deckIds: Set<String>,
        excludingKnown knownIds: Set<String> = [],
        customWords: [VocabWord]? = nil
    ) -> [VocabWord] {
        let resolvedCustom = customWords ?? persistedCustomWords()
        let includeCustom = deckIds.isEmpty || deckIds.contains(UserDefaultsKeys.customDeckId)
        let customPool = includeCustom ? resolvedCustom : []
        let bundledPool = deckIds.isEmpty ? allWords : allWords.filter { deckIds.contains($0.deckId) }
        let combined = customPool + bundledPool
        let filtered = combined.filter { !knownIds.contains($0.id) }
        if !filtered.isEmpty {
            return filtered
        }
        return combined.isEmpty ? allWords : combined
    }

    public func nounWords(forDeckIds deckIds: Set<String>, customWords: [VocabWord]? = nil) -> [VocabWord] {
        let scoped = words(forDeckIds: deckIds, customWords: customWords).filter { $0.pos == .noun && $0.article != nil }
        return scoped.isEmpty ? allWords.filter { $0.pos == .noun && $0.article != nil } : scoped
    }

    /// Deterministic time-slot rotation so WidgetKit timelines cycle through words cleanly without App Groups.
    public func word(forTimeSlot date: Date, deckIds: Set<String>, intervalMinutes: Int = 30) -> VocabWord {
        let pool = words(forDeckIds: deckIds, customWords: [])
        guard !pool.isEmpty else { return Self.fallbackWords[0] }
        let slotSeconds = max(60, intervalMinutes * 60)
        let slot = Int(date.timeIntervalSince1970) / slotSeconds
        let idx = abs(slot) % pool.count
        return pool[idx]
    }

    private static func loadBundle() -> VocabBundle? {
        let candidates: [URL?] = [
            Bundle.main.url(forResource: "vocab_bundle", withExtension: "json"),
            Bundle.main.url(forResource: "vocab_bundle", withExtension: "json", subdirectory: "Resources"),
        ]
        for case let url? in candidates {
            if let data = try? Data(contentsOf: url),
               let decoded = try? JSONDecoder().decode(VocabBundle.self, from: data),
               !decoded.words.isEmpty {
                return decoded
            }
        }
        return nil
    }

    private static func fallbackBundle() -> VocabBundle {
        VocabBundle(
            version: 2,
            title: "WortBlick Fallback",
            decks: [
                VocabDeck(
                    id: "goethe_a2_core",
                    title: "Goethe-Zertifikat A2 Trọng tâm",
                    subtitle: "Từ vựng cốt lõi A2",
                    cefrRange: "A2",
                    badgeText: "Trọng tâm",
                    defaultEnabled: true
                )
            ],
            words: fallbackWords
        )
    }

    private static let fallbackWords: [VocabWord] = [
        VocabWord(
            id: "a2_erfolg",
            deckId: "goethe_a2_core",
            cefr: "A2",
            pos: .noun,
            article: .der,
            headword: "Erfolg",
            ipa: "/ɛɐ̯ˈfɔlk/",
            plural: "die Erfolge",
            verbForms: nil,
            comparative: nil,
            meaningVi: "Thành công, kết quả đạt được sau nỗ lực",
            definitionDe: "Ein gutes Ergebnis nach viel Arbeit und Mühe.",
            synonym: "das Ergebnis",
            antonym: "der Misserfolg",
            exampleDe: "Mit täglicher Übung kommt der Erfolg beim Deutschlernen.",
            exampleVi: "Luyện tập mỗi ngày sẽ mang lại thành công khi học tiếng Đức.",
            genderRuleTip: nil,
            structureNote: nil
        )
    ]
}
