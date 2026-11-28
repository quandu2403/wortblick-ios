import ActivityKit
import Combine
import Foundation

/// Manages local ActivityKit Live Activities (`pushType: nil`) for full-RGB transparent Lock Screen words.
@MainActor
public final class LiveActivityManager: ObservableObject {
    public static let shared = LiveActivityManager()

    @Published public private(set) var isLiveActivityActive: Bool = false
    @Published public private(set) var statusMessage: String = "Sẵn sàng ghim lên màn hình khóa"

    private init() {
        refreshStatus()
    }

    public func refreshStatus() {
        let activeCount = Activity<WortBlickActivityAttributes>.activities.count
        isLiveActivityActive = activeCount > 0
        if isLiveActivityActive {
            statusMessage = "Đang ghim chữ nổi tự đoán nghĩa trên màn hình khóa"
        } else if !ActivityAuthorizationInfo().areActivitiesEnabled {
            statusMessage = "Hãy bật Hoạt động trực tiếp (Live Activities) trong Cài đặt iPhone"
        } else {
            statusMessage = "Chạm nút bên dưới để ghim từ lên màn hình khóa"
        }
    }

    public func startOrUpdate(
        word: VocabWord,
        mode: DefinitionMode,
        deckTitle: String,
        isMeaningRevealed: Bool = false
    ) async {
        let authInfo = ActivityAuthorizationInfo()
        guard authInfo.areActivitiesEnabled else {
            isLiveActivityActive = false
            statusMessage = "iPhone đang tắt Live Activities cho WortBlick — hãy bật trong Cài đặt"
            return
        }

        UserDefaults.standard.set(isMeaningRevealed, forKey: UserDefaultsKeys.lockMeaningRevealed)
        let state = WortBlickActivityAttributes.ContentState.from(
            word: word,
            mode: mode,
            deckTitle: deckTitle,
            isMeaningRevealed: isMeaningRevealed
        )
        let staleDate = Calendar.current.date(byAdding: .hour, value: 8, to: .now)
        let content = ActivityContent(state: state, staleDate: staleDate)

        let existing = Activity<WortBlickActivityAttributes>.activities
        if let first = existing.first {
            await first.update(content)
            for extra in existing.dropFirst() {
                await extra.end(nil, dismissalPolicy: .immediate)
            }
            isLiveActivityActive = true
            statusMessage = "Đã cập nhật: \(word.displayTitle)"
            return
        }

        do {
            let attributes = WortBlickActivityAttributes()
            _ = try Activity.request(
                attributes: attributes,
                content: content,
                pushType: nil
            )
            isLiveActivityActive = true
            statusMessage = "Đã ghim \(word.displayTitle) lên màn hình khóa!"
        } catch {
            isLiveActivityActive = false
            statusMessage = "Không thể bật Live Activity: \(error.localizedDescription)"
        }
    }

    public func updateIfActive(
        word: VocabWord,
        mode: DefinitionMode,
        deckTitle: String,
        isMeaningRevealed: Bool = false
    ) async {
        let existing = Activity<WortBlickActivityAttributes>.activities
        guard !existing.isEmpty else {
            isLiveActivityActive = false
            return
        }
        UserDefaults.standard.set(isMeaningRevealed, forKey: UserDefaultsKeys.lockMeaningRevealed)
        let state = WortBlickActivityAttributes.ContentState.from(
            word: word,
            mode: mode,
            deckTitle: deckTitle,
            isMeaningRevealed: isMeaningRevealed
        )
        let content = ActivityContent(state: state, staleDate: Calendar.current.date(byAdding: .hour, value: 8, to: .now))
        for activity in existing {
            await activity.update(content)
        }
        isLiveActivityActive = true
        statusMessage = "Đã đồng bộ: \(word.displayTitle)"
    }

    public func endAll() async {
        for activity in Activity<WortBlickActivityAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        isLiveActivityActive = false
        statusMessage = "Đã gỡ chữ nổi khỏi màn hình khóa"
    }
}
