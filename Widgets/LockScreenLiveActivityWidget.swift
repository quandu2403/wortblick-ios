import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

/// Left-Aligned Transparent Floating Lock Screen Live Activity (`pushType: nil` for Sideloadly $0).
public struct LockScreenLiveActivityWidget: Widget {
    public init() {}

    public var body: some WidgetConfiguration {
        ActivityConfiguration(for: WortBlickActivityAttributes.self) { context in
            LockScreenBannerView(state: context.state)
                .widgetURL(URL(string: "wortblick://word/\(context.state.wordId)"))
                .activityBackgroundTint(.clear)
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(KarteiTheme.lockColor(for: context.state.accentKind))
                            .frame(width: 3, height: 26)
                        VStack(alignment: .leading, spacing: 1) {
                            HStack(spacing: 4) {
                                if let article = context.state.article {
                                    Text(article)
                                        .font(.system(size: 14, weight: .bold, design: .rounded))
                                        .foregroundStyle(KarteiTheme.lockColor(for: context.state.accentKind))
                                }
                                Text(context.state.headword)
                                    .font(.system(size: 14, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                                Text(context.state.posSymbol)
                                    .font(.system(size: 11, design: .serif))
                                    .italic()
                                    .foregroundStyle(.white.opacity(0.6))
                            }
                            Text(context.state.cefr)
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.55))
                        }
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Button(intent: NextLockWordIntent()) {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.85))
                            .padding(6)
                            .background(Color.white.opacity(0.14), in: Circle())
                    }
                    .buttonStyle(.plain)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(context.state.meaningVi)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.white.opacity(0.95))
                        Text(context.state.definitionDe)
                            .font(.system(size: 11))
                            .italic()
                            .foregroundStyle(.white.opacity(0.7))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            } compactLeading: {
                HStack(spacing: 4) {
                    Circle()
                        .fill(KarteiTheme.lockColor(for: context.state.accentKind))
                        .frame(width: 6, height: 6)
                    Text(context.state.article ?? context.state.posSymbol)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(KarteiTheme.lockColor(for: context.state.accentKind))
                }
            } compactTrailing: {
                Text(context.state.headword)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
            } minimal: {
                Circle()
                    .fill(KarteiTheme.lockColor(for: context.state.accentKind))
                    .frame(width: 8, height: 8)
            }
            .widgetURL(URL(string: "wortblick://word/\(context.state.wordId)"))
        }
    }
}

/// Strictly left-aligned floating typography block anchored by a glowing 3.5pt rail.
private struct LockScreenBannerView: View {
    let state: WortBlickActivityAttributes.ContentState

    private var railColor: Color {
        KarteiTheme.lockColor(for: state.accentKind)
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(railColor)
                .frame(width: 3.5)
                .shadow(color: railColor.opacity(0.85), radius: 6, x: 0, y: 0)

            VStack(alignment: .leading, spacing: 4) {
                // Line 1: Article + Headword + Italic Dictionary Symbol + Next Trigger
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    if let article = state.article {
                        Text(article)
                            .font(.system(size: 21, weight: .bold, design: .rounded))
                            .foregroundStyle(railColor)
                    }
                    Text(state.headword)
                        .font(.system(size: 21, weight: .bold, design: .rounded))
                        .foregroundStyle(state.accentKind == .adjective ? KarteiTheme.lockAdjWord : .white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    Text(state.posSymbol)
                        .font(.system(size: 12.5, design: .serif))
                        .italic()
                        .foregroundStyle(.white.opacity(0.62))

                    Spacer(minLength: 4)

                    Button(intent: NextLockWordIntent()) {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.55))
                    }
                    .buttonStyle(.plain)
                }

                // Line 2: Switchable Definition Style
                switch state.definitionMode {
                case .bilingual:
                    Text(state.meaningVi)
                        .font(.system(size: 14.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.95))
                        .lineLimit(2)
                    Text(state.definitionDe)
                        .font(.system(size: 12))
                        .italic()
                        .foregroundStyle(.white.opacity(0.72))
                        .lineLimit(2)
                case .vietnamese:
                    Text(state.meaningVi)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(.white.opacity(0.95))
                        .lineLimit(2)
                case .germanDaF:
                    Text(state.definitionDe)
                        .font(.system(size: 14.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.95))
                        .lineLimit(2)
                }

                // Line 3: Translucent Grammar & Semantic Relations
                HStack(spacing: 5) {
                    if let pluralPart = state.pluralPart {
                        Text(pluralPart)
                            .foregroundStyle(KarteiTheme.lockPlural)
                    } else if let extraMorph = state.extraMorphPart {
                        Text(extraMorph)
                            .foregroundStyle(KarteiTheme.lockPlural)
                    } else if let synonymPart = state.synonymPart {
                        Text(synonymPart)
                            .foregroundStyle(KarteiTheme.lockSynonym)
                    }

                    if let antonymPart = state.antonymPart {
                        Text("·")
                            .foregroundStyle(.white.opacity(0.4))
                        Text(antonymPart)
                            .foregroundStyle(KarteiTheme.lockAntonym)
                    }
                }
                .font(.system(size: 12, weight: .medium))
                .lineLimit(1)
                .padding(.top, 1)
            }
            .shadow(color: .black.opacity(0.55), radius: 2, x: 0, y: 1)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }
}
