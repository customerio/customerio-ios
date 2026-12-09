import CioDataPipelines
import CioFirebaseWrapper
import CioMessagingPushFCM
import SwiftUI
import UIKit

@main
struct FCMConsumerApp: App {
    @UIApplicationDelegateAdaptor(CioAppDelegateWrapper<AppDelegate>.self) private var appDelegate

    var body: some Scene {
        WindowGroup {
            Text("FCM consumer")
        }
    }
}

class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        CustomerIO.initialize(withConfig: SDKConfigBuilder(cdpApiKey: "placeholder-cdp-api-key").build())

        // CI launches this Debug build and fails if it exits. MessagingPushFCM.initialize stops the app when
        // FirebaseMessaging isn't linked, or (Debug only) when its methods don't have the signatures the SDK calls.
        // No FirebaseApp.configure(): it needs a GoogleService-Info.plist, and those checks don't depend on it.
        MessagingPushFCM.initialize(withConfig: MessagingPushConfigBuilder().build())
        return true
    }
}
