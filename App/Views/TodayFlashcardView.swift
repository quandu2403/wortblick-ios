import SwiftUI

/// Daily Karteikarte flashcard + spaced repetition review screen matching Stitch Screen 02.
public struct TodayFlashcardView: View {
    public let onOpenWidgets: () -> Void

    @EnvironmentObject private var store: StudyStore
    @State private var showMeaning = true
    @State private var cardNonce = UUID()

    public init(onOpenWidgets: @escaping () -> Void) {
        self.onOpenWidgets = onOpenWidgets
    }

    private var word: VocabWord {
        store.currentStudyWord
    }

    public var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                headerSection
                progressCard
                karteikarteCard
                actionButtons
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            .padding(.bottom, 96)
        }
    }

    private var headerSection: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Hôm nay")
                    .font(.system(size: 28, weight: .heavy, design: .rounded))
                    .foregroundStyle(KarteiTheme.obsidian)
                Text("Goethe A2 & Ôn nền A1 · Thẻ Karteikarte")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(KarteiTheme.mutedInk)
            }
            Spacer()
            HStack(spacing: 5) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.orange)
                Text("\(store.streakDays) ngày")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(hex: 0x9A3412))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color(hex: 0xFEF3C7), in: Capsule())
        }
    }

    private var progressCard: some View {
        let count = store.todayReviewedCount
        let goal = max(1, store.dailyGoal)
        let pct = min(1.0, Double(count) / Double(goal))
        let pctInt = Int((pct * 100).rounded())

        return VStack(spacing: 8) {
            HStack {
                HStack(spacing: 6) {
                    Circle()
                        .fill(KarteiTheme.obsidian)
                        .frame(width: 6, height: 6)
                    Text("\(count) / \(goal) từ hôm nay")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(KarteiTheme.obsidian)
                }
                Spacer()
                Text("\(pctInt)%")
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundStyle(KarteiTheme.obsidian)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(KarteiTheme.softStone)
                    Capsule()
                        .fill(KarteiTheme.obsidian)
                        .frame(width: max(8, geo.size.width * pct))
                }
            }
            .frame(height: 7)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(KarteiTheme.porcelain, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(KarteiTheme.subtleBorder, lineWidth: 1))
    }

    private var karteikarteCard: some View {
        let accentColor = KarteiTheme.inAppColor(for: word.accentKind)
        let accentTint = KarteiTheme.inAppTint(for: word.accentKind)
        let isStarred = store.starredIds.contains(word.id)

        return VStack(alignment: .leading, spacing: 14) {
            // Card Header Badges + Audio/Star/Pin
            HStack(spacing: 8) {
                Text(badgeLabel(for: word))
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(accentColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(accentTint, in: Capsule())

                Text(word.cefr)
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(KarteiTheme.secondaryInk)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(KarteiTheme.warmAlabaster, in: Capsule())

                Spacer()

                Button {
                    store.pinWordToLockScreen(word)
                    onOpenWidgets()
                } label: {
                    Image(systemName: "lock.rectangle.on.rectangle")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(KarteiTheme.secondaryInk)
                        .frame(width: 34, height: 34)
                        .background(KarteiTheme.warmAlabaster, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Ghim từ này lên Màn hình khóa")

                Button {
                    store.speakGerman(word.spokenDisplayTitle)
                } label: {
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(KarteiTheme.obsidian)
                        .frame(width: 34, height: 34)
                        .background(KarteiTheme.warmAlabaster, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Phát âm tiếng Đức")

                Button {
                    store.toggleStar(word)
                } label: {
                    Image(systemName: isStarred ? "star.fill" : "star")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(isStarred ? Color.orange : KarteiTheme.secondaryInk)
                        .frame(width: 34, height: 34)
                        .background(KarteiTheme.warmAlabaster, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Gắn sao")
            }

            // Headword Block
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline, spacing: 7) {
                    if let article = word.article {
                        Text(article.rawValue)
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundStyle(accentColor)
                    }
                    Text(word.headword)
                        .font(.system(size: 30, weight: .heavy, design: .rounded))
                        .foregroundStyle(KarteiTheme.obsidian)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                    Text(word.pos.symbol)
                        .font(.system(size: 16, weight: .regular, design: .serif))
                        .italic()
                        .foregroundStyle(KarteiTheme.mutedInk)
                }

                HStack(spacing: 8) {
                    Text(word.ipa)
                        .font(.system(size: 13, design: .monospaced))
                        .foregroundStyle(KarteiTheme.mutedInk)

                    if let pluralDisplay = word.pluralDisplay {
                        Text(pluralDisplay)
                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                            .foregroundStyle(KarteiTheme.pluralInk)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 3)
                            .background(KarteiTheme.pluralTint, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                    } else if let verbForms = word.verbForms {
                        Text(verbForms)
                            .font(.system(size: 12, weight: .medium, design: .monospaced))
                            .foregroundStyle(KarteiTheme.verbInk)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 3)
                            .background(KarteiTheme.verbTint, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                    } else if let comp = word.comparative {
                        Text(comp)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(KarteiTheme.adjInk)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 3)
                            .background(KarteiTheme.adjTint, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                }
            }

            Divider()
                .overlay(KarteiTheme.subtleBorder)

            if showMeaning {
                // Meaning Block
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(word.meaningVi)
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .foregroundStyle(KarteiTheme.obsidian)
                        Spacer()
                        Text(word.pos.symbol)
                            .font(.system(size: 13, design: .serif))
                            .italic()
                            .foregroundStyle(KarteiTheme.mutedInk)
                    }

                    Text(word.definitionDe)
                        .font(.system(size: 14, weight: .medium))
                        .italic()
                        .foregroundStyle(KarteiTheme.secondaryInk)
                }

                // Synonyms & Antonyms Chips
                if word.synonym != nil || word.antonym != nil {
                    HStack(spacing: 8) {
                        if let syn = word.synonym {
                            Label("≈ \(syn)", systemImage: "equal.circle")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(KarteiTheme.dasInk)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(KarteiTheme.dasTint, in: Capsule())
                        }
                        if let ant = word.antonym {
                            Label("↔ \(ant)", systemImage: "arrow.left.arrow.right")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(KarteiTheme.dieInk)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(KarteiTheme.dieTint, in: Capsule())
                        }
                    }
                }

                // Structure or Gender Rule Pill
                if let note = word.structureNote ?? word.genderRuleTip {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: word.structureNote != nil ? "puzzlepiece.extension.fill" : "lightbulb.fill")
                            .font(.system(size: 13))
                            .foregroundStyle(accentColor)
                            .padding(.top, 2)
                        Text(note)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(KarteiTheme.secondaryInk)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(KarteiTheme.warmAlabaster, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }

                // Contextual Example Card
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("VÍ DỤ NGỮ CẢNH")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .tracking(0.8)
                            .foregroundStyle(KarteiTheme.mutedInk)
                        Spacer()
                        Button {
                            store.speakGerman(word.exampleDe)
                        } label: {
                            Image(systemName: "play.circle.fill")
                                .font(.system(size: 16))
                                .foregroundStyle(KarteiTheme.secondaryInk)
                        }
                        .buttonStyle(.plain)
                    }
                    Text("„\(word.exampleDe)“")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(KarteiTheme.obsidian)
                    Text("„\(word.exampleVi)“")
                        .font(.system(size: 13))
                        .italic()
                        .foregroundStyle(KarteiTheme.mutedInk)
                }
                .padding(13)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(KarteiTheme.warmAlabaster, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            } else {
                Button {
                    withAnimation(.easeOut(duration: 0.2)) {
                        showMeaning = true
                    }
                } label: {
                    HStack {
                        Spacer()
                        Label("Chạm để xem nghĩa & ví dụ", systemImage: "eye.fill")
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(KarteiTheme.obsidian)
                        Spacer()
                    }
                    .padding(.vertical, 26)
                    .background(KarteiTheme.warmAlabaster, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
            }

            // Card Footer
            HStack {
                HStack(spacing: 5) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(KarteiTheme.derInk)
                    Text(VocabCatalog.shared.deckTitle(for: word))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(KarteiTheme.mutedInk)
                }
                Spacer()
                Text(store.srsCardCountLabel)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(KarteiTheme.mutedInk)
            }
            .padding(.top, 2)
        }
        .padding(18)
        .background(
            KarteiTheme.porcelain,
            in: RoundedRectangle(cornerRadius: 24, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(KarteiTheme.subtleBorder, lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.05), radius: 14, x: 0, y: 6)
        .id(cardNonce)
    }

    private var actionButtons: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                Button {
                    withAnimation(.spring(response: 0.25)) {
                        store.reviewWord(word, remembered: false)
                        cardNonce = UUID()
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 15, weight: .semibold))
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Ôn lại")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                            Text("sau 10 phút")
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundStyle(KarteiTheme.mutedInk)
                        }
                    }
                    .foregroundStyle(KarteiTheme.obsidian)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(KarteiTheme.porcelain, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(KarteiTheme.subtleBorder, lineWidth: 1))
                }
                .buttonStyle(.plain)

                Button {
                    withAnimation(.spring(response: 0.25)) {
                        store.reviewWord(word, remembered: true)
                        cardNonce = UUID()
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.circle")
                            .font(.system(size: 15, weight: .semibold))
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Đã thuộc")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                            Text("sau 4 ngày")
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundStyle(Color.white.opacity(0.75))
                        }
                    }
                    .foregroundStyle(Color.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(KarteiTheme.obsidian, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .buttonStyle(.plain)
            }

            HStack {
                Button {
                    withAnimation {
                        showMeaning.toggle()
                    }
                } label: {
                    Label(showMeaning ? "Che nghĩa để tự nhẩm" : "Hiện nghĩa", systemImage: showMeaning ? "eye.slash" : "eye")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(KarteiTheme.secondaryInk)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(KarteiTheme.softStone.opacity(0.7), in: Capsule())
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    withAnimation(.spring(response: 0.25)) {
                        store.markAlreadyKnown(word)
                        cardNonce = UUID()
                    }
                } label: {
                    Label(
                        word.cefr == "A1" ? "Đã biết từ A1 này · Ẩn" : "Đã nhớ kỹ · Ẩn bớt",
                        systemImage: "checkmark.seal"
                    )
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(KarteiTheme.dasInk)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(KarteiTheme.dasTint, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func badgeLabel(for word: VocabWord) -> String {
        if let article = word.article {
            return "\(article.rawValue.uppercased()) · \(word.pos.symbol)"
        }
        return "\(word.pos.vietnameseLabel.uppercased()) · \(word.pos.symbol)"
    }
}
