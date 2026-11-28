import SwiftUI

private enum DeckFilter: String, CaseIterable, Identifiable {
    case all = "Tất cả"
    case a1 = "A1"
    case a2 = "A2"
    case b1 = "B1"
    case separable = "Tách từ"
    case starred = "Gắn sao"

    var id: String { rawValue }
}

/// Vocabulary deck library & word search screen matching Stitch Screen 03.
public struct DecksLibraryView: View {
    public let onOpenWidgets: () -> Void
    public let onStudyWord: (String) -> Void

    @EnvironmentObject private var store: StudyStore
    @State private var searchText = ""
    @State private var activeFilter: DeckFilter = .all
    @State private var selectedDeck: VocabDeck?
    @State private var showingStarredSheet = false

    private let catalog = VocabCatalog.shared

    public init(onOpenWidgets: @escaping () -> Void, onStudyWord: @escaping (String) -> Void) {
        self.onOpenWidgets = onOpenWidgets
        self.onStudyWord = onStudyWord
    }

    public var body: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Kho từ tiếng Đức")
                            .font(.system(size: 27, weight: .heavy, design: .rounded))
                            .foregroundStyle(KarteiTheme.obsidian)
                        Text("Bộ từ Goethe A1–B1, Động từ tách & Bẫy giống")
                            .font(.system(size: 13))
                            .foregroundStyle(KarteiTheme.mutedInk)
                    }

                    searchBar
                    filterPills

                    if !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        searchResultsSection
                    } else {
                        if activeFilter == .all || activeFilter == .a1 || activeFilter == .a2 {
                            heroGoetheCard
                        }

                        sectionHeader
                        deckCardsSection
                        starredNotebookCard
                            .id("decks_bottom")
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 4)
                .padding(.bottom, 20)
            }
            .onAppear {
                let args = CommandLine.arguments
                if args.contains("-qaScrollBottom") {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        proxy.scrollTo("decks_bottom", anchor: .bottom)
                    }
                }
                if args.contains("-qaOpenDeckA2") {
                    selectedDeck = catalog.deck(withId: "goethe_a2_core")
                }
            }
        }
        .sheet(item: $selectedDeck) { deck in
            DeckDetailSheet(deck: deck, onStudyWord: onStudyWord)
                .environmentObject(store)
        }
        .sheet(isPresented: $showingStarredSheet) {
            StarredWordsSheet(onStudyWord: onStudyWord)
                .environmentObject(store)
        }
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(KarteiTheme.mutedInk)
            TextField("Tìm từ tiếng Đức, der/die/das, nghĩa Việt...", text: $searchText)
                .font(.system(size: 14))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(KarteiTheme.mutedInk)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(KarteiTheme.porcelain, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(KarteiTheme.subtleBorder, lineWidth: 1))
    }

    private var filterPills: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(DeckFilter.allCases) { filter in
                    let isSelected = activeFilter == filter
                    Button {
                        if filter == .starred {
                            showingStarredSheet = true
                        } else {
                            activeFilter = filter
                        }
                    } label: {
                        Text(filter.rawValue)
                            .font(.system(size: 13, weight: isSelected ? .bold : .medium, design: .rounded))
                            .foregroundStyle(isSelected ? Color.white : KarteiTheme.obsidian)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(
                                isSelected ? KarteiTheme.obsidian : KarteiTheme.porcelain,
                                in: Capsule()
                            )
                            .overlay(
                                Capsule()
                                    .stroke(isSelected ? Color.clear : KarteiTheme.subtleBorder, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var heroGoetheCard: some View {
        let stats = store.combinedGoetheMastery()
        let pct = stats.total > 0 ? Double(stats.mastered) / Double(stats.total) : 0
        let pctInt = Int((pct * 100).rounded())

        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "sparkles")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(KarteiTheme.lockAdj)
                Text("BỘ TỪ TRỌNG TÂM")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .tracking(0.8)
                    .foregroundStyle(Color.white.opacity(0.72))
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Goethe-Zertifikat A1 & A2")
                    .font(.system(size: 21, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color.white)
                Text("\(stats.total) từ cốt lõi · Đã thuộc \(pctInt)%")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.75))
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.18))
                    Capsule()
                        .fill(Color.white)
                        .frame(width: max(10, geo.size.width * pct))
                }
            }
            .frame(height: 6)

            HStack {
                HStack(spacing: 5) {
                    Image(systemName: "checkmark.circle")
                        .font(.system(size: 13))
                    Text("\(stats.mastered)/\(stats.total) từ")
                        .font(.system(size: 12, design: .monospaced))
                }
                .foregroundStyle(Color.white.opacity(0.82))

                Spacer()

                Button {
                    store.activeDeckIds.insert("goethe_a1_review")
                    store.activeDeckIds.insert("goethe_a2_core")
                    onOpenWidgets()
                } label: {
                    Label("Đưa lên Widget", systemImage: "square.grid.2x2")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(KarteiTheme.obsidian)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 8)
                        .background(Color.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [Color(hex: 0x18181B), Color(hex: 0x27272A)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
    }

    private var sectionHeader: some View {
        HStack {
            Text("CHỦ ĐỀ CHỌN LỌC & NGỮ PHÁP")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .tracking(0.8)
                .foregroundStyle(KarteiTheme.mutedInk)
            Spacer()
            Text("\(filteredDecks.count) bộ")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(KarteiTheme.mutedInk)
        }
        .padding(.top, 4)
    }

    private var filteredDecks: [VocabDeck] {
        catalog.decks.filter { deck in
            switch activeFilter {
            case .all, .starred: return true
            case .a1: return deck.cefrRange.contains("A1")
            case .a2: return deck.cefrRange.contains("A2")
            case .b1: return deck.cefrRange.contains("B1")
            case .separable: return deck.id == "separable_verbs_a1_a2"
            }
        }
    }

    private var deckCardsSection: some View {
        VStack(spacing: 12) {
            ForEach(filteredDecks) { deck in
                deckCard(for: deck)
            }
        }
    }

    private func deckCard(for deck: VocabDeck) -> some View {
        let total = store.totalCount(in: deck.id)
        let mastered = store.masteredCount(in: deck.id)
        let pct = total > 0 ? Int((Double(mastered) / Double(total) * 100).rounded()) : 0
        let isEnabled = store.activeDeckIds.contains(deck.id)
        let sampleWords = Array(catalog.allWords.filter { $0.deckId == deck.id }.prefix(3))

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(deck.title)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(KarteiTheme.obsidian)
                    Text(deck.subtitle)
                        .font(.system(size: 13))
                        .foregroundStyle(KarteiTheme.mutedInk)
                        .lineLimit(2)
                }
                Spacer()
                Button {
                    store.toggleDeck(deck.id)
                } label: {
                    Text(isEnabled ? "Đang bật" : "Bật học")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(isEnabled ? KarteiTheme.dasInk : KarteiTheme.secondaryInk)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(
                            isEnabled ? KarteiTheme.dasTint : KarteiTheme.softStone,
                            in: Capsule()
                        )
                }
                .buttonStyle(.plain)
            }

            // Sample preview pills
            HStack(spacing: 6) {
                ForEach(sampleWords) { w in
                    Text(w.displayTitle)
                        .font(.system(size: 12, weight: .semibold, design: .monospaced))
                        .foregroundStyle(KarteiTheme.inAppColor(for: w.accentKind))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(KarteiTheme.inAppTint(for: w.accentKind), in: Capsule())
                        .lineLimit(1)
                }
            }

            Button {
                selectedDeck = deck
            } label: {
                HStack {
                    Text("\(total) từ · Hoàn thành \(pct)%")
                        .font(.system(size: 12, weight: .medium, design: .monospaced))
                        .foregroundStyle(KarteiTheme.mutedInk)
                    Spacer()
                    Label("Xem danh sách", systemImage: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(KarteiTheme.obsidian)
                }
                .padding(.top, 2)
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .background(KarteiTheme.porcelain, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(KarteiTheme.subtleBorder, lineWidth: 1))
    }

    private var starredNotebookCard: some View {
        Button {
            showingStarredSheet = true
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: "star.fill")
                            .foregroundStyle(Color.orange)
                        Text("Sổ tay từ đã gắn sao")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(KarteiTheme.obsidian)
                    }
                    Spacer()
                    Text("Ưu tiên Lock Screen")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(KarteiTheme.derInk)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(KarteiTheme.derTint, in: Capsule())
                }

                Text("Lưu riêng các từ A1/A2 bạn hay quên để ôn lại nhanh hoặc ghim lên màn hình khóa.")
                    .font(.system(size: 13))
                    .foregroundStyle(KarteiTheme.mutedInk)
                    .multilineTextAlignment(.leading)

                HStack {
                    Text("\(store.starredIds.count) từ · Xem ngay")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(KarteiTheme.derInk)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(KarteiTheme.derInk)
                }
            }
            .padding(16)
            .background(KarteiTheme.porcelain, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(KarteiTheme.subtleBorder, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private var searchResultsSection: some View {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let matches = catalog.allWords.filter { word in
            word.displayTitle.lowercased().contains(query) ||
            word.spokenWord.lowercased().contains(query) ||
            word.meaningVi.lowercased().contains(query) ||
            word.definitionDe.lowercased().contains(query)
        }

        return VStack(alignment: .leading, spacing: 10) {
            Text("Tìm thấy \(matches.count) kết quả")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(KarteiTheme.mutedInk)

            ForEach(matches) { word in
                WordRowCard(word: word, onSelect: { onStudyWord(word.id) })
                    .environmentObject(store)
            }
        }
    }
}

private struct WordRowCard: View {
    let word: VocabWord
    let onSelect: () -> Void
    @EnvironmentObject private var store: StudyStore

    var body: some View {
        let color = KarteiTheme.inAppColor(for: word.accentKind)
        let isKnown = store.alreadyKnownIds.contains(word.id)

        HStack(spacing: 10) {
            Button(action: onSelect) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 5) {
                        Text(word.displayTitle)
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(color)
                        Text(word.pos.symbol)
                            .font(.system(size: 12, design: .serif))
                            .italic()
                            .foregroundStyle(KarteiTheme.mutedInk)
                        Text(word.cefr)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(KarteiTheme.secondaryInk)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(KarteiTheme.softStone, in: Capsule())
                    }
                    Text(word.meaningVi)
                        .font(.system(size: 13))
                        .foregroundStyle(KarteiTheme.obsidian)
                        .lineLimit(1)
                    Text(word.definitionDe)
                        .font(.system(size: 11))
                        .italic()
                        .foregroundStyle(KarteiTheme.mutedInk)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)

            Button {
                store.speakGerman(word.spokenDisplayTitle)
            } label: {
                Image(systemName: "speaker.wave.2")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(KarteiTheme.obsidian)
                    .frame(width: 32, height: 32)
                    .background(KarteiTheme.warmAlabaster, in: Circle())
            }
            .buttonStyle(.plain)

            Button {
                store.toggleKnownStatus(for: word)
            } label: {
                Image(systemName: isKnown ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 18))
                    .foregroundStyle(isKnown ? KarteiTheme.dasInk : KarteiTheme.mutedInk.opacity(0.5))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isKnown ? "Bỏ đánh dấu đã biết" : "Đánh dấu đã biết")
        }
        .padding(12)
        .background(KarteiTheme.porcelain, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(KarteiTheme.subtleBorder, lineWidth: 1))
    }
}

private struct DeckDetailSheet: View {
    let deck: VocabDeck
    let onStudyWord: (String) -> Void
    @EnvironmentObject private var store: StudyStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let words = VocabCatalog.shared.allWords.filter { $0.deckId == deck.id }
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    Text(deck.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.bottom, 4)

                    ForEach(words) { word in
                        WordRowCard(word: word) {
                            dismiss()
                            onStudyWord(word.id)
                        }
                        .environmentObject(store)
                    }
                }
                .padding(16)
            }
            .background(KarteiTheme.warmAlabaster)
            .navigationTitle(deck.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Đóng") { dismiss() }
                }
            }
        }
    }
}

private struct StarredWordsSheet: View {
    let onStudyWord: (String) -> Void
    @EnvironmentObject private var store: StudyStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let words = VocabCatalog.shared.allWords.filter { store.starredIds.contains($0.id) }
        NavigationStack {
            Group {
                if words.isEmpty {
                    ContentUnavailableView(
                        "Chưa có từ gắn sao",
                        systemImage: "star",
                        description: Text("Chạm biểu tượng ngôi sao trên thẻ flashcard để lưu những từ bạn hay quên vào đây.")
                    )
                } else {
                    ScrollView {
                        VStack(spacing: 10) {
                            ForEach(words) { word in
                                WordRowCard(word: word) {
                                    dismiss()
                                    onStudyWord(word.id)
                                }
                                .environmentObject(store)
                            }
                        }
                        .padding(16)
                    }
                }
            }
            .background(KarteiTheme.warmAlabaster)
            .navigationTitle("Sổ tay gắn sao")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Xong") { dismiss() }
                }
            }
        }
    }
}
