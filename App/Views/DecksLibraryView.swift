import SwiftUI

private enum DeckFilter: String, CaseIterable, Identifiable {
    case all = "Tất cả"
    case custom = "Cá nhân"
    case a1 = "A1"
    case a2 = "A2"
    case b1 = "B1"
    case separable = "Tách từ"
    case starred = "Gắn sao"

    var id: String { rawValue }
}

/// Vocabulary deck library, 12 Goethe exam-themed decks, custom word creator/importer & fast LazyVStack search.
public struct DecksLibraryView: View {
    public let onOpenWidgets: () -> Void
    public let onStudyWord: (String) -> Void

    @EnvironmentObject private var store: StudyStore
    @State private var searchText = ""
    @State private var activeFilter: DeckFilter = .all
    @State private var selectedDeck: VocabDeck?
    @State private var showingStarredSheet = false
    @State private var showingCustomCreator = CommandLine.arguments.contains("-qaOpenCustomSheet")

    private let catalog = VocabCatalog.shared

    public init(onOpenWidgets: @escaping () -> Void, onStudyWord: @escaping (String) -> Void) {
        self.onOpenWidgets = onOpenWidgets
        self.onStudyWord = onStudyWord
    }

    public var body: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    headerBar
                    searchBar
                    filterPills

                    if !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        searchResultsSection
                    } else {
                        if activeFilter == .all || activeFilter == .a1 || activeFilter == .a2 {
                            heroGoetheCard
                        }

                        if activeFilter == .all || activeFilter == .custom {
                            customWordsCard
                        }

                        if activeFilter != .custom {
                            sectionHeader
                            deckCardsSection
                        }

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
            DeckDetailSheet(
                deck: deck,
                onStudyWord: onStudyWord,
                onAddCustom: { showingCustomCreator = true }
            )
            .environmentObject(store)
        }
        .sheet(isPresented: $showingStarredSheet) {
            StarredWordsSheet(onStudyWord: onStudyWord)
                .environmentObject(store)
        }
        .sheet(isPresented: $showingCustomCreator) {
            CustomWordSheetView { savedId, pinned in
                if pinned {
                    onOpenWidgets()
                } else {
                    onStudyWord(savedId)
                }
            }
            .environmentObject(store)
        }
    }

    private var headerBar: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Kho từ tiếng Đức")
                    .font(.system(size: 27, weight: .heavy, design: .rounded))
                    .foregroundStyle(KarteiTheme.obsidian)
                Text("\(store.allAvailableWords.count) từ chuẩn Goethe A1–B1 & Cá nhân")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(KarteiTheme.mutedInk)
            }
            Spacer()
            Button {
                showingCustomCreator = true
            } label: {
                Label("Thêm từ", systemImage: "plus")
                    .font(.system(size: 12.5, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(KarteiTheme.obsidian, in: Capsule())
            }
            .buttonStyle(.plain)
        }
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(KarteiTheme.mutedInk)
            TextField("Tìm trong \(store.allAvailableWords.count) từ Đức / nghĩa Việt...", text: $searchText)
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
        let b1Total = catalog.allWords.filter { $0.cefr == "B1" }.count
        let pct = stats.total > 0 ? Double(stats.mastered) / Double(stats.total) : 0
        let pctInt = Int((pct * 100).rounded())

        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "sparkles")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(KarteiTheme.lockAdj)
                Text("CHUẨN WORTLISTE VIỆN GOETHE")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .tracking(0.8)
                    .foregroundStyle(Color.white.opacity(0.72))
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Goethe-Zertifikat A1 & A2")
                    .font(.system(size: 21, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color.white)
                Text("\(stats.total) từ A1–A2 + \(b1Total) từ Đệm B1 · Thuộc \(pctInt)%")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.78))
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
                    Text("\(stats.mastered)/\(stats.total) từ A1–A2")
                        .font(.system(size: 12, design: .monospaced))
                }
                .foregroundStyle(Color.white.opacity(0.82))

                Spacer()

                Button {
                    for d in catalog.decks where d.cefrRange.contains("A1") || d.cefrRange.contains("A2") {
                        store.activeDeckIds.insert(d.id)
                    }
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

    private var customWordsCard: some View {
        let count = store.customWords.count
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "pencil.and.list.clipboard")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(KarteiTheme.derInk)
                    Text("Từ vựng cá nhân của tôi")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(KarteiTheme.obsidian)
                }
                Spacer()
                Text("\(count) từ riêng")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(KarteiTheme.derInk)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(KarteiTheme.derTint, in: Capsule())
            }

            Text("Tự thêm từ mới gặp khi giải đề hoặc dán nhanh cả danh sách từ vựng trên lớp để xoay vòng trên Lock Screen.")
                .font(.system(size: 12.5))
                .foregroundStyle(KarteiTheme.mutedInk)

            HStack(spacing: 8) {
                Button {
                    showingCustomCreator = true
                } label: {
                    Label("Tạo từ / Dán danh sách", systemImage: "plus.circle.fill")
                        .font(.system(size: 12.5, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(KarteiTheme.derInk, in: Capsule())
                }
                .buttonStyle(.plain)

                if count > 0 {
                    Button {
                        selectedDeck = VocabDeck.customDeck
                    } label: {
                        Label("Xem \(count) từ", systemImage: "list.bullet")
                            .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(KarteiTheme.obsidian)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(KarteiTheme.warmAlabaster, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .background(KarteiTheme.porcelain, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(KarteiTheme.derInk.opacity(0.25), lineWidth: 1))
    }

    private var sectionHeader: some View {
        HStack {
            Text("12 CHỦ ĐỀ THI GOETHE & NGỮ PHÁP")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .tracking(0.8)
                .foregroundStyle(KarteiTheme.mutedInk)
            Spacer()
            Text("\(filteredDecks.count) chủ đề")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(KarteiTheme.mutedInk)
        }
        .padding(.top, 4)
    }

    private var filteredDecks: [VocabDeck] {
        catalog.decks.filter { deck in
            switch activeFilter {
            case .all, .starred, .custom: return true
            case .a1: return deck.cefrRange.contains("A1")
            case .a2: return deck.cefrRange.contains("A2")
            case .b1: return deck.cefrRange.contains("B1")
            case .separable: return deck.id == "separable_verbs_a1_a2"
            }
        }
    }

    private var deckCardsSection: some View {
        LazyVStack(spacing: 12) {
            ForEach(filteredDecks) { deck in
                deckCard(for: deck)
            }
        }
    }

    private func deckCard(for deck: VocabDeck) -> some View {
        let deckWords = store.words(inDeck: deck.id)
        let total = deckWords.count
        let mastered = store.masteredCount(in: deck.id)
        let pct = total > 0 ? Int((Double(mastered) / Double(total) * 100).rounded()) : 0
        let isEnabled = store.activeDeckIds.contains(deck.id)
        let sampleWords = Array(deckWords.prefix(3))

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(deck.title)
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(KarteiTheme.obsidian)
                        Text(deck.cefrRange)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(KarteiTheme.secondaryInk)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(KarteiTheme.warmAlabaster, in: Capsule())
                    }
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

                Text("Lưu riêng các từ A1–B1 bạn hay nhầm giống để ôn lại nhanh hoặc ghim lên màn hình khóa.")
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
        let matches = store.allAvailableWords.filter { word in
            word.displayTitle.lowercased().contains(query) ||
            word.spokenWord.lowercased().contains(query) ||
            word.meaningVi.lowercased().contains(query) ||
            word.definitionDe.lowercased().contains(query)
        }

        return LazyVStack(alignment: .leading, spacing: 10) {
            Text("Tìm thấy \(matches.count) kết quả")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(KarteiTheme.mutedInk)

            ForEach(matches.prefix(120)) { word in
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
                        if let pl = word.pluralDisplay {
                            Text(pl)
                                .font(.system(size: 10.5, design: .monospaced))
                                .foregroundStyle(KarteiTheme.pluralInk)
                                .lineLimit(1)
                        }
                        Text(word.isCustomWord ? "Cá nhân" : word.cefr)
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

            if word.isCustomWord {
                Button {
                    store.deleteCustomWord(withId: word.id)
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(KarteiTheme.dieInk)
                        .frame(width: 32, height: 32)
                        .background(KarteiTheme.dieTint, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Xóa từ cá nhân")
            } else {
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
        }
        .padding(12)
        .background(KarteiTheme.porcelain, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(KarteiTheme.subtleBorder, lineWidth: 1))
    }
}

private struct DeckDetailSheet: View {
    let deck: VocabDeck
    let onStudyWord: (String) -> Void
    let onAddCustom: () -> Void
    @EnvironmentObject private var store: StudyStore
    @Environment(\.dismiss) private var dismiss
    @State private var deckQuery = ""

    var body: some View {
        let allDeckWords = store.words(inDeck: deck.id)
        let q = deckQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let words = q.isEmpty ? allDeckWords : allDeckWords.filter {
            $0.displayTitle.lowercased().contains(q) ||
            $0.meaningVi.lowercased().contains(q)
        }

        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    Text("\(allDeckWords.count) từ · \(deck.subtitle)")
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
            .searchable(text: $deckQuery, prompt: "Lọc nhanh trong chủ đề này...")
            .background(KarteiTheme.warmAlabaster)
            .navigationTitle(deck.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if deck.id == UserDefaultsKeys.customDeckId {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Thêm từ") {
                            dismiss()
                            onAddCustom()
                        }
                    }
                }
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
        let words = store.allAvailableWords.filter { store.starredIds.contains($0.id) }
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
                        LazyVStack(spacing: 10) {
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
