import SwiftUI
import WidgetKit

@main
struct WortBlickWidgetsBundle: WidgetBundle {
    var body: some Widget {
        LockScreenLiveActivityWidget()
        KarteiHomeWidget()
        ArticleQuizHomeWidget()
    }
}
