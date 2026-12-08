import CioLiveActivities_Templates
import SwiftUI
import WidgetKit

/// Widget bundle for the FCM sample app's Live Activities.
///
/// Both widgets are SDK-provided templates — the app only supplies branding. This exists to prove an
/// app can render Customer.io Live Activities without writing any widget UI, linking only the
/// `LiveActivities_Attributes` and `LiveActivities_Templates` products in its widget extension.
@main
struct LiveActivityWidgetBundle: WidgetBundle {
    var body: some Widget {
        if #available(iOS 16.2, *) {
            CIOSegmentsLiveActivity(branding: CIOSegmentsBranding())
            CIOCountdownTimerLiveActivity(branding: CIOCountdownTimerBranding())
        }
    }
}
