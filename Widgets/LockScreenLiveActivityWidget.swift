import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

/// Left-Aligned Transparent Floating Lock Screen Live Activity with Kiểu A Spoiler Blur (`pushType: nil` for Sideloadly $0).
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
                    VStack(alignment: .leading, spacing: 4) {
                        Text("„\(context.state.definitionDe)“")
                            .font(.system(size: 11))
                            .italic()
                            .foregroundStyle(.white.opacity(0.72))

                        if context.state.isMeaningRevealed {
                            Text(context.state.meaningVi)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(.white.opacity(0.95))
                        } else {
                            Button(intent: RevealLockMeaningIntent()) {
                                HStack(spacing: 6) {
                                    Text(context.state.meaningVi)
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundStyle(.white.opacity(0.5))
                                        .blur(radius: 5)
                                    Label("Chạm mở nghĩa", systemImage: "eye.fill")
                                        .font(.system(size: 10.5, weight: .semibold))
                                        .foregroundStyle(KarteiTheme.lockColor(for: context.state.accentKind))
                                }
                            }
                            .buttonStyle(.plain)
                        }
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

/// Strictly left-aligned Kiểu A Active-Recall Spoiler Blur floating typography block.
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

            VStack(alignment: .leading, spacing: 5) {
                // Line 1: Article + Headword + Italic Symbol + Inline Plural/Morph + Next Trigger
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

                    if let morph = state.pluralPart ?? state.extraMorphPart {
                        Text(morph)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(KarteiTheme.lockPlural)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 4)

                    Button(intent: NextLockWordIntent()) {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.5))
                    }
                    .buttonStyle(.plain)
                }

                // Line 2: German Context Clue (shown in Bilingual & German DaF modes)
                if state.definitionMode != .vietnamese {
                    Text("„\(state.definitionDe)“")
                        .font(.system(size: 12.5))
                        .italic()
                        .foregroundStyle(.white.opacity(0.75))
                        .lineLimit(2)
                }

                // Line 3: Active-Recall Blurred Vietnamese Spoiler OR Unblurred Revealed Meaning
                if state.isMeaningRevealed {
                    Text(state.meaningVi)
                        .font(.system(size: 14.5, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.96))
                        .lineLimit(2)
                        .invalidatableContent()

                    HStack(spacing: 8) {
                        if let synonymPart = state.synonymPart {
                            Text(synonymPart)
                                .foregroundStyle(KarteiTheme.lockSynonym)
                        }
                        if let antonymPart = state.antonymPart {
                            if state.synonymPart != nil {
                                Text("·").foregroundStyle(.white.opacity(0.4))
                            }
                            Text(antonymPart)
                                .foregroundStyle(KarteiTheme.lockAntonym)
                        }

                        Spacer(minLength: 4)

                        Button(intent: NextLockWordIntent()) {
                            HStack(spacing: 4) {
                                Image(systemName: "arrow.triangle.2.circlepath")
                                    .font(.system(size: 10, weight: .bold))
                                Text("Từ tiếp")
                                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                            }
                            .foregroundStyle(railColor)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 3.5)
                            .background(railColor.opacity(0.14), in: Capsule())
                            .overlay(Capsule().stroke(railColor.opacity(0.38), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                    .font(.system(size: 12, weight: .medium))
                    .lineLimit(1)
                } else {
                    Button(intent: RevealLockMeaningIntent()) {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(state.meaningVi)
                                .font(.system(size: 14.5, weight: .medium))
                                .foregroundStyle(.white.opacity(0.55))
                                .blur(radius: 6)
                                .lineLimit(1)

                            HStack(spacing: 5) {
                                Image(systemName: "eye.fill")
                                    .font(.system(size: 10.5, weight: .semibold))
                                Text("Chạm mở nghĩa")
                                    .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                            }
                            .foregroundStyle(railColor)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(railColor.opacity(0.14), in: Capsule())
                            .overlay(Capsule().stroke(railColor.opacity(0.42), lineWidth: 1))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                }
            }
            .shadow(color: .black.opacity(0.55), radius: 2, x: 0, y: 1)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }
}
