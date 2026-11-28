import SwiftUI

/// Live Lock Screen & Home Screen Widget Studio matching the Left-Aligned Transparent Lock Screen design.
public struct WidgetStudioView: View {
    @EnvironmentObject private var store: StudyStore
    @EnvironmentObject private var liveActivityManager: LiveActivityManager
    @State private var studioTab = CommandLine.arguments.contains("-qaStudioTab1") ? 1 : 0

    public init() {}

    private var previewWord: VocabWord {
        store.currentLockWord
    }

    public var body: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    titleHeader
                    segmentedControl

                    if studioTab == 0 {
                        lockScreenSection
                        liveActivityControlsCard
                        homeWidgetsPreviewSection
                        sideloadGuideCard
                            .id("widgets_bottom")
                    } else {
                        frequencyAndDecksSection
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 4)
                .padding(.bottom, 20)
            }
            .onAppear {
                liveActivityManager.refreshStatus()
                if CommandLine.arguments.contains("-qaScrollBottom") {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        proxy.scrollTo("widgets_bottom", anchor: .bottom)
                    }
                }
            }
        }
    }

    private var titleHeader: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Widget Studio")
                    .font(.system(size: 27, weight: .heavy, design: .rounded))
                    .foregroundStyle(KarteiTheme.obsidian)
                Spacer()
                Text("IOS LIVE PREVIEW")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(KarteiTheme.derInk)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(KarteiTheme.derTint, in: Capsule())
            }
            Text("Chữ nổi căn trái trong suốt full màu trên màn hình khóa & tiện ích màn hình chính.")
                .font(.system(size: 13))
                .foregroundStyle(KarteiTheme.mutedInk)
        }
    }

    private var segmentedControl: some View {
        HStack(spacing: 4) {
            studioTabButton(title: "Xem trước trực tiếp", tag: 0)
            studioTabButton(title: "Kiểu nghĩa & Bộ từ", tag: 1)
        }
        .padding(4)
        .background(KarteiTheme.softStone, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func studioTabButton(title: String, tag: Int) -> some View {
        let active = studioTab == tag
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                studioTab = tag
            }
        } label: {
            Text(title)
                .font(.system(size: 13, weight: active ? .bold : .medium, design: .rounded))
                .foregroundStyle(active ? KarteiTheme.obsidian : KarteiTheme.mutedInk)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .background(active ? KarteiTheme.porcelain : Color.clear, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Left-Aligned Transparent Lock Screen Preview

    private var lockScreenSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("MÀN HÌNH KHÓA (TRONG SUỐT FULL MÀU)", systemImage: "lock")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(KarteiTheme.mutedInk)
                Spacer()
                Menu {
                    ForEach(LockWallpaperPreset.allCases) { preset in
                        Button(preset.title) {
                            store.wallpaperPreset = preset
                        }
                    }
                } label: {
                    Text(store.wallpaperPreset.title)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(KarteiTheme.derInk)
                }
            }

            // Realistic iPhone Lock Screen Mockup matching Stitch v2 Left-Aligned Screens
            ZStack(alignment: .top) {
                wallpaperGradient(for: store.wallpaperPreset)

                VStack(spacing: 0) {
                    Text("Thứ Sáu, 27 Tháng 11")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white.opacity(0.85))
                        .padding(.top, 20)

                    Text("09:41")
                        .font(.system(size: 62, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.95))
                        .shadow(color: .black.opacity(0.35), radius: 10, x: 0, y: 4)

                    // Left-Aligned Editorial Accent Rail (Zero boxes/pills)
                    HStack(alignment: .top, spacing: 12) {
                        let railColor = KarteiTheme.lockColor(for: previewWord.accentKind)

                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(railColor)
                            .frame(width: 3.5)
                            .shadow(color: railColor.opacity(0.85), radius: 7, x: 0, y: 0)

                        VStack(alignment: .leading, spacing: 4) {
                            HStack(alignment: .firstTextBaseline, spacing: 6) {
                                if let article = previewWord.article {
                                    Text(article.rawValue)
                                        .font(.system(size: 20, weight: .bold, design: .rounded))
                                        .foregroundStyle(railColor)
                                }
                                Text(previewWord.headword)
                                    .font(.system(size: 20, weight: .bold, design: .rounded))
                                    .foregroundStyle(previewWord.pos == .adjective ? KarteiTheme.lockAdjWord : .white)
                                Text(previewWord.pos.symbol)
                                    .font(.system(size: 12, design: .serif))
                                    .italic()
                                    .foregroundStyle(.white.opacity(0.58))
                            }

                            switch store.definitionMode {
                            case .bilingual:
                                Text(previewWord.meaningVi)
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.95))
                                Text(previewWord.definitionDe)
                                    .font(.system(size: 12))
                                    .italic()
                                    .foregroundStyle(.white.opacity(0.70))
                            case .vietnamese:
                                Text(previewWord.meaningVi)
                                    .font(.system(size: 14.5, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.95))
                            case .germanDaF:
                                Text(previewWord.definitionDe)
                                    .font(.system(size: 14.5, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.95))
                            }

                            lockMetadataRow(for: previewWord)
                                .padding(.top, 2)
                        }
                        .shadow(color: .black.opacity(0.5), radius: 3, x: 0, y: 1)

                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 14)
                    .padding(.bottom, 26)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .stroke(Color.black.opacity(0.12), lineWidth: 1)
            )

            // Quick switcher for the 3 definition styles
            HStack(spacing: 6) {
                ForEach(DefinitionMode.allCases) { mode in
                    let active = store.definitionMode == mode
                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            store.definitionMode = mode
                        }
                    } label: {
                        Text(mode.title)
                            .font(.system(size: 12, weight: active ? .bold : .medium, design: .rounded))
                            .foregroundStyle(active ? .white : KarteiTheme.obsidian)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(active ? KarteiTheme.obsidian : KarteiTheme.porcelain, in: Capsule())
                            .overlay(Capsule().stroke(active ? Color.clear : KarteiTheme.subtleBorder, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func lockMetadataRow(for word: VocabWord) -> some View {
        HStack(spacing: 6) {
            if let plural = word.pluralDisplay {
                Text(plural)
                    .foregroundStyle(KarteiTheme.lockPlural)
            } else if let verbShort = word.verbForms?.components(separatedBy: " · ").first {
                Text(verbShort)
                    .foregroundStyle(KarteiTheme.lockPlural)
            } else if let syn = word.synonym {
                Text("≈ \(syn)")
                    .foregroundStyle(KarteiTheme.lockSynonym)
            }

            if let ant = word.antonym {
                Text("·").foregroundStyle(.white.opacity(0.4))
                Text("↔ \(ant)")
                    .foregroundStyle(KarteiTheme.lockAntonym)
            }
        }
        .font(.system(size: 12, weight: .medium))
        .lineLimit(1)
    }

    private func wallpaperGradient(for preset: LockWallpaperPreset) -> LinearGradient {
        switch preset {
        case .cosmosAlpine:
            return LinearGradient(
                colors: [Color(hex: 0x070B19), Color(hex: 0x0F172A), Color(hex: 0x1E293B)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .velvetPlum:
            return LinearGradient(
                colors: [Color(hex: 0x0D0A1A), Color(hex: 0x1E1638), Color(hex: 0x3A2563)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .nordicAurora:
            return LinearGradient(
                colors: [Color(hex: 0x061214), Color(hex: 0x0A2429), Color(hex: 0x134244)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    // MARK: - Live Activity Pin / Cycle Controls

    private var liveActivityControlsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Circle()
                    .fill(liveActivityManager.isLiveActivityActive ? KarteiTheme.dasInk : KarteiTheme.adjInk)
                    .frame(width: 8, height: 8)
                Text(liveActivityManager.statusMessage)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(KarteiTheme.secondaryInk)
            }

            HStack(spacing: 10) {
                Button {
                    Task {
                        await liveActivityManager.startOrUpdate(
                            word: previewWord,
                            mode: store.definitionMode,
                            deckTitle: VocabCatalog.shared.deckTitle(for: previewWord)
                        )
                    }
                } label: {
                    Label(
                        liveActivityManager.isLiveActivityActive ? "Cập nhật Lock Screen" : "Ghim lên Màn hình khóa",
                        systemImage: "pin.fill"
                    )
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(KarteiTheme.obsidian, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                }
                .buttonStyle(.plain)

                Button {
                    _ = store.advanceLockWord()
                } label: {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(KarteiTheme.obsidian)
                        .frame(width: 46, height: 46)
                        .background(KarteiTheme.warmAlabaster, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Đổi từ tiếp theo")

                if liveActivityManager.isLiveActivityActive {
                    Button {
                        Task { await liveActivityManager.endAll() }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(KarteiTheme.dieInk)
                            .frame(width: 46, height: 46)
                            .background(KarteiTheme.dieTint, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Gỡ chữ nổi khỏi màn hình khóa")
                }
            }
        }
        .padding(14)
        .background(KarteiTheme.porcelain, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(KarteiTheme.subtleBorder, lineWidth: 1))
    }

    // MARK: - Home Screen Widget Previews (4x2 + 2x2)

    private var homeWidgetsPreviewSection: some View {
        let surface = KarteiTheme.widgetSurfaceColors(for: store.widgetTheme)
        let quizNoun = VocabCatalog.shared.nounWords(forDeckIds: store.activeDeckIds).first ?? previewWord

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("WIDGET MÀN HÌNH CHÍNH (4×2 & 2×2)", systemImage: "square.grid.2x2")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(KarteiTheme.mutedInk)
                Spacer()
                Text("Tương tác trực tiếp")
                    .font(.system(size: 11))
                    .foregroundStyle(KarteiTheme.mutedInk)
            }

            // 4x2 Quiz Preview
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("● ĐỐ NHANH TRÊN WIDGET · \(quizNoun.cefr)")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(KarteiTheme.adjInk)
                    Spacer()
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 12))
                        .foregroundStyle(surface.subtext)
                }

                Text("___  \(quizNoun.headword)")
                    .font(.system(size: 22, weight: .heavy, design: .rounded))
                    .foregroundStyle(surface.text)

                Text("\(quizNoun.ipa)  ·  \(quizNoun.meaningVi)")
                    .font(.system(size: 12))
                    .foregroundStyle(surface.subtext)
                    .lineLimit(1)

                HStack(spacing: 8) {
                    miniArticleChip("der", sub: "đực", color: KarteiTheme.derInk, tint: KarteiTheme.derTint)
                    miniArticleChip("die", sub: "cái", color: KarteiTheme.dieInk, tint: surface.pillBg)
                    miniArticleChip("das", sub: "trung", color: KarteiTheme.dasInk, tint: surface.pillBg)
                }
            }
            .padding(15)
            .background(surface.bg, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(KarteiTheme.subtleBorder, lineWidth: 1))

            // 2x2 Kartei + Theme Picker Row
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("\(previewWord.article?.rawValue.uppercased() ?? previewWord.pos.vietnameseLabel.uppercased()) · \(previewWord.pos.symbol)")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(KarteiTheme.inAppColor(for: previewWord.accentKind))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(KarteiTheme.inAppTint(for: previewWord.accentKind), in: Capsule())

                    Text(previewWord.displayTitle)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(surface.text)
                        .lineLimit(1)

                    Text(previewWord.pluralDisplay ?? previewWord.definitionDe)
                        .font(.system(size: 11))
                        .foregroundStyle(KarteiTheme.pluralInk)
                        .lineLimit(1)

                    Spacer(minLength: 4)

                    Text(previewWord.meaningVi)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(surface.text)
                        .lineLimit(2)
                        .padding(8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(surface.pillBg, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .padding(14)
                .frame(maxWidth: .infinity, minHeight: 148, alignment: .leading)
                .background(surface.bg, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(KarteiTheme.subtleBorder, lineWidth: 1))

                VStack(alignment: .leading, spacing: 8) {
                    Text("CHỦ ĐỀ WIDGET")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(KarteiTheme.mutedInk)

                    ForEach(WidgetTheme.allCases) { theme in
                        let selected = store.widgetTheme == theme
                        Button {
                            store.widgetTheme = theme
                        } label: {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(theme == .oledDark ? Color.black : (theme == .warmKartei ? KarteiTheme.obsidian : KarteiTheme.derInk))
                                    .frame(width: 8, height: 8)
                                Text(theme.title)
                                    .font(.system(size: 11, weight: selected ? .bold : .medium))
                                    .foregroundStyle(KarteiTheme.obsidian)
                                    .lineLimit(1)
                                Spacer()
                                if selected {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 10, weight: .bold))
                                }
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(selected ? KarteiTheme.warmAlabaster : Color.clear, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, minHeight: 148, alignment: .leading)
                .background(KarteiTheme.porcelain, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(KarteiTheme.subtleBorder, lineWidth: 1))
            }
        }
    }

    private func miniArticleChip(_ art: String, sub: String, color: Color, tint: Color) -> some View {
        VStack(spacing: 1) {
            Text(art)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(color)
            Text(sub)
                .font(.system(size: 10))
                .foregroundStyle(KarteiTheme.mutedInk)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 7)
        .background(tint, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
    }

    private var sideloadGuideCard: some View {
        HStack(spacing: 12) {
            Image(systemName: "hand.tap.fill")
                .font(.system(size: 18))
                .foregroundStyle(KarteiTheme.derInk)
                .frame(width: 40, height: 40)
                .background(KarteiTheme.derTint, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text("Cách thêm Widget ra Màn hình chính")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(KarteiTheme.obsidian)
                Text("Chạm giữ màn hình chính > Dấu (+) góc trên > Chọn WortBlick (2×2 hoặc Đố nhanh 4×2).")
                    .font(.system(size: 12))
                    .foregroundStyle(KarteiTheme.mutedInk)
            }
        }
        .padding(14)
        .background(KarteiTheme.porcelain, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(KarteiTheme.subtleBorder, lineWidth: 1))
    }

    private var frequencyAndDecksSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                Text("KIỂU GIẢI NGHĨA TRÊN LOCK SCREEN")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(KarteiTheme.mutedInk)

                ForEach(DefinitionMode.allCases) { mode in
                    let active = store.definitionMode == mode
                    Button {
                        store.definitionMode = mode
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(mode.title)
                                    .font(.system(size: 15, weight: .bold, design: .rounded))
                                    .foregroundStyle(KarteiTheme.obsidian)
                                Text(mode.subtitle)
                                    .font(.system(size: 12))
                                    .foregroundStyle(KarteiTheme.mutedInk)
                            }
                            Spacer()
                            Image(systemName: active ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 19))
                                .foregroundStyle(active ? KarteiTheme.obsidian : KarteiTheme.mutedInk.opacity(0.4))
                        }
                        .padding(14)
                        .background(KarteiTheme.porcelain, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(active ? KarteiTheme.obsidian : KarteiTheme.subtleBorder, lineWidth: active ? 1.5 : 1))
                    }
                    .buttonStyle(.plain)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("BỘ TỪ ĐANG XOAY VÒNG")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(KarteiTheme.mutedInk)

                ForEach(VocabCatalog.shared.decks) { deck in
                    let active = store.activeDeckIds.contains(deck.id)
                    Button {
                        store.toggleDeck(deck.id)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(deck.title)
                                    .font(.system(size: 14, weight: .bold, design: .rounded))
                                    .foregroundStyle(KarteiTheme.obsidian)
                                Text("\(deck.cefrRange) · \(store.totalCount(in: deck.id)) từ")
                                    .font(.system(size: 12, design: .monospaced))
                                    .foregroundStyle(KarteiTheme.mutedInk)
                            }
                            Spacer()
                            Image(systemName: active ? "checkmark.square.fill" : "square")
                                .font(.system(size: 20))
                                .foregroundStyle(active ? KarteiTheme.dasInk : KarteiTheme.mutedInk.opacity(0.45))
                        }
                        .padding(13)
                        .background(KarteiTheme.porcelain, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(KarteiTheme.subtleBorder, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
