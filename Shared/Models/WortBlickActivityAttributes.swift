import ActivityKit
import Foundation

/// Live Activity attributes for the full-RGB transparent Lock Screen vocabulary display.
/// Runs strictly locally (`pushType: nil`) so it works on Sideloadly free Apple IDs.
public struct WortBlickActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable, Sendable {
        public let wordId: String
        public let article: String?
        public let headword: String
        public let posSymbol: String
        public let accentKind: AccentKind
        public let meaningVi: String
        public let definitionDe: String
        public let pluralPart: String?
        public let synonymPart: String?
        public let antonymPart: String?
        public let extraMorphPart: String?
        public let cefr: String
        public let definitionMode: DefinitionMode
        public let isMeaningRevealed: Bool
        public let deckTitle: String
        public let updatedAt: Date

        public init(
            wordId: String,
            article: String?,
            headword: String,
            posSymbol: String,
            accentKind: AccentKind,
            meaningVi: String,
            definitionDe: String,
            pluralPart: String?,
            synonymPart: String?,
            antonymPart: String?,
            extraMorphPart: String?,
            cefr: String,
            definitionMode: DefinitionMode,
            isMeaningRevealed: Bool = false,
            deckTitle: String,
            updatedAt: Date = .now
        ) {
            self.wordId = wordId
            self.article = article
            self.headword = headword
            self.posSymbol = posSymbol
            self.accentKind = accentKind
            self.meaningVi = meaningVi
            self.definitionDe = definitionDe
            self.pluralPart = pluralPart
            self.synonymPart = synonymPart
            self.antonymPart = antonymPart
            self.extraMorphPart = extraMorphPart
            self.cefr = cefr
            self.definitionMode = definitionMode
            self.isMeaningRevealed = isMeaningRevealed
            self.deckTitle = deckTitle
            self.updatedAt = updatedAt
        }

        public static func from(
            word: VocabWord,
            mode: DefinitionMode,
            deckTitle: String,
            isMeaningRevealed: Bool = false
        ) -> ContentState {
            let extraMorph: String?
            if word.pos == .verb {
                extraMorph = word.verbForms?.components(separatedBy: " · ").first
            } else if word.pos == .adjective {
                extraMorph = word.comparative?.components(separatedBy: " · ").first
            } else {
                extraMorph = nil
            }

            return ContentState(
                wordId: word.id,
                article: word.article?.rawValue,
                headword: word.headword,
                posSymbol: word.pos.symbol,
                accentKind: word.accentKind,
                meaningVi: word.meaningVi,
                definitionDe: word.definitionDe,
                pluralPart: word.pluralDisplay,
                synonymPart: word.synonym.map { "≈ \($0)" },
                antonymPart: word.antonym.map { "↔ \($0)" },
                extraMorphPart: extraMorph,
                cefr: word.cefr,
                definitionMode: mode,
                isMeaningRevealed: isMeaningRevealed,
                deckTitle: deckTitle,
                updatedAt: .now
            )
        }
    }

    public let createdAt: Date

    public init(createdAt: Date = .now) {
        self.createdAt = createdAt
    }
}
