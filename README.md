<p align=center>
  <a href="https://customer.io">
    <img src="https://avatars.githubusercontent.com/u/1152079?s=200&v=4" height="60">
  </a>
</p>

![min Xcode version is 16](https://img.shields.io/badge/min%20Xcode%20version-16-orange)
![min ios version is 15](https://img.shields.io/badge/min%20iOS%20version-15-blue)
[![codecov](https://codecov.io/gh/customerio/customerio-ios/branch/develop/graph/badge.svg?token=IZ9RP9XD1O)](https://codecov.io/gh/customerio/customerio-ios)

# Customer.io iOS SDK

This is the official Customer.io SDK for iOS.

You'll find our [complete SDK documentation at https://customer.io/docs/sdk/ios](https://customer.io/docs/sdk/ios/). 

> [!IMPORTANT]
> **CocoaPods support ended with 5.3.2.** Later versions are released only as a Swift package, so install
> the SDK with Swift Package Manager. If your app uses CocoaPods, follow
> [Moving from CocoaPods to Swift Package Manager](docs/migrate-cocoapods-to-spm.md) to keep getting fixes.
> 5.3.2 and earlier stay installable from CocoaPods.

**The SDK has been tested on iOS devices**. It might work on other Apple devices—tvOS, and watchOS—but we have not officially tested, nor do we officially support, non-iOS devices.

### Upgrading from an older SDK version?

From 4.x, follow the [4.x to 5.0.0 upgrade guide](https://docs.customer.io/integrations/sdk/ios/whats-new/5.0.0-upgrade/).
Guides for older versions are under **What's new** in the
[iOS SDK documentation](https://docs.customer.io/integrations/sdk/ios/quick-start-guide/).

## Summary

To get started, you need to install and initialize the relevant SDK packages in your project. 

We've separated our SDK into packages to minimize our impact on your app's size. You should only install the packages that you need for your project. 

| Product | Required? | Description |
| :-- | :---: | :--- |
| DataPipelines | Yes | [Identify](https://docs.customer.io/integrations/sdk/ios/tracking/identify/) people and [track events](https://docs.customer.io/integrations/sdk/ios/tracking/track-events/) (to trigger campaigns, track metrics, and so on). |
| MessagingPushAPN | No | [Push](https://docs.customer.io/integrations/sdk/ios/push/push-setup/) and [rich push](https://docs.customer.io/integrations/sdk/ios/push/rich-push/) notifications using Apple's Push Notification service (APNs). |
| MessagingPushFCM | No | [Push](https://docs.customer.io/integrations/sdk/ios/push/push-setup/) and [rich push](https://docs.customer.io/integrations/sdk/ios/push/rich-push/) notifications using Firebase Cloud Messaging (FCM). Add `CioFirebaseWrapper` with it. |
| CioFirebaseWrapper | With FCM | Connects `MessagingPushFCM` to Firebase Messaging, which your app adds itself. |
| MessagingPush | No | The push core that `MessagingPushAPN` and `MessagingPushFCM` already include. Add it on its own only if your app uses neither. |
| MessagingInApp | No | [In-app messages](https://docs.customer.io/integrations/sdk/ios/in-app/set-up-in-app/). |
| MessagingInbox | No | The [notification inbox](https://docs.customer.io/integrations/sdk/ios/in-app/inbox/) UI. Includes `MessagingInApp`. |
| Location | No | [Location tracking](https://docs.customer.io/integrations/sdk/ios/tracking/location/). |
| LocationGeofence | No | [Geofencing](https://docs.customer.io/integrations/sdk/ios/tracking/geofencing/). Includes `Location`. |
| LiveActivities | No | [Live Activities](https://docs.customer.io/integrations/sdk/ios/live-activities/set-up/): start activities and update them with push. |
| LiveActivities_Attributes | No | The `CIOActivityAttribute` protocol, for your app and widget extension. Needed for push-to-start. |
| LiveActivities_Templates | No | Customer.io's built-in Live Activity layouts, for your app and widget extension. |

## visionOS Support

This SDK supports visionOS. We have a handy [sample app](Apps/VisionOS/README.md) that demonstrates how to use the Customer.io iOS/Swift SDK. You can find the sample app in the `Apps/VisionOS` directory.

Install the SDK for visionOS with Swift Package Manager, as on iOS.

### visionOS Limitations

While our SDK supports visionOS, there are some limitations:
* We don't support the `MessagingPushFCM` package for visionOS. You must send push notifications over APNS.
* We don't support in-app messaging (the `MessagingInApp` package) for visionOS.

# Getting started 

Install the SDK with Swift Package Manager: in Xcode, choose **File > Add Package Dependencies…** and enter
`https://github.com/customerio/customerio-ios.git`. You need Xcode 16 or later, and access to the
[GitHub repositories the package fetches](docs/migrate-cocoapods-to-spm.md#what-your-build-needs). Moving from
CocoaPods? See [Moving from CocoaPods to Swift Package Manager](docs/migrate-cocoapods-to-spm.md).

For setup and usage, see our complete SDK documentation at [https://customer.io/docs/sdk/ios/](https://customer.io/docs/sdk/ios/).
CocoaPods steps there install 5.3.2 at most, the last CocoaPods release, so use Swift Package Manager instead.

Still building 5.3.2 or earlier with CocoaPods? If a CocoaPods build reports that a generated dependency
target is below the deployment range supported by Xcode, follow the
[deployment-target normalization guide](https://github.com/customerio/customerio-ios/blob/5.3.2/docs/cocoapods-deployment-target-normalization.md)
from the 5.3.2 release.

# Contributing

Thanks for taking an interest in our project! Code contributions are limited to the Customer.io mobile team, so we don't accept pull requests from outside the team. We'd still love to hear from you: if you find a bug or have an idea, [open an issue](https://github.com/customerio/customerio-ios/issues/new/choose) and we're happy to look into it and make the change.

Team members: see the [development instructions](docs/dev-notes/DEVELOPMENT.md) to set up your environment.

> **Note**: We value an open, welcoming, diverse, inclusive, and healthy community for this project. We expect everyone taking part, including in issues, to follow our [code of conduct](CODE_OF_CONDUCT.md).

# License

[MIT](LICENSE)
