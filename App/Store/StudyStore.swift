import AVFoundation
import Combine
import Foundation
import SwiftUI
import WidgetKit

/// Central persisted study state: 1,600+ bundled words + user custom words, SRS queue, known dismissals, starred notebook, and TTS.
@MainActor
public final class StudyStore: ObservableObject {
    @Published public var customWords: [VocabWord] {
        didSet {
            persistCustomWords()
            syncCurrentLockWordIfNeeded()
        }
    }

    @Published public var activeDeckIds: Set<String> {
        didSet {
            defaults.set(Array(activeDeckIds), forKey: UserDefaultsKeys.activeDeckIds)
            WidgetCenter.shared.reloadAllTimelines()
            syncCurrentLockWordIfNeeded()
        }
    }

    @Published public var definitionMode: DefinitionMode {
        didSet {
            defaults.set(definitionMode.rawValue, forKey: UserDefaultsKeys.definitionMode)
            WidgetCenter.shared.reloadAllTimelines()
            syncCurrentLockWordIfNeeded()
        }
    }

    @Published public var lockSpoilerEnabled: Bool {
        didSet {
            defaults.set(lockSpoilerEnabled, forKey: UserDefaultsKeys.lockSpoilerEnabled)
            syncCurrentLockWordIfNeeded()
        }
    }

    @Published public var wallpaperPreset: LockWallpaperPreset {
        didSet {
            defaults.set(wallpaperPreset.rawValue, forKey: UserDefaultsKeys.wallpaperPreset)
        }
    }

    @Published public var widgetTheme: WidgetTheme {
        didSet {
            defaults.set(widgetTheme.rawValue, forKey: UserDefaultsKeys.widgetTheme)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    @Published public var rotationMinutes: Int {
        didSet {
            defaults.set(rotationMinutes, forKey: UserDefaultsKeys.rotationMinutes)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    @Published public var srsRecords: [String: SRSRecord] {
        didSet { persistRecords() }
    }

    @Published public var alreadyKnownIds: Set<String> {
        didSet {
            defaults.set(Array(alreadyKnownIds), forKey: UserDefaultsKeys.alreadyKnownIds)
            syncCurrentLockWordIfNeeded()
        }
    }

    @Published public var starredIds: Set<String> {
        didSet { defaults.set(Array(starredIds), forKey: UserDefaultsKeys.starredIds) }
    }

    @Published public var streakDays: Int {
        didSet { defaults.set(streakDays, forKey: UserDefaultsKeys.streakDays) }
    }

    @Published public var todayReviewedCount: Int {
        didSet { defaults.set(todayReviewedCount, forKey: UserDefaultsKeys.todayReviewedCount) }
    }

    @Published public var dailyGoal: Int {
        didSet { defaults.set(dailyGoal, forKey: UserDefaultsKeys.dailyGoal) }
    }

    @Published public var focusedWordId: String?

    private let catalog = VocabCatalog.shared
    private let defaults = UserDefaults.standard
    private let synthesizer = AVSpeechSynthesizer()

    public init() {
        if let customData = defaults.data(forKey: UserDefaultsKeys.customWords),
           let decodedCustom = try? JSONDecoder().decode([VocabWord].self, from: customData) {
            self.customWords = decodedCustom
        } else {
            self.customWords = []
        }

        let savedDecks = defaults.stringArray(forKey: UserDefaultsKeys.activeDeckIds)
        self.activeDeckIds = savedDecks.map(Set.init) ?? VocabCatalog.shared.defaultEnabledDeckIds()

        let modeRaw = defaults.string(forKey: UserDefaultsKeys.definitionMode) ?? DefinitionMode.bilingual.rawValue
        self.definitionMode = DefinitionMode(rawValue: modeRaw) ?? .bilingual

        if defaults.object(forKey: UserDefaultsKeys.lockSpoilerEnabled) == nil {
            self.lockSpoilerEnabled = true
        } else {
            self.lockSpoilerEnabled = defaults.bool(forKey: UserDefaultsKeys.lockSpoilerEnabled)
        }

        let wallpaperRaw = defaults.string(forKey: UserDefaultsKeys.wallpaperPreset) ?? LockWallpaperPreset.nordicAurora.rawValue
        self.wallpaperPreset = LockWallpaperPreset(rawValue: wallpaperRaw) ?? .nordicAurora

        let widgetRaw = defaults.string(forKey: UserDefaultsKeys.widgetTheme) ?? WidgetTheme.warmKartei.rawValue
        self.widgetTheme = WidgetTheme(rawValue: widgetRaw) ?? .warmKartei

        let rot = defaults.integer(forKey: UserDefaultsKeys.rotationMinutes)
        self.rotationMinutes = rot > 0 ? rot : 30

        if let data = defaults.data(forKey: UserDefaultsKeys.srsRecords),
           let decoded = try? JSONDecoder().decode([String: SRSRecord].self, from: data) {
            self.srsRecords = decoded
        } else {
            self.srsRecords = [:]
        }

        self.alreadyKnownIds = Set(defaults.stringArray(forKey: UserDefaultsKeys.alreadyKnownIds) ?? [])
        self.starredIds = Set(defaults.stringArray(forKey: UserDefaultsKeys.starredIds) ?? [])

        let savedStreak = defaults.integer(forKey: UserDefaultsKeys.streakDays)
        self.streakDays = max(1, savedStreak)

        let savedGoal = defaults.integer(forKey: UserDefaultsKeys.dailyGoal)
        self.dailyGoal = savedGoal > 0 ? savedGoal : 20

        let todayKey = Self.dayKey(for: .now)
        let lastDate = defaults.string(forKey: UserDefaultsKeys.lastStudyDate)
        if lastDate == todayKey {
            self.todayReviewedCount = defaults.integer(forKey: UserDefaultsKeys.todayReviewedCount)
        } else {
            self.todayReviewedCount = 0
            defaults.set(0, forKey: UserDefaultsKeys.todayReviewedCount)
        }
    }

    // MARK: - Combined Corpus & Custom Word Management

    public var allAvailableWords: [VocabWord] {
        customWords + catalog.allWords
    }

    public func addCustomWord(_ word: VocabWord, pinToLock: Bool = false) {
        let key = "\(word.spokenWord.lowercased()):\(word.pos.rawValue)"
        customWords.removeAll { "\($0.spokenWord.lowercased()):\($0.pos.rawValue)" == key }
        customWords.insert(word, at: 0)
        activeDeckIds.insert(UserDefaultsKeys.customDeckId)
        focusedWordId = word.id
        if pinToLock {
            pinWordToLockScreen(word)
        }
    }

    @discardableResult
    public func addCustomWordsBulk(_ words: [VocabWord]) -> Int {
        guard !words.isEmpty else { return 0 }
        var existingKeys = Set(customWords.map { "\($0.spokenWord.lowercased()):\($0.pos.rawValue)" })
        var inserted: [VocabWord] = []
        for w in words {
            let key = "\(w.spokenWord.lowercased()):\(w.pos.rawValue)"
            if !existingKeys.contains(key) {
                existingKeys.insert(key)
                inserted.append(w)
            }
        }
        guard !inserted.isEmpty else { return 0 }
        customWords = inserted + customWords
        activeDeckIds.insert(UserDefaultsKeys.customDeckId)
        focusedWordId = inserted.first?.id
        return inserted.count
    }

    public func deleteCustomWord(withId id: String) {
        customWords.removeAll { $0.id == id }
        starredIds.remove(id)
        alreadyKnownIds.remove(id)
        if focusedWordId == id {
            focusedWordId = nil
        }
    }

    // MARK: - Word Selection & SRS Queue

    public var activePoolWords: [VocabWord] {
        catalog.words(forDeckIds: activeDeckIds, excludingKnown: alreadyKnownIds, customWords: customWords)
    }

    public var currentStudyWord: VocabWord {
        if let focusedWordId,
           let match = customWords.first(where: { $0.id == focusedWordId }) ?? catalog.word(withId: focusedWordId) {
            return match
        }
        let now = Date.now
        let pool = activePoolWords
        let due = pool.filter { word in
            guard let rec = srsRecords[word.id] else { return true }
            return rec.nextReviewDate <= now
        }
        if let firstDue = due.first {
            return firstDue
        }
        return pool.min { lhs, rhs in
            let lDate = srsRecords[lhs.id]?.nextReviewDate ?? .distantPast
            let rDate = srsRecords[rhs.id]?.nextReviewDate ?? .distantPast
            return lDate < rDate
        } ?? catalog.allWords[0]
    }

    public var currentLockWord: VocabWord {
        let pool = activePoolWords
        guard !pool.isEmpty else { return catalog.allWords[0] }
        let idx = defaults.integer(forKey: UserDefaultsKeys.lockCursorIndex) % pool.count
        return pool[max(0, idx)]
    }

    public func advanceLockWord() -> VocabWord {
        let pool = activePoolWords
        guard !pool.isEmpty else { return catalog.allWords[0] }
        let nextIdx = (defaults.integer(forKey: UserDefaultsKeys.lockCursorIndex) + 1) % pool.count
        defaults.set(nextIdx, forKey: UserDefaultsKeys.lockCursorIndex)
        let nextWord = pool[nextIdx]
        Task {
            await LiveActivityManager.shared.updateIfActive(
                word: nextWord,
                mode: definitionMode,
                deckTitle: catalog.deckTitle(for: nextWord),
                isMeaningRevealed: !lockSpoilerEnabled
            )
        }
        return nextWord
    }

    public func pinWordToLockScreen(_ word: VocabWord) {
        if word.isCustomWord {
            activeDeckIds.insert(UserDefaultsKeys.customDeckId)
        }
        let pool = activePoolWords
        if let idx = pool.firstIndex(where: { $0.id == word.id }) {
            defaults.set(idx, forKey: UserDefaultsKeys.lockCursorIndex)
        }
        focusedWordId = word.id
        Task {
            await LiveActivityManager.shared.startOrUpdate(
                word: word,
                mode: definitionMode,
                deckTitle: catalog.deckTitle(for: word),
                isMeaningRevealed: !lockSpoilerEnabled
            )
        }
    }

    /// Marks word as "Ôn lại" (+10 min) or "Đã thuộc" (+4 days scaled by SM-2 ease).
    public func reviewWord(_ word: VocabWord, remembered: Bool) {
        var rec = srsRecords[word.id] ?? SRSRecord()
        rec.lastReviewedAt = .now

        if remembered {
            rec.repetitions += 1
            if rec.repetitions == 1 {
                rec.intervalDays = 4
            } else if rec.repetitions == 2 {
                rec.intervalDays = 8
            } else {
                rec.intervalDays = min(60, rec.intervalDays * rec.easeFactor)
            }
            rec.easeFactor = min(2.8, rec.easeFactor + 0.1)
            rec.nextReviewDate = Calendar.current.date(byAdding: .day, value: Int(rec.intervalDays.rounded()), to: .now) ?? .now
        } else {
            rec.repetitions = 0
            rec.intervalDays = 0
            rec.easeFactor = max(1.3, rec.easeFactor - 0.2)
            rec.nextReviewDate = Calendar.current.date(byAdding: .minute, value: 10, to: .now) ?? .now
        }

        srsRecords[word.id] = rec
        incrementDailyProgress()
        focusedWordId = nil
    }

    /// 1-tap dismiss for A1/A2 words the learner already knows solidly ("Đã biết rồi · Ẩn").
    public func markAlreadyKnown(_ word: VocabWord) {
        alreadyKnownIds.insert(word.id)
        incrementDailyProgress()
        focusedWordId = nil
    }

    public func toggleKnownStatus(for word: VocabWord) {
        if alreadyKnownIds.contains(word.id) {
            alreadyKnownIds.remove(word.id)
        } else {
            alreadyKnownIds.insert(word.id)
        }
    }

    public func resetHiddenA1Words() {
        let a1Ids = Set(catalog.allWords.filter { $0.cefr == "A1" }.map(\.id))
        alreadyKnownIds.subtract(a1Ids)
    }

    public func toggleStar(_ word: VocabWord) {
        if starredIds.contains(word.id) {
            starredIds.remove(word.id)
        } else {
            starredIds.insert(word.id)
        }
    }

    public func toggleDeck(_ deckId: String) {
        if activeDeckIds.contains(deckId) {
            if activeDeckIds.count > 1 {
                activeDeckIds.remove(deckId)
            }
        } else {
            activeDeckIds.insert(deckId)
        }
    }

    public func activateDeckForWidgets(_ deckId: String) {
        activeDeckIds.insert(deckId)
        let deckWords = catalog.words(forDeckIds: [deckId], excludingKnown: alreadyKnownIds, customWords: customWords)
        if let first = deckWords.first {
            pinWordToLockScreen(first)
        }
    }

    // MARK: - Mastery Metrics

    public func words(inDeck deckId: String) -> [VocabWord] {
        if deckId == UserDefaultsKeys.customDeckId {
            return customWords
        }
        return catalog.allWords.filter { $0.deckId == deckId }
    }

    public func masteredCount(in deckId: String) -> Int {
        let deckWords = words(inDeck: deckId)
        return deckWords.filter { word in
            alreadyKnownIds.contains(word.id) || (srsRecords[word.id]?.repetitions ?? 0) > 0
        }.count
    }

    public func totalCount(in deckId: String) -> Int {
        words(inDeck: deckId).count
    }

    public func combinedGoetheMastery() -> (mastered: Int, total: Int) {
        let words = catalog.allWords.filter { $0.cefr == "A1" || $0.cefr == "A2" }
        let mastered = words.filter { word in
            alreadyKnownIds.contains(word.id) || (srsRecords[word.id]?.repetitions ?? 0) > 0
        }.count
        return (mastered, words.count)
    }

    public var srsCardCountLabel: String {
        let pool = allAvailableWords
        let idx = (pool.firstIndex(where: { $0.id == currentStudyWord.id }) ?? 0) + 1
        return "SRS #\(idx)/\(pool.count)"
    }

    // MARK: - German Audio Pronunciation

    public func speakGerman(_ text: String) {
        let cleaned = text.replacingOccurrences(of: "·", with: "")
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        let utterance = AVSpeechUtterance(string: cleaned)
        utterance.voice = AVSpeechSynthesisVoice(language: "de-DE")
        utterance.rate = 0.45
        synthesizer.speak(utterance)
    }

    // MARK: - Helpers

    private func incrementDailyProgress() {
        let todayKey = Self.dayKey(for: .now)
        let previousDay = defaults.string(forKey: UserDefaultsKeys.lastStudyDate)
        if previousDay != todayKey {
            if let previousDay,
               let prevDate = Self.parseDayKey(previousDay),
               let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: .now),
               Self.dayKey(for: yesterday) == Self.dayKey(for: prevDate) {
                streakDays += 1
            } else if previousDay != nil {
                streakDays = 1
            }
            defaults.set(todayKey, forKey: UserDefaultsKeys.lastStudyDate)
        }
        todayReviewedCount += 1
    }

    private func persistRecords() {
        if let encoded = try? JSONEncoder().encode(srsRecords) {
            defaults.set(encoded, forKey: UserDefaultsKeys.srsRecords)
        }
    }

    private func persistCustomWords() {
        if let encoded = try? JSONEncoder().encode(customWords) {
            defaults.set(encoded, forKey: UserDefaultsKeys.customWords)
        }
    }

    private func syncCurrentLockWordIfNeeded() {
        let word = currentLockWord
        Task {
            await LiveActivityManager.shared.updateIfActive(
                word: word,
                mode: definitionMode,
                deckTitle: catalog.deckTitle(for: word),
                isMeaningRevealed: !lockSpoilerEnabled
            )
        }
    }

    private static func dayKey(for date: Date) -> String {
        let comps = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return "\(comps.year ?? 0)-\(comps.month ?? 0)-\(comps.day ?? 0)"
    }

    private static func parseDayKey(_ key: String) -> Date? {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return Calendar.current.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    }
}
