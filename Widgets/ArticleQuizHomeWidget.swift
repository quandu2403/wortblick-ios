import AppIntents
import SwiftUI
import WidgetKit

public struct QuizWidgetEntry: TimelineEntry {
    public let date: Date
    public let word: VocabWord
    public let selectedArticle: String?
    public let theme: WidgetTheme
}

public struct QuizTimelineProvider: AppIntentTimelineProvider {
    public typealias Entry = QuizWidgetEntry
    public typealias Intent = WortBlickWidgetConfigIntent

    public init() {}

    public func placeholder(in context: Context) -> QuizWidgetEntry {
        let noun = VocabCatalog.shared.nounWords(forDeckIds: []).first ?? VocabCatalog.shared.allWords[0]
        return QuizWidgetEntry(date: .now, word: noun, selectedArticle: nil, theme: .warmKartei)
    }

    public func snapshot(for configuration: WortBlickWidgetConfigIntent, in context: Context) async -> QuizWidgetEntry {
        let entry = makeEntry(at: .now, configuration: configuration)
        return entry
    }

    public func timeline(for configuration: WortBlickWidgetConfigIntent, in context: Context) async -> Timeline<QuizWidgetEntry> {
        let now = Date.now
        let current = makeEntry(at: now, configuration: configuration)
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 30, to: now) ?? now
        return Timeline(entries: [current], policy: .after(nextRefresh))
    }

    private func makeEntry(at date: Date, configuration: WortBlickWidgetConfigIntent) -> QuizWidgetEntry {
        let defaults = UserDefaults.standard
        let nouns = VocabCatalog.shared.nounWords(forDeckIds: configuration.deck.deckIds)
        let seed = defaults.integer(forKey: UserDefaultsKeys.widgetQuizSeed)
        let slot = Int(date.timeIntervalSince1970) / 1800
        let noun = nouns[abs(slot + seed) % max(1, nouns.count)]

        let answeredId = defaults.string(forKey: UserDefaultsKeys.widgetQuizWordId)
        let selectedArticle = (answeredId == noun.id) ? defaults.string(forKey: UserDefaultsKeys.widgetQuizSelectedArticle) : nil

        return QuizWidgetEntry(
            date: date,
            word: noun,
            selectedArticle: selectedArticle,
            theme: configuration.theme.modelValue
        )
    }
}

public struct ArticleQuizHomeWidget: Widget {
    public let kind = "WortBlickQuizWidget"

    public init() {}

    public var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: WortBlickWidgetConfigIntent.self, provider: QuizTimelineProvider()) { entry in
            QuizWidgetEntryView(entry: entry)
                .containerBackground(for: .widget) {
                    KarteiTheme.widgetSurfaceColors(for: entry.theme).bg
                }
        }
        .configurationDisplayName("WortBlick · Đố nhanh der/die/das")
        .description("Chạm chọn trực tiếp der, die hoặc das ngay trên Màn hình chính.")
        .supportedFamilies([.systemMedium])
    }
}

private struct QuizWidgetEntryView: View {
    let entry: QuizWidgetEntry

    var body: some View {
        let surface = KarteiTheme.widgetSurfaceColors(for: entry.theme)
        let hasAnswered = entry.selectedArticle != nil

        VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 5) {
                    Circle()
                        .fill(KarteiTheme.adjInk)
                        .frame(width: 6, height: 6)
                    Text("ĐỐ NHANH TRÊN WIDGET · \(entry.word.cefr)")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(surface.subtext)
                }
                Spacer()
                Button(intent: NextQuizWidgetIntent()) {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(surface.subtext)
                        .padding(5)
                        .background(surface.pillBg, in: Circle())
                }
                .buttonStyle(.plain)
            }

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                if hasAnswered, let correct = entry.word.article {
                    Text(correct.rawValue)
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundStyle(KarteiTheme.inAppColor(for: entry.word.accentKind))
                } else {
                    Text("___")
                        .font(.system(size: 22, weight: .bold, design: .monospaced))
                        .foregroundStyle(surface.subtext)
                }

                Text(entry.word.headword)
                    .font(.system(size: 23, weight: .heavy, design: .rounded))
                    .foregroundStyle(surface.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                Text(entry.word.pos.symbol)
                    .font(.system(size: 12, design: .serif))
                    .italic()
                    .foregroundStyle(surface.subtext)
            }

            Text("\(entry.word.ipa)  ·  \(entry.word.meaningVi)")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(surface.subtext)
                .lineLimit(1)

            HStack(spacing: 8) {
                quizButton(article: .der, sub: entry.word.pluralDisplay ?? "đực (m)", surface: surface)
                quizButton(article: .die, sub: "nữ tính (f)", surface: surface)
                quizButton(article: .das, sub: "trung tính (n)", surface: surface)
            }
        }
    }

    private func quizButton(
        article: GrammaticalGender,
        sub: String,
        surface: (bg: Color, text: Color, subtext: Color, pillBg: Color)
    ) -> some View {
        let isSelected = entry.selectedArticle == article.rawValue
        let isCorrect = entry.word.article == article
        let hasAnswered = entry.selectedArticle != nil

        let bg: Color = {
            guard hasAnswered else { return surface.pillBg }
            if isCorrect { return KarteiTheme.dasTint }
            if isSelected { return KarteiTheme.dieTint }
            return surface.pillBg
        }()

        let ink: Color = {
            guard hasAnswered else { return surface.text }
            if isCorrect { return KarteiTheme.dasInk }
            if isSelected { return KarteiTheme.dieInk }
            return surface.subtext
        }()

        return Button(intent: AnswerQuizWidgetIntent(wordId: entry.word.id, guessedArticle: article.rawValue)) {
            VStack(spacing: 1) {
                HStack(spacing: 3) {
                    Text(article.rawValue)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                    if hasAnswered && isCorrect {
                        Image(systemName: "checkmark")
                            .font(.system(size: 10, weight: .bold))
                    } else if hasAnswered && isSelected && !isCorrect {
                        Image(systemName: "xmark")
                            .font(.system(size: 10, weight: .bold))
                    }
                }
                .foregroundStyle(ink)

                Text(hasAnswered && isCorrect ? (entry.word.plural ?? sub) : sub)
                    .font(.system(size: 10))
                    .foregroundStyle(hasAnswered && isCorrect ? KarteiTheme.dasInk : surface.subtext)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7)
            .background(bg, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
