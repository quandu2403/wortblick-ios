import SwiftUI

/// Root shell pairing a consistent top WortBlick header with a floating Porcelain capsule tab bar.
public struct MainTabView: View {
    @Binding public var selectedTab: AppTab
    @EnvironmentObject private var store: StudyStore
    @State private var showProfileSettings = CommandLine.arguments.contains("-qaOpenSettings")

    public init(selectedTab: Binding<AppTab>) {
        self._selectedTab = selectedTab
    }

    public var body: some View {
        VStack(spacing: 0) {
            if selectedTab != .quiz {
                topHeader
            }

            Group {
                switch selectedTab {
                case .today:
                    TodayFlashcardView(onOpenWidgets: { selectedTab = .widgets })
                case .decks:
                    DecksLibraryView(onOpenWidgets: { selectedTab = .widgets }, onStudyWord: { wordId in
                        store.focusedWordId = wordId
                        selectedTab = .today
                    })
                case .quiz:
                    ArticleReflexQuizView(onClose: { selectedTab = .today })
                case .widgets:
                    WidgetStudioView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(KarteiTheme.warmAlabaster.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) {
            if selectedTab != .quiz {
                floatingTabBar
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                    .padding(.bottom, 6)
            }
        }
        .sheet(isPresented: $showProfileSettings) {
            SettingsSheetView()
                .environmentObject(store)
        }
    }

    private var topHeader: some View {
        HStack(spacing: 12) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(KarteiTheme.obsidian)
                        .frame(width: 34, height: 34)
                    Text("W")
                        .font(.system(size: 17, weight: .heavy, design: .rounded))
                        .foregroundStyle(KarteiTheme.warmAlabaster)
                }

                Text(headerTitle)
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(KarteiTheme.obsidian)
            }

            Spacer()

            HStack(spacing: 4) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color.orange)
                Text("\(store.streakDays)")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(KarteiTheme.obsidian)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .background(KarteiTheme.porcelain, in: Capsule())
            .overlay(Capsule().stroke(KarteiTheme.subtleBorder, lineWidth: 1))

            Button {
                showProfileSettings = true
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(KarteiTheme.warmAlabaster)
                    .frame(width: 34, height: 34)
                    .background(KarteiTheme.obsidian, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Cài đặt học tập")
        }
        .padding(.horizontal, 18)
        .padding(.top, 8)
        .padding(.bottom, 6)
    }

    private var headerTitle: String {
        switch selectedTab {
        case .today: return "WortBlick"
        case .decks: return "Kho Từ"
        case .quiz: return "Phản Xạ"
        case .widgets: return "Widgets"
        }
    }

    private var floatingTabBar: some View {
        HStack(spacing: 4) {
            ForEach(AppTab.allCases) { tab in
                let isSelected = selectedTab == tab
                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                        selectedTab = tab
                    }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tab.systemImage)
                            .font(.system(size: 14, weight: .semibold))
                        Text(tab.title)
                            .font(.system(size: 11, weight: isSelected ? .bold : .medium, design: .rounded))
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }
                    .foregroundStyle(isSelected ? KarteiTheme.warmAlabaster : KarteiTheme.secondaryInk)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .padding(.horizontal, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(isSelected ? KarteiTheme.obsidian : Color.clear)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(KarteiTheme.porcelain)
                .shadow(color: Color.black.opacity(0.08), radius: 16, x: 0, y: 6)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(KarteiTheme.subtleBorder, lineWidth: 1)
        )
    }
}

private struct SettingsSheetView: View {
    @EnvironmentObject private var store: StudyStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Mục tiêu mỗi ngày") {
                    Stepper("Số từ mục tiêu: \(store.dailyGoal) từ", value: $store.dailyGoal, in: 5...60, step: 5)
                    Picker("Chu kỳ tự đổi Widget", selection: $store.rotationMinutes) {
                        Text("15 phút").tag(15)
                        Text("30 phút").tag(30)
                        Text("60 phút").tag(60)
                    }
                }

                Section("Kiểu giải nghĩa mặc định") {
                    Picker("Hiển thị nghĩa", selection: $store.definitionMode) {
                        ForEach(DefinitionMode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .pickerStyle(.inline)
                }

                Section("Quản lý từ A1 đã ẩn") {
                    Text("Hiện đã ẩn \(store.alreadyKnownIds.count) từ bạn đánh dấu 'Đã biết rồi'.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Button("Khôi phục các từ A1 đã ẩn") {
                        store.resetHiddenA1Words()
                    }
                }
            }
            .navigationTitle("Tùy chỉnh học tập")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Xong") { dismiss() }
                }
            }
        }
    }
}
