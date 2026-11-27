import AppIntents
import SwiftUI
import WidgetKit

public struct KarteiTimelineEntry: TimelineEntry {
    public let date: Date
    public let word: VocabWord
    public let mode: DefinitionMode
    public let theme: WidgetTheme
}

public struct KarteiTimelineProvider: AppIntentTimelineProvider {
    public typealias Entry = KarteiTimelineEntry
    public typealias Intent = WortBlickWidgetConfigIntent

    public init() {}

    public func placeholder(in context: Context) -> KarteiTimelineEntry {
        let sample = VocabCatalog.shared.allWords.first ?? VocabCatalog.shared.word(forTimeSlot: .now, deckIds: [])
        return KarteiTimelineEntry(date: .now, word: sample, mode: .bilingual, theme: .warmKartei)
    }

    public func snapshot(for configuration: WortBlickWidgetConfigIntent, in context: Context) async -> KarteiTimelineEntry {
        let word = VocabCatalog.shared.word(forTimeSlot: .now, deckIds: configuration.deck.deckIds)
        return KarteiTimelineEntry(
            date: .now,
            word: word,
            mode: configuration.definitionMode.modelValue,
            theme: configuration.theme.modelValue
        )
    }

    public func timeline(for configuration: WortBlickWidgetConfigIntent, in context: Context) async -> Timeline<KarteiTimelineEntry> {
        let now = Date.now
        let interval = 30
        var entries: [KarteiTimelineEntry] = []

        for step in 0..<24 {
            let entryDate = Calendar.current.date(byAdding: .minute, value: step * interval, to: now) ?? now
            let word = VocabCatalog.shared.word(forTimeSlot: entryDate, deckIds: configuration.deck.deckIds, intervalMinutes: interval)
            entries.append(
                KarteiTimelineEntry(
                    date: entryDate,
                    word: word,
                    mode: configuration.definitionMode.modelValue,
                    theme: configuration.theme.modelValue
                )
            )
        }
        return Timeline(entries: entries, policy: .atEnd)
    }
}

public struct KarteiHomeWidget: Widget {
    public let kind = "WortBlickKarteiWidget"

    public init() {}

    public var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: WortBlickWidgetConfigIntent.self, provider: KarteiTimelineProvider()) { entry in
            KarteiWidgetEntryView(entry: entry)
                .widgetURL(URL(string: "wortblick://word/\(entry.word.id)"))
        }
        .configurationDisplayName("WortBlick · Thẻ từ Goethe")
        .description("Tự động đổi từ vựng A1–A2 theo thời gian với nghĩa song ngữ hoặc thuần Đức.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}

private struct KarteiWidgetEntryView: View {
    let entry: KarteiTimelineEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .systemSmall:
            smallView
                .containerBackground(for: .widget) {
                    KarteiTheme.widgetSurfaceColors(for: entry.theme).bg
                }
        case .systemMedium:
            mediumView
                .containerBackground(for: .widget) {
                    KarteiTheme.widgetSurfaceColors(for: entry.theme).bg
                }
        case .accessoryRectangular:
            accessoryRectView
                .containerBackground(for: .widget) {
                    Color.clear
                }
        case .accessoryInline:
            Text("\(entry.word.displayTitle) (\(entry.word.pos.symbol)) — \(entry.word.meaningVi)")
                .containerBackground(for: .widget) {
                    Color.clear
                }
        default:
            smallView
                .containerBackground(for: .widget) {
                    KarteiTheme.widgetSurfaceColors(for: entry.theme).bg
                }
        }
    }

    private var smallView: some View {
        let surface = KarteiTheme.widgetSurfaceColors(for: entry.theme)
        let accent = KarteiTheme.inAppColor(for: entry.word.accentKind)
        let tint = KarteiTheme.inAppTint(for: entry.word.accentKind)

        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("\(entry.word.article?.rawValue.uppercased() ?? entry.word.pos.vietnameseLabel.uppercased()) · \(entry.word.pos.symbol)")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(accent)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(tint, in: Capsule())
                Spacer()
                Text(entry.word.cefr)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(surface.subtext)
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    if let article = entry.word.article {
                        Text(article.rawValue)
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(accent)
                    }
                    Text(entry.word.headword)
                        .font(.system(size: 17, weight: .heavy, design: .rounded))
                        .foregroundStyle(surface.text)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }

                if let plural = entry.word.pluralDisplay {
                    Text(plural)
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundStyle(KarteiTheme.pluralInk)
                        .lineLimit(1)
                } else if let verbShort = entry.word.verbForms?.components(separatedBy: " · ").first {
                    Text(verbShort)
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundStyle(KarteiTheme.verbInk)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 2)

            Text(primaryDefinitionText)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(surface.text)
                .lineLimit(2)
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(surface.pillBg, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
    }

    private var mediumView: some View {
        let surface = KarteiTheme.widgetSurfaceColors(for: entry.theme)
        let accent = KarteiTheme.inAppColor(for: entry.word.accentKind)

        return HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 3)
                .fill(accent)
                .frame(width: 4)

            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    if let article = entry.word.article {
                        Text(article.rawValue)
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .foregroundStyle(accent)
                    }
                    Text(entry.word.headword)
                        .font(.system(size: 20, weight: .heavy, design: .rounded))
                        .foregroundStyle(surface.text)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Text(entry.word.pos.symbol)
                        .font(.system(size: 12, design: .serif))
                        .italic()
                        .foregroundStyle(surface.subtext)
                    Spacer()
                    Text(entry.word.cefr)
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(surface.subtext)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(surface.pillBg, in: Capsule())
                }

                switch entry.mode {
                case .bilingual:
                    Text(entry.word.meaningVi)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(surface.text)
                        .lineLimit(1)
                    Text(entry.word.definitionDe)
                        .font(.system(size: 12))
                        .italic()
                        .foregroundStyle(surface.subtext)
                        .lineLimit(2)
                case .vietnamese:
                    Text(entry.word.meaningVi)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(surface.text)
                        .lineLimit(2)
                case .germanDaF:
                    Text(entry.word.definitionDe)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(surface.text)
                        .lineLimit(2)
                }

                Spacer(minLength: 2)

                Text(entry.word.relationsLine)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(surface.subtext)
                    .lineLimit(1)
            }
        }
    }

    private var accessoryRectView: some View {
        HStack(alignment: .top, spacing: 8) {
            RoundedRectangle(cornerRadius: 2)
                .frame(width: 2.5)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(entry.word.displayTitle)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                    Text(entry.word.pos.symbol)
                        .font(.system(size: 11, design: .serif))
                        .italic()
                }
                .lineLimit(1)

                Text(primaryDefinitionText)
                    .font(.system(size: 12))
                    .lineLimit(2)

                if !entry.word.relationsLine.isEmpty {
                    Text(entry.word.relationsLine)
                        .font(.system(size: 10))
                        .opacity(0.8)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
        }
    }

    private var primaryDefinitionText: String {
        switch entry.mode {
        case .bilingual, .vietnamese:
            return entry.word.meaningVi
        case .germanDaF:
            return entry.word.definitionDe
        }
    }
}
