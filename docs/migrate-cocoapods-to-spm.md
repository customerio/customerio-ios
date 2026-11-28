# Moving from CocoaPods to Swift Package Manager

CocoaPods support ended with **5.3.1**, the last version published to CocoaPods trunk. CocoaPods trunk
stops accepting new versions in December 2026, so 5.3.2 and every later version is released only as a
Swift package: a git tag of this repository, plus a
[GitHub Release](https://github.com/customerio/customerio-ios/releases). Apps that install the SDK with
CocoaPods stay on 5.3.1 and get no further fixes until they move to Swift Package Manager.

Every 5.x release is a Swift package with the same modules as its pods, so on 5.x you can move at the version
you're on and upgrade later. On 4.x or earlier, some pods have no product at the same version (for example,
`CioFirebaseWrapper` joined this package in 5.0.0), so upgrade to 5.x first with the guides in our
[migration docs](https://customer.io/docs/sdk/ios/migrate-upgrade/).

This guide is for native iOS apps. React Native, Expo and Flutter apps get the iOS SDK through their
Customer.io package; follow that package's upgrade guide instead.

## What stays the same

- Your `import` lines. Each Swift package product builds the same module its pod did, for example
  `import CioDataPipelines` and `import CioMessagingPushAPN`.
- Your initialization code, `Info.plist` keys, entitlements and App Group setup.
- The code in your Notification Service Extension and Live Activity widget.

## Which product replaces each pod

| Pod in your Podfile | Swift package product |
| :-- | :-- |
| `CustomerIODataPipelines`, `CustomerIO/DataPipelines`, or `CustomerIO` with no subspec | `DataPipelines` |
| `CustomerIOMessagingPushAPN` or `CustomerIO/MessagingPushAPN` | `MessagingPushAPN` |
| `CustomerIOMessagingPushFCM` or `CustomerIO/MessagingPushFCM` | `MessagingPushFCM` |
| `CioFirebaseWrapper` or `CustomerIO/FirebaseWrapper` | `CioFirebaseWrapper`, plus Firebase (see [FCM apps](#fcm-apps)) |
| `CustomerIOMessagingInApp` or `CustomerIO/MessagingInApp` | `MessagingInApp` |
| `CustomerIOMessagingInbox` or `CustomerIO/MessagingInbox` | `MessagingInbox` |
| `CustomerIOLocation` or `CustomerIO/Location` | `Location` |
| `CustomerIOLocationGeofence` or `CustomerIO/LocationGeofence` | `LocationGeofence` |
| `CustomerIOLiveActivities` or `CustomerIO/LiveActivities` | `LiveActivities` |
| `CustomerIOLiveActivitiesAttributes` or `CustomerIO/LiveActivitiesAttributes` | `LiveActivities_Attributes` |
| `CustomerIOLiveActivitiesTemplates` or `CustomerIO/LiveActivitiesTemplates` | `LiveActivities_Templates` |
| `CustomerIOCommon`, `CustomerIOMessagingPush`, `CustomerIOTrackingMigration`, `CustomerIO/MessagingPush`, `CustomerIO/Migration` | No product of their own. They come with the products above. |

## Steps

### 1. Remove the Customer.io pods

1. In your `Podfile`, delete every Customer.io line in every target (the app, the Notification Service
   Extension and the Live Activity widget): each pod whose name starts with `CustomerIO` and each
   `CioFirebaseWrapper` line.
2. If your `Podfile` still lists other pods, run `pod install`. CocoaPods removes the Customer.io pods
   and their frameworks from your targets.
3. If no pods are left, run `pod deintegrate`, then delete `Podfile`, `Podfile.lock` and the `Pods`
   folder. Delete the `.xcworkspace` too if CocoaPods created it and it holds nothing else, and open your
   `.xcodeproj` from now on.

### 2. Add the Swift package to your app

1. In Xcode, choose **File > Add Package Dependencies…**.
2. Enter `https://github.com/customerio/customerio-ios.git`.
3. Set **Dependency Rule** to **Up to Next Major Version**, starting from the version you want (5.3.2 or
   later to get fixes after 5.3.1).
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

## FCM apps

The `CioFirebaseWrapper` pod brought in Firebase Messaging for you. The `CioFirebaseWrapper` Swift package
product doesn't depend on Firebase: it finds Firebase Messaging in your app at runtime. So your app has to
link Firebase Messaging itself. Do one of these:

- **Firebase from Swift Package Manager (recommended).** Add `https://github.com/firebase/firebase-ios-sdk`
  with **File > Add Package Dependencies…** and add the **FirebaseMessaging** product to your app target.
  Use Firebase 8.7.0 or later, below 14.0.0 (the range the `CioFirebaseWrapper` pod allowed). If your app
  registers Firebase Installation IDs in place of FCM tokens, use 12.19.0 or later.
- **Firebase from CocoaPods.** If your app keeps other pods, keep or add `pod 'FirebaseMessaging'` in your
  app target. Leave the Customer.io products on Swift Package Manager.

Link Firebase in one way only. Linking it from both would put two copies of Firebase's classes in your app.

## Need help?

[Open an issue](https://github.com/customerio/customerio-ios/issues/new/choose) and we'll help you move.
