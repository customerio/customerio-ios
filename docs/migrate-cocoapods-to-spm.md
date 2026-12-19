# Moving from CocoaPods to Swift Package Manager

CocoaPods support ended with **5.3.2**, the last version published to CocoaPods trunk. CocoaPods trunk
stopped accepting new versions on December 2, 2026, so every later version is released only as a
Swift package: a git tag of this repository, plus a
[GitHub Release](https://github.com/customerio/customerio-ios/releases). Apps that install the SDK with
CocoaPods stay on 5.3.2 and get no further fixes until they move to Swift Package Manager.

Every 5.x release is a Swift package with the same modules as its pods, so on 5.x you can move at the version
you're on and upgrade later. The one exception is an app that uses the core push pod (`CustomerIOMessagingPush`)
without an APN or FCM pod: its `MessagingPush` product arrives in 5.4.0, so move to 5.4.0 or later. On 4.x or earlier, some pods have no product at the same version (for example,
`CioFirebaseWrapper` joined this package in 5.0.0), so upgrade to 5.x first with the
[4.x to 5.0.0 upgrade guide](https://docs.customer.io/integrations/sdk/ios/whats-new/5.0.0-upgrade/).

This guide is for native iOS apps. React Native, Expo and Flutter apps get the iOS SDK through their
Customer.io package; follow that package's upgrade guide instead.

## What stays the same

- Your `import` lines. Each Swift package product builds the same module its pod did, for example
  `import CioDataPipelines` and `import CioMessagingPushAPN`.
- Your initialization code, `Info.plist` keys, entitlements and App Group setup.
- The code in your Notification Service Extension and Live Activity widget.

## What your build needs

- **Xcode 16 or later.** The package depends on `customerio/jist` 0.1.0, whose manifest declares
  `swift-tools-version: 6.0`, and older Xcode versions can't read it. Xcode fetches every dependency of the
  package, including ones the products you add don't use, so this applies to every app on 5.x.
- **FCM apps: the Xcode your Firebase version supports.** Firebase 12.12 and later require Xcode 26.2 or later.
  Firebase 12.19's package still resolves from Xcode 16.3, but Firebase doesn't support building it there.
  Firebase 11.12 to 12.11 require Xcode 16.2 or later.
- **Access to GitHub.** Xcode fetches these six repositories from GitHub when it resolves packages. If your CI
  restricts network access, allow them or mirror them:
  - `customerio/customerio-ios`
  - `customerio/cdp-analytics-swift`
  - `customerio/jist`
  - `LaunchDarkly/swift-eventsource`
  - `segmentio/sovran-swift`
  - `segmentio/jsonsafeencoding-swift`

## Which product replaces each pod

| Pod in your Podfile | Swift package product |
| :-- | :-- |
| `CustomerIODataPipelines`, `CustomerIO/DataPipelines`, or `CustomerIO` with no subspec | `DataPipelines` |
| `CustomerIOMessagingPushAPN` or `CustomerIO/MessagingPushAPN` | `MessagingPushAPN` |
| `CustomerIOMessagingPushFCM` or `CustomerIO/MessagingPushFCM` | `MessagingPushFCM` |
| `CustomerIOMessagingPush` or `CustomerIO/MessagingPush`, with no APN or FCM pod | `MessagingPush`, from 5.4.0. Earlier versions have no product for it on its own. With an APN or FCM pod, it comes with that product and needs no line of its own. |
| `CioFirebaseWrapper`, `CioFirebaseWrapper/Core`, `CioFirebaseWrapper/FirebaseMessaging` or `CustomerIO/FirebaseWrapper` | `CioFirebaseWrapper`, plus Firebase (see [FCM apps](#fcm-apps)) |
| `CustomerIOMessagingInApp` or `CustomerIO/MessagingInApp` | `MessagingInApp` |
| `CustomerIOMessagingInbox` or `CustomerIO/MessagingInbox` | `MessagingInbox` |
| `CustomerIOLocation` or `CustomerIO/Location` | `Location` |
| `CustomerIOLocationGeofence` or `CustomerIO/LocationGeofence` | `LocationGeofence` |
| `CustomerIOLiveActivities` or `CustomerIO/LiveActivities` | `LiveActivities` |
| `CustomerIOLiveActivitiesAttributes` or `CustomerIO/LiveActivitiesAttributes` | `LiveActivities_Attributes` |
| `CustomerIOLiveActivitiesTemplates` or `CustomerIO/LiveActivitiesTemplates` | `LiveActivities_Templates` |
| `CustomerIOCommon`, `CustomerIOTrackingMigration` or `CustomerIO/Migration` | No product of their own. They come with the products above. |

## Steps

### 1. Remove the Customer.io pods

1. Note the Customer.io version in your `Podfile.lock` (for example, `CustomerIODataPipelines (5.3.2)`).
   You'll need it in the next section, and the steps below remove it from the lock file.
2. In your `Podfile`, delete every Customer.io line in every target (the app, the Notification Service
   Extension and the Live Activity widget): each pod whose name starts with `CustomerIO` and each
   `CioFirebaseWrapper` line. FCM apps: read [FCM apps](#fcm-apps) first. If you'll keep Firebase on
   CocoaPods, add `pod 'FirebaseMessaging'` to your app target now, because removing `CioFirebaseWrapper`
   also removes the Firebase pods it brought in.
3. If your `Podfile` still lists other pods, run `pod install`. CocoaPods removes the Customer.io pods
   and their frameworks from your targets.
4. If no pods are left, run `pod deintegrate`, then delete `Podfile`, `Podfile.lock` and the `Pods`
   folder. Delete the `.xcworkspace` too if CocoaPods created it and it holds nothing else, and open your
   `.xcodeproj` from now on.

### 2. Add the Swift package to your app

1. In Xcode, choose **File > Add Package Dependencies…**.
2. Enter `https://github.com/customerio/customerio-ios.git`.
3. Set **Dependency Rule**. To move without changing SDK version, choose **Exact Version** and enter the
   version you noted from `Podfile.lock`. To take later fixes, choose **Up to Next Major Version**
   starting from the version you're on. If you're replacing the core push pod with the `MessagingPush`
   product, use 5.4.0 or later either way.
4. Choose **Add Package**. In the product list, add each product from the table that matches a pod you
   removed, with your app target in the **Add to Target** column.

### 3. Add the push product to your Notification Service Extension

Skip this if your app has no Notification Service Extension (used for rich push and delivery metrics).

1. Select your project, then the Notification Service Extension target, then **General**.
2. Under **Frameworks and Libraries**, choose **+** and add **MessagingPushAPN** for APNs, or
   **MessagingPushFCM** for FCM. Add only that product; the extension needs no other Customer.io product
   and no Firebase product.

### 4. Add the Live Activity products to your widget extension

Skip this if your app has no Live Activity widget.

1. Select your project, then the widget extension target, then **General**.
2. Under **Frameworks and Libraries**, choose **+** and add **LiveActivities_Attributes** and, if the
   widget renders Customer.io's built-in templates, **LiveActivities_Templates**.
3. Add nothing else from the Customer.io package to the widget. These two products have no dependency on
   the rest of the SDK, which keeps the full SDK out of the extension.

### 5. Build and check

1. Choose **Product > Clean Build Folder**, then build and run the app.
2. Build the Notification Service Extension and widget schemes too, if your project has them.
3. Send a test push and, if you use them, start a test Live Activity, to confirm both extensions still
   work.

### 6. Commit `Package.resolved`

Xcode records the package versions it resolved in `Package.resolved`, under `xcshareddata/swiftpm` in your
`.xcworkspace` (or, without a workspace, in `YourApp.xcodeproj/project.xcworkspace`). Commit it.

When you change the Customer.io version later, resolve packages again and commit the updated `Package.resolved`
with the version change. Xcode resolves when you change the version under **Package Dependencies**; from the
command line, run `xcodebuild -resolvePackageDependencies` with your `-workspace` (or `-project`) and `-scheme`.
A CI build with `-onlyUsePackageVersionsFromResolvedFile` or `-disableAutomaticPackageResolution` fails with
`an out-of-date resolved file was detected` while the file still has the old version.

## FCM apps

The `CioFirebaseWrapper` pod (unless you used `CioFirebaseWrapper/Core`) brought in Firebase Messaging for
you. The `CioFirebaseWrapper` Swift package product doesn't depend on Firebase: it finds Firebase Messaging in
your app at runtime. So your app has to link Firebase Messaging itself. Do one of these:

- **Firebase from Swift Package Manager (recommended).** Add `https://github.com/firebase/firebase-ios-sdk`
  with **File > Add Package Dependencies…** and add the **FirebaseMessaging** product to your app target.
- **Firebase from CocoaPods.** If your app keeps other pods, keep or add `pod 'FirebaseMessaging'` in your
  app target. Leave the Customer.io products on Swift Package Manager.

Either way, use Firebase 8.7.0 or later, below 14.0.0 (the range the `CioFirebaseWrapper` pod allowed). If
your app registers Firebase Installation IDs in place of FCM tokens, use 12.19.0 or later.

Link Firebase in one way only. Linking it from both would put two copies of Firebase's classes in your app.

If Firebase is linked statically, make sure your app target's **Other Linker Flags** include `-ObjC`.
CocoaPods can add it through its own build settings, and those go away with the pods. The adapter looks
Firebase's classes up at runtime, and without `-ObjC` the linker can leave them out;
`MessagingPushFCM.initialize` then stops the app with a message saying FirebaseMessaging isn't linked.

## Troubleshooting

**`Signing for "Customer.io_CioDataPipelines" requires a development team`** (or another `Customer.io_` name)
when archiving. Your build passes one signing identity to every target, as fastlane's `gym` with
`codesigning_identity` does, or `xcodebuild CODE_SIGN_IDENTITY=...`. The `Customer.io_` targets are the
resource bundles of the Swift package, which hold its privacy manifests. Xcode signs Swift package targets
itself, and your project's signing settings don't reach them, so with that identity and no team they fail. As
pods they didn't, because CocoaPods leaves pod resource bundles unsigned. This happens even when your
project uses Xcode's automatic signing, as long as the build command passes an identity. Any one of these
fixes it:

- Stop passing a build-wide identity and pass only your team, `DEVELOPMENT_TEAM=TEAMID`. With `gym`, remove
  `codesigning_identity` and add `xcargs: "DEVELOPMENT_TEAM=TEAMID"`.
- If every target in your app, extensions included, already has a provisioning profile set, you can keep the
  identity: add `CODE_SIGN_STYLE=Manual` and pass the identity's full name, for example
  `CODE_SIGN_IDENTITY="Apple Distribution: Your Company (TEAMID)"`. A generic name such as
  `Apple Development` still fails. With `gym`, set `codesigning_identity` to the full name and add
  `xcargs: "CODE_SIGN_STYLE=Manual"`. `CODE_SIGN_STYLE` on the command line applies to every target, so a
  target that signs automatically then fails with `requires a provisioning profile`.
- Set the signing identity per target in your Xcode project instead of for the whole build.

If your build command doesn't pass a signing identity, you don't need to change anything.

## Need help?

[Open an issue](https://github.com/customerio/customerio-ios/issues/new/choose) and we'll help you move.
