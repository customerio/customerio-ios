> [!IMPORTANT]
> CocoaPods support ended with 5.3.2. Later versions are released only as a Swift package (a git tag of this repository) and a GitHub Release. To keep getting fixes, move your app to Swift Package Manager: see [Moving from CocoaPods to Swift Package Manager](docs/migrate-cocoapods-to-spm.md).

## [5.8.2](https://github.com/customerio/customerio-ios/compare/5.8.1...5.8.2) (2026-12-29)

### Bug Fixes

* **live-activities:** follow only activities started or adopted through the SDK or started by Customer.io ([#1464](https://github.com/customerio/customerio-ios/issues/1464)) ([3f38e96](https://github.com/customerio/customerio-ios/commit/3f38e965a4e1479f0aae039715e11b9c18acd0ee))

## [5.8.1](https://github.com/customerio/customerio-ios/compare/5.8.0...5.8.1) (2026-12-28)

### Bug Fixes

* **in-app:** keep the app's orientation and status bar while a popup shows ([#1473](https://github.com/customerio/customerio-ios/issues/1473)) ([dff79f5](https://github.com/customerio/customerio-ios/commit/dff79f57bb8e0eb17de99fae85a119ec2eeb062f))

## [5.8.0](https://github.com/customerio/customerio-ios/compare/5.7.0...5.8.0) (2026-12-28)

### Features

* **in-app:** let apps pause and resume popups ([#1477](https://github.com/customerio/customerio-ios/issues/1477)) ([9ab59ce](https://github.com/customerio/customerio-ios/commit/9ab59ce68086a848ab4c50a18e3417534fff24a1))
  * `pauseMessageDisplay()` holds popups back, for example during a checkout or a video, and `resumeMessageDisplay()` lets them show again. To start paused, call `setMessageDisplayPaused(true)` on `MessagingInAppConfigBuilder`.
  * A popup that's already open stays open. Inline messages and the inbox aren't affected.

### Bug Fixes

* **in-app:** keep a popup that finishes loading behind a permission prompt or Control Center, and show it once when the app is active again. It used to load again and again until then, and the app got a `messageDismissed` event each time for a popup nobody saw ([#1475](https://github.com/customerio/customerio-ios/issues/1475)) ([3b75ad3](https://github.com/customerio/customerio-ios/commit/3b75ad37a))
* **in-app:** ignore a popup that finishes loading after it was dismissed, for example by a page rule or a sign-out. It counted as shown with nothing on screen, and could block every later popup ([#1476](https://github.com/customerio/customerio-ios/issues/1476)) ([13875bb](https://github.com/customerio/customerio-ios/commit/13875bbcb))
* **push:** show the whole push carousel on an iPhone held sideways. The bottom of the image and the title were cut off ([#1474](https://github.com/customerio/customerio-ios/issues/1474)) ([4117ed4](https://github.com/customerio/customerio-ios/commit/4117ed486))
* **live-activities:** `adopt(_:)` keeps the instance ID the server gave an activity, so its updates and end still reach it ([#1461](https://github.com/customerio/customerio-ios/issues/1461)) ([2a596cc](https://github.com/customerio/customerio-ios/commit/2a596cc3c))

## [5.7.0](https://github.com/customerio/customerio-ios/compare/5.6.2...5.7.0) (2026-12-22)

### Features

* **push:** add push carousels to the iOS SDK ([#1444](https://github.com/customerio/customerio-ios/issues/1444)) ([d1aabc8](https://github.com/customerio/customerio-ios/commit/d1aabc8bcfa0f0e755461368797d0425861794f5))

## [5.6.2](https://github.com/customerio/customerio-ios/compare/5.6.1...5.6.2) (2026-12-17)

### Bug Fixes

* **live-activities:** pass a directly registered push token to Live Activities ([#1441](https://github.com/customerio/customerio-ios/issues/1441)) ([5e0b237](https://github.com/customerio/customerio-ios/commit/5e0b2379810a8e414b0250ab87ba22f3ecb7708f))

## [5.6.1](https://github.com/customerio/customerio-ios/compare/5.6.0...5.6.1) (2026-12-16)

### Bug Fixes

* **in-app:** dismiss an inline message once when its view is released ([#1442](https://github.com/customerio/customerio-ios/issues/1442)) ([69475f3](https://github.com/customerio/customerio-ios/commit/69475f38c0a488e9d09b00ee2c111088997d0829))

## [5.6.0](https://github.com/customerio/customerio-ios/compare/5.5.0...5.6.0) (2026-12-16)

### Features

* **push:** report push setup status on the device and profile ([#1443](https://github.com/customerio/customerio-ios/issues/1443)) ([1c5e07f](https://github.com/customerio/customerio-ios/commit/1c5e07f6cec7ad828b929bf16667d19d0fa5ddf8))

## [5.5.0](https://github.com/customerio/customerio-ios/compare/5.4.9...5.5.0) (2026-12-11)

### Features

* **inbox:** add unopened and total counts, a count stream and mark all as opened ([#1438](https://github.com/customerio/customerio-ios/issues/1438)) ([b0d435c](https://github.com/customerio/customerio-ios/commit/b0d435c742425d81c7162a5456c2c9f24d49418b))

## [5.4.9](https://github.com/customerio/customerio-ios/compare/5.4.8...5.4.9) (2026-12-10)

### Bug Fixes

* **in-app:** keep the SSE inbox in memory when an older queue response lands after it ([#1436](https://github.com/customerio/customerio-ios/issues/1436)) ([a015e9f](https://github.com/customerio/customerio-ios/commit/a015e9fa1b43749eba6dfaa91584520ba8139a2f))

## [5.4.8](https://github.com/customerio/customerio-ios/compare/5.4.7...5.4.8) (2026-12-10)

### Bug Fixes

* update the analytics library to 1.10.4 ([#1432](https://github.com/customerio/customerio-ios/issues/1432)) ([49337de](https://github.com/customerio/customerio-ios/commit/49337de2243dd8bac2d5be4158f3f7ce4082eda8))

## [5.4.7](https://github.com/customerio/customerio-ios/compare/5.4.6...5.4.7) (2026-12-08)

### Bug Fixes

* **INAPP-15186:** stop inline messages from closing the open modal ([#1409](https://github.com/customerio/customerio-ios/issues/1409)) ([584d4b7](https://github.com/customerio/customerio-ios/commit/584d4b72b7f7b3a1b84aae185417ea357c7476a3))

## [5.4.6](https://github.com/customerio/customerio-ios/compare/5.4.5...5.4.6) (2026-12-08)

### Bug Fixes

* **INAPP-15185:** keep the most important inline message for each element ([#1410](https://github.com/customerio/customerio-ios/issues/1410)) ([0603fcc](https://github.com/customerio/customerio-ios/commit/0603fcc4655c1d31ae419a4661e3e723f69c9c01))

## [5.4.5](https://github.com/customerio/customerio-ios/compare/5.4.4...5.4.5) (2026-12-03)

### Bug Fixes

* **in-app:** keep SSE deliveries in the queue body a 304 replays ([#1419](https://github.com/customerio/customerio-ios/issues/1419)) ([f599868](https://github.com/customerio/customerio-ios/commit/f5998683f8223881b0b7a3b2854cc4d08835fc36))

## [5.4.4](https://github.com/customerio/customerio-ios/compare/5.4.3...5.4.4) (2026-12-03)

### Bug Fixes

* expose internal Swift products only to our own CI jobs ([#1426](https://github.com/customerio/customerio-ios/issues/1426)) ([8c0f5aa](https://github.com/customerio/customerio-ios/commit/8c0f5aa8e0ec9305b4677013ae6dadf87faf84eb))

## [5.4.3](https://github.com/customerio/customerio-ios/compare/5.4.2...5.4.3) (2026-12-03)

### Bug Fixes

* keep in-app SSE retrying when a stop and start overlap ([#1424](https://github.com/customerio/customerio-ios/issues/1424)) ([1c72600](https://github.com/customerio/customerio-ios/commit/1c726008460ac2164d9c3504a0ebe3ad377dc7e2))

## [5.4.2](https://github.com/customerio/customerio-ios/compare/5.4.1...5.4.2) (2026-12-03)

### Bug Fixes

* create Live Activity push-to-start streams one at a time ([#1425](https://github.com/customerio/customerio-ios/issues/1425)) ([f91ea92](https://github.com/customerio/customerio-ios/commit/f91ea9247f94b2dc7e7924d999486cd50aa1696d))

## [5.4.1](https://github.com/customerio/customerio-ios/compare/5.4.0...5.4.1) (2026-12-01)

### Bug Fixes

* allow LDSwiftEventSource 3.4.x so apps using LaunchDarkly 11.7+ resolve ([#1421](https://github.com/customerio/customerio-ios/issues/1421)) ([073c3b3](https://github.com/customerio/customerio-ios/commit/073c3b3ee0575347697e3208653f050925a3a09d))

## [5.4.0](https://github.com/customerio/customerio-ios/compare/5.3.2...5.4.0) (2026-11-30)

### Features

* add a MessagingPush Swift package product ([#1408](https://github.com/customerio/customerio-ios/issues/1408)) ([3396e18](https://github.com/customerio/customerio-ios/commit/3396e18f7f2fa24ab09a752c72545fd5b5f169b8))

## [5.3.2](https://github.com/customerio/customerio-ios/compare/5.3.1...5.3.2) (2026-11-27)

### Bug Fixes

* restore foreground push presentation with FlutterFire (MBL-2907) ([#1398](https://github.com/customerio/customerio-ios/issues/1398)) ([15b7853](https://github.com/customerio/customerio-ios/commit/15b7853a54d1ae4cf30c90b319774c0ea9388de3))

## [5.3.1](https://github.com/customerio/customerio-ios/compare/5.3.0...5.3.1) (2026-11-22)

### Bug Fixes

* never call the notification content handler for a push Customer.io didn't send ([#1396](https://github.com/customerio/customerio-ios/issues/1396)) ([80ddf37](https://github.com/customerio/customerio-ios/commit/80ddf3727e3564990f2ead9758a5b7c74c47b805))

## [5.3.0](https://github.com/customerio/customerio-ios/compare/5.2.1...5.3.0) (2026-11-16)

### Features

* **datapipeline:** report the APNs environment as a device attribute ([#1395](https://github.com/customerio/customerio-ios/issues/1395)) ([e4aba46](https://github.com/customerio/customerio-ios/commit/e4aba4669ddf53a92d453dc957af7843caa61c4c))

## [5.2.1](https://github.com/customerio/customerio-ios/compare/5.2.0...5.2.1) (2026-11-11)

### Bug Fixes

* **datapipeline:** refresh push_enabled when the app becomes active ([#1394](https://github.com/customerio/customerio-ios/issues/1394)) ([059513c](https://github.com/customerio/customerio-ios/commit/059513ce2bfc72c8ea3289ca6ac1b7b94b92825f))

## [5.2.0](https://github.com/customerio/customerio-ios/compare/5.1.3...5.2.0) (2026-11-10)

### Features

* support silent push data and delivered receipts ([#1388](https://github.com/customerio/customerio-ios/issues/1388)) ([802c0f5](https://github.com/customerio/customerio-ios/commit/802c0f5b12389fdf759c2cffe53491f8e27a7673))

## [5.1.3](https://github.com/customerio/customerio-ios/compare/5.1.2...5.1.3) (2026-10-28)

### Bug Fixes

* keep in-app modal content visible when the keyboard opens ([#1364](https://github.com/customerio/customerio-ios/issues/1364)) ([737ba84](https://github.com/customerio/customerio-ios/commit/737ba8433c962e5750521ec3f6b13e9e99235eec))

## [5.1.2](https://github.com/customerio/customerio-ios/compare/5.1.1...5.1.2) (2026-10-27)

### Bug Fixes

* **in-app:** SSE and queue fetch fixes for user switch, anonymous identify, foreground ([#1368](https://github.com/customerio/customerio-ios/issues/1368)) ([2650ff4](https://github.com/customerio/customerio-ios/commit/2650ff49805e59a481665cca3d6435268b36e758))

## [5.1.1](https://github.com/customerio/customerio-ios/compare/5.1.0...5.1.1) (2026-10-27)

### Bug Fixes

* keep the app delegate's push registration callbacks when auto-fetching the token ([#1373](https://github.com/customerio/customerio-ios/issues/1373)) ([8a4072a](https://github.com/customerio/customerio-ios/commit/8a4072aa77b375bbff9681dc0df7cd5f4e75bc28))

## [5.1.0](https://github.com/customerio/customerio-ios/compare/5.0.0...5.1.0) (2026-10-27)

### Features

* **MBL-2652:** let in-app start without a site ID when set up with a pk_ key ([#1370](https://github.com/customerio/customerio-ios/issues/1370)) ([3a33261](https://github.com/customerio/customerio-ios/commit/3a33261433d8d87fc4b6aa40259cba052efba2ab))

## [5.0.0](https://github.com/customerio/customerio-ios/compare/4.13.0...5.0.0) (2026-10-26)

### ⚠ BREAKING CHANGES

* raise the minimum iOS version to 15 (#1335)

### Features

* raise the minimum iOS version to 15 ([#1335](https://github.com/customerio/customerio-ios/issues/1335)) ([ea67726](https://github.com/customerio/customerio-ios/commit/ea6772651dc35af05df6d01fed7b43cdf4a1bc5e))

## [4.13.0](https://github.com/customerio/customerio-ios/compare/4.12.3...4.13.0) (2026-10-23)

### Features

* **geofence:** add dwell and observed exit duration (MBL-2493, MBL-2495) ([#1346](https://github.com/customerio/customerio-ios/issues/1346)) ([6b45f0e](https://github.com/customerio/customerio-ios/commit/6b45f0e0a5c05c91aae05638331e067a9fca8618))

## [4.12.3](https://github.com/customerio/customerio-ios/compare/4.12.2...4.12.3) (2026-10-22)

### Bug Fixes

* **MBL-2604:** refuse sk_ keys in the notification service extension ([#1362](https://github.com/customerio/customerio-ios/issues/1362)) ([d98314e](https://github.com/customerio/customerio-ios/commit/d98314e3192a66809097b36128a24c88f5bfbc96))

## [4.12.2](https://github.com/customerio/customerio-ios/compare/4.12.1...4.12.2) (2026-10-22)

### Bug Fixes

* track launch lifecycle events when the SDK initializes after app launch ([#1354](https://github.com/customerio/customerio-ios/issues/1354)) ([b88d612](https://github.com/customerio/customerio-ios/commit/b88d612433ab68239cf43d6adf5875f1916ce4b4))

## [4.12.1](https://github.com/customerio/customerio-ios/compare/4.12.0...4.12.1) (2026-10-22)

### Bug Fixes

* **messagingpush:** support apiHost in Notification Service Extension ([#1357](https://github.com/customerio/customerio-ios/issues/1357)) ([eca12ff](https://github.com/customerio/customerio-ios/commit/eca12ff8ae0d1f239d0169c2953d2194d5cb4953))

## [4.12.0](https://github.com/customerio/customerio-ios/compare/4.11.0...4.12.0) (2026-10-21)

### Features

* **MBL-2604:** support pk_ public keys, refuse sk_ keys and move storage to the new key ([#1342](https://github.com/customerio/customerio-ios/issues/1342)) ([34592d8](https://github.com/customerio/customerio-ios/commit/34592d846e53ecb5c42a4fd8de532ed37e30d5ef))

## [4.11.0](https://github.com/customerio/customerio-ios/compare/4.10.0...4.11.0) (2026-10-21)

### Features

* **messagingpush:** register with Firebase Installation ID ([#1334](https://github.com/customerio/customerio-ios/issues/1334)) ([136f01c](https://github.com/customerio/customerio-ios/commit/136f01c7b77ebbdc7df20da8da72550a84df8ccb))

## [4.10.0](https://github.com/customerio/customerio-ios/compare/4.9.0...4.10.0) (2026-10-08)

### Breaking Changes

* **Initialization:** The SDK no longer initializes when you pass a secret API key (one starting with `ak_`) to `SDKConfigBuilder(cdpApiKey:)`. It logs the error "Secret (ak_) keys must not be used in apps" and skips initialization, so no data is sent. What to do: make sure your app uses your public API key, not a secret `ak_` key.

### Features

* **Initialization:** The SDK now reads your data center region from the prefix of public API keys (`wk_us_` or `wk_eu_`) when you don't call `.region(_:)` on `SDKConfigBuilder`. A region you set explicitly with `.region(_:)` still takes precedence, and keys without a prefix still default to US. ([#1326](https://github.com/customerio/customerio-ios/issues/1326)) ([3483fd8](https://github.com/customerio/customerio-ios/commit/3483fd860e5507a7d1f1ede2b116e1c7df9102ee))

## [4.9.0](https://github.com/customerio/customerio-ios/compare/4.8.1...4.9.0) (2026-09-25)

### Features

* **Geofencing:** Added support for polygon geofences. Geofences defined by a polygon are now monitored by their actual shape, and the SDK decides on the device whether the user is inside, instead of using a circle around the area. Circular geofences work as before. ([#1308](https://github.com/customerio/customerio-ios/issues/1308)) ([0c76d4b](https://github.com/customerio/customerio-ios/commit/0c76d4b7d9f2ff59065ad230df770ed05e399b5e))

## [4.8.1](https://github.com/customerio/customerio-ios/compare/4.8.0...4.8.1) (2026-09-16)

### Bug Fixes

* **In-app messages:** Pinned the `LDSwiftEventSource` dependency to 3.3.0 for Swift Package Manager and CocoaPods. Version 3.3.1 raised its minimum iOS version to 15.0, which caused build failures for apps that support iOS 13 or 14. ([#1292](https://github.com/customerio/customerio-ios/issues/1292)) ([cc19396](https://github.com/customerio/customerio-ios/commit/cc193963a4af96c79370cd9eb09f8499cb4af78c))

## [4.8.0](https://github.com/customerio/customerio-ios/compare/4.7.9...4.8.0) (2026-09-09)

### Upgrade notes

* **Notification Inbox:** The visual Notification Inbox no longer includes built-in English VoiceOver labels for the bell, unread count, loading indicator, or empty state. If you don't provide labels, these elements have no VoiceOver label. What to do: pass a `NotificationInboxAccessibilityLabels` value (with `bell`, `bellWithUnreadCount`, `loadingIndicator`, and `emptyState`) to `MessagingInAppConfigBuilder.setNotificationInboxAccessibilityLabels(_:)`, using your own localized strings.

### Features

* **Notification Inbox:** The visual Notification Inbox's empty state now shows your workspace's dimmed bell icon instead of hardcoded English text, and you can supply your own localized VoiceOver labels with the new `setNotificationInboxAccessibilityLabels(_:)` option on `MessagingInAppConfigBuilder`. ([#1251](https://github.com/customerio/customerio-ios/issues/1251)) ([d5f46dd](https://github.com/customerio/customerio-ios/commit/d5f46dd8eeab98209842cbf6a66bc915c88da3fa))

## [4.7.9](https://github.com/customerio/customerio-ios/compare/4.7.8...4.7.9) (2026-09-08)

### Bug Fixes

* **Dependencies:** Security update to the Faraday Ruby gem (1.10.6) used by the SDK's build tooling. Faraday is not included in the SDK itself, so apps are not affected. ([#1257](https://github.com/customerio/customerio-ios/issues/1257)) ([b24741e](https://github.com/customerio/customerio-ios/commit/b24741e94bb88314c85ba7d5a68ae0c2e9ebce83))

## [4.7.8](https://github.com/customerio/customerio-ios/compare/4.7.7...4.7.8) (2026-09-04)

### Bug Fixes

* **In-app messages:** `InAppEventListener` now tells you why an in-app message failed. A new callback, `errorWithMessage(message:error:)`, provides an `InAppMessageError` with a `reason` (`network`, `timeout`, `renderFailed`, `webViewCrashed`, or `internalError`), plus an optional `detail` description and `code`. Existing implementations of `errorWithMessage(message:)` keep working and still receive failures. What to do: to get the failure reason, implement `errorWithMessage(message:error:)` in your listener. ([#1238](https://github.com/customerio/customerio-ios/issues/1238)) ([3733867](https://github.com/customerio/customerio-ios/commit/37338679d33d1f7a76e3d0fb209f5993b44fc7b4))

## [4.7.7](https://github.com/customerio/customerio-ios/compare/4.7.6...4.7.7) (2026-08-31)

### Bug Fixes

* **Notification Inbox:** Fixed a crash that could occur when a network request for in-app or visual inbox content failed (for example, with no connection or a DNS error). The request's error is now reported once instead of twice. ([#1233](https://github.com/customerio/customerio-ios/issues/1233)) ([2a36ef2](https://github.com/customerio/customerio-ios/commit/2a36ef227e39402d85aaf31f7d2abdb9455d9598))

## [4.7.6](https://github.com/customerio/customerio-ios/compare/4.7.5...4.7.6) (2026-08-24)

### Bug Fixes

* **In-app messages:** Fixed a crash that could occur when a modal in-app message was dismissed. ([#1222](https://github.com/customerio/customerio-ios/issues/1222)) ([0da3107](https://github.com/customerio/customerio-ios/commit/0da310774edede6a4328c38b259e1fa8246de5c6))

## [4.7.5](https://github.com/customerio/customerio-ios/compare/4.7.4...4.7.5) (2026-08-21)

### Bug Fixes

* **In-app messages:** In-app message requests now include your app's bundle identifier, so Customer.io can target in-app messages to a specific app. No changes are needed in your app. ([#1210](https://github.com/customerio/customerio-ios/issues/1210)) ([7227169](https://github.com/customerio/customerio-ios/commit/7227169cf88208993de5e4d81afec45dd764185a))

## [4.7.4](https://github.com/customerio/customerio-ios/compare/4.7.3...4.7.4) (2026-08-18)

### Bug Fixes

* **Push:** Fixed an issue where a `UNUserNotificationCenter` delegate set by your app or another SDK could stop receiving notification callbacks after Customer.io initialized. Delegates set before or after `MessagingPush` initialization now all receive `willPresent` and `didReceive` callbacks alongside Customer.io. ([#1211](https://github.com/customerio/customerio-ios/issues/1211)) ([fc575b7](https://github.com/customerio/customerio-ios/commit/fc575b72ef4922c65bb0caecf7c8d5f94cd40a8d))

## [4.7.3](https://github.com/customerio/customerio-ios/compare/4.7.2...4.7.3) (2026-08-10)

### Bug Fixes

* **In-app messages:** The SDK now fetches in-app and inbox messages at a higher priority, so loading them isn't delayed behind other background work. ([#1198](https://github.com/customerio/customerio-ios/issues/1198)) ([d9a745e](https://github.com/customerio/customerio-ios/commit/d9a745efc31c03bc8fc0207d75b57e5ba4da1294))

## [4.7.2](https://github.com/customerio/customerio-ios/compare/4.7.1...4.7.2) (2026-08-06)

### Bug Fixes

* **Geofencing:** Improved geofence reliability. The SDK now updates only the regions that changed instead of re-registering every region on each sync, picks the nearest geofences by distance to their boundary rather than their center, and keeps receiving events for a region after iOS temporarily stops monitoring it and then resumes. ([#1192](https://github.com/customerio/customerio-ios/issues/1192)) ([1a020e0](https://github.com/customerio/customerio-ios/commit/1a020e002dd6b1f1f52513074d625d0a78636a38))

## [4.7.1](https://github.com/customerio/customerio-ios/compare/4.7.0...4.7.1) (2026-08-05)

### Bug Fixes

* **In-app messages:** Fixed page rules that contain a dot (for example, `dashboard.account.settings`). These rules never matched, so the in-app messages that used them didn't appear. ([#1174](https://github.com/customerio/customerio-ios/issues/1174)) ([00e81bb](https://github.com/customerio/customerio-ios/commit/00e81bb522ab1257d2cddee4300bc1e04c6cc2ca))

## [4.7.0](https://github.com/customerio/customerio-ios/compare/4.6.1...4.7.0) (2026-07-30)

### Features

* **Notification Inbox:** Added the visual Notification Inbox, a ready-made SwiftUI inbox UI in the new `CioMessagingInbox` module (Swift Package Manager product `MessagingInbox`, CocoaPods pod `CustomerIOMessagingInbox`). It provides `NotificationInboxOverlay`, `NotificationInboxBell`, and `NotificationInboxView`, styled with the branding you set up in Customer.io. This release also adds `InboxEventListener`, which you can register with `MessagingInApp.shared.setInboxEventListener(_:)` to be notified when inbox messages are shown, opened, dismissed, or have an action taken. ([#1141](https://github.com/customerio/customerio-ios/issues/1141)) ([74217fd](https://github.com/customerio/customerio-ios/commit/74217fdacdc5fee035c869acf2af2b8b933fb8ae))

## [4.6.1](https://github.com/customerio/customerio-ios/compare/4.6.0...4.6.1) (2026-07-24)

### Bug Fixes

* **Push:** Fixed an issue where wrapping your app delegate with Customer.io hid the protocols your app delegate conforms to. This prevented some Flutter plugins (such as `quick_actions_ios`) from registering for app lifecycle callbacks. ([#1163](https://github.com/customerio/customerio-ios/issues/1163)) ([3852901](https://github.com/customerio/customerio-ios/commit/3852901921abaa3529f6a5bd07a901f150e6c87f))

## [4.6.0](https://github.com/customerio/customerio-ios/compare/4.5.3...4.6.0) (2026-07-06)

### Features

* **In-app messages:** Added dark mode support for in-app messages. By default (`.auto`), messages follow your app's light or dark appearance, including live changes. What to do: to force a scheme, call `.setColorScheme(.light)` or `.setColorScheme(.dark)` on `MessagingInAppConfigBuilder`, or change it at runtime with `MessagingInApp.shared.setColorScheme(_:)`. ([#1131](https://github.com/customerio/customerio-ios/issues/1131)) ([f92d058](https://github.com/customerio/customerio-ios/commit/f92d058b40be00492757f5343f00d317d6e53a3e))

## [4.5.3](https://github.com/customerio/customerio-ios/compare/4.5.2...4.5.3) (2026-06-22)

### Bug Fixes

* Fixed a race condition in the SDK's internal event handling that could occasionally deliver the same internal event twice between SDK modules. ([#1099](https://github.com/customerio/customerio-ios/issues/1099)) ([8aacf3a](https://github.com/customerio/customerio-ios/commit/8aacf3ac782e9c7914e1e4158832489c19390b5b))

## [4.5.2](https://github.com/customerio/customerio-ios/compare/4.5.1...4.5.2) (2026-06-16)

### Bug Fixes

* Internal test fix only. No changes to SDK behavior. ([#1097](https://github.com/customerio/customerio-ios/issues/1097)) ([ac4659c](https://github.com/customerio/customerio-ios/commit/ac4659caffa82bae339f3538b6f765c32a2617a1))

## [4.5.1](https://github.com/customerio/customerio-ios/compare/4.5.0...4.5.1) (2026-06-15)

### Bug Fixes

* Test-only mock code is no longer compiled into the SDK's libraries. No changes to SDK APIs or behavior. ([#1093](https://github.com/customerio/customerio-ios/issues/1093)) ([6539766](https://github.com/customerio/customerio-ios/commit/65397666d4e82eeec788ade4fb4aea19c876890a))

## [4.5.0](https://github.com/customerio/customerio-ios/compare/4.4.3...4.5.0) (2026-06-05)

### Features

* **Identify:** The SDK now skips repeated `identify` calls for the same user within a session when you don't pass any traits, which reduces duplicate identify events. The first `identify` after each app launch, calls that include traits (including an empty dictionary), calls for a different user, and the first call after `clearIdentify()` are still sent. ([#1080](https://github.com/customerio/customerio-ios/issues/1080)) ([174e133](https://github.com/customerio/customerio-ios/commit/174e13316cc47df627b8ef71960f1d33433df80f))

## [4.4.3](https://github.com/customerio/customerio-ios/compare/4.4.2...4.4.3) (2026-05-08)

### Bug Fixes

* re-export CioInternalCommon to allow CustomerIO extensions ([#1041](https://github.com/customerio/customerio-ios/issues/1041)) ([937ba8e](https://github.com/customerio/customerio-ios/commit/937ba8ea1c7cae157e9dca41a198c17c07cf7879))

## [4.4.2](https://github.com/customerio/customerio-ios/compare/4.4.1...4.4.2) (2026-05-06)

### Bug Fixes

* Fixed duplicate completion handler call crash ([#1040](https://github.com/customerio/customerio-ios/issues/1040)) ([eddd38c](https://github.com/customerio/customerio-ios/commit/eddd38c932a9b874951fa5d0183b5b3f9959e12a))

## [4.4.1](https://github.com/customerio/customerio-ios/compare/4.4.0...4.4.1) (2026-04-14)

### Bug Fixes

* Fix in-app messages not displaying when app returns from background when SSE enabled ([#1031](https://github.com/customerio/customerio-ios/issues/1031)) ([a7e586f](https://github.com/customerio/customerio-ios/commit/a7e586fca1453a8c0a6b48954c30521a6ee899fd))

## [4.4.0](https://github.com/customerio/customerio-ios/compare/4.3.1...4.4.0) (2026-04-02)

### Features

* Push delivery reslience improvement ([#1030](https://github.com/customerio/customerio-ios/issues/1030)) ([2d6379d](https://github.com/customerio/customerio-ios/commit/2d6379d36e1cddbd7890677934586b27fc787f97))

## [4.3.1](https://github.com/customerio/customerio-ios/compare/4.3.0...4.3.1) (2026-03-10)

### Bug Fixes

* Do not log errors when removing files that doesn't exist ([#1022](https://github.com/customerio/customerio-ios/issues/1022)) ([f67eab4](https://github.com/customerio/customerio-ios/commit/f67eab450553950011f8f71f2814f4296db46170))

## [4.3.0](https://github.com/customerio/customerio-ios/compare/4.2.0...4.3.0) (2026-03-09)

### Features

* Location enrichment ([#1019](https://github.com/customerio/customerio-ios/issues/1019)) ([6f0549d](https://github.com/customerio/customerio-ios/commit/6f0549d7b8db95c6452b5f510322aa990c5fec8d))

## [4.2.0](https://github.com/customerio/customerio-ios/compare/4.1.2...4.2.0) (2026-02-20)

### Features

* support for notification inbox ([#1011](https://github.com/customerio/customerio-ios/issues/1011)) ([d84c8b6](https://github.com/customerio/customerio-ios/commit/d84c8b65569bd7598882c21c6890b4dd9d68ac68))

## [4.1.2](https://github.com/customerio/customerio-ios/compare/4.1.1...4.1.2) (2026-02-05)

### Bug Fixes

* Crash in swizzled didRegisterForRemoteNotificationsWithDeviceToken for FCM ([#990](https://github.com/customerio/customerio-ios/issues/990)) ([13d4d43](https://github.com/customerio/customerio-ios/commit/13d4d43f725b1052c449c41bcc1f96fb5b0d935b))

## [4.1.1](https://github.com/customerio/customerio-ios/compare/4.1.0...4.1.1) (2026-01-26)

### Bug Fixes

* Fixed intermittent test failure and crashing of the EventBusHandler ([#982](https://github.com/customerio/customerio-ios/issues/982)) ([d045741](https://github.com/customerio/customerio-ios/commit/d0457411479ab93b1618bb183ac19e4d6a17602e))

## [4.1.0](https://github.com/customerio/customerio-ios/compare/4.0.0...4.1.0) (2026-01-13)

### Features

* In-App SSE ([#975](https://github.com/customerio/customerio-ios/issues/975)) ([c8345c5](https://github.com/customerio/customerio-ios/commit/c8345c526d3bdb83dd77428a7d433191b01c4aba))

## [4.0.0](https://github.com/customerio/customerio-ios/compare/3.14.0...4.0.0) (2025-10-16)

### ⚠ BREAKING CHANGES

* Move Firebase direct depdency out of main iOS SDK (#960)

### Features

* Move Firebase direct depdency out of main iOS SDK ([#960](https://github.com/customerio/customerio-ios/issues/960)) ([361964e](https://github.com/customerio/customerio-ios/commit/361964edc4628590ad896dcbf6a3b1ca82cd20bb))

## [3.14.0](https://github.com/customerio/customerio-ios/compare/3.13.1...3.14.0) (2025-10-08)

### Features

* in-app anonymous support ([#956](https://github.com/customerio/customerio-ios/issues/956)) ([ca93707](https://github.com/customerio/customerio-ios/commit/ca93707b5471ea5ceb0ec40a9a78e32dcb8eda26))

## [3.13.1](https://github.com/customerio/customerio-ios/compare/3.13.0...3.13.1) (2025-08-27)

### Bug Fixes

* build issues on xcode 26 beta ([#949](https://github.com/customerio/customerio-ios/issues/949)) ([f5674b5](https://github.com/customerio/customerio-ios/commit/f5674b5ef7eedcbe9f8512a654e8fc0b773b8447))

## [3.13.0](https://github.com/customerio/customerio-ios/compare/3.12.0...3.13.0) (2025-08-21)

### Features

* Align public API with other CIO SDK platforms ([#948](https://github.com/customerio/customerio-ios/issues/948)) ([b63efd7](https://github.com/customerio/customerio-ios/commit/b63efd789f27afe803a879e500ed28fabb344f14))

## [3.12.0](https://github.com/customerio/customerio-ios/compare/3.11.0...3.12.0) (2025-08-18)

### Features

* Added support for queue sticky sessions ([#946](https://github.com/customerio/customerio-ios/issues/946)) ([4b42003](https://github.com/customerio/customerio-ios/commit/4b420032758794ed2874aa921e1907452a29c9d6))

## [3.11.0](https://github.com/customerio/customerio-ios/compare/3.10.9...3.11.0) (2025-07-22)

### Features

* allow Firebase 12 support ([#938](https://github.com/customerio/customerio-ios/issues/938)) ([3a417ec](https://github.com/customerio/customerio-ios/commit/3a417ecc8d77cb77b0cf38c2b6d77d22c884b8d9))

## [3.10.9](https://github.com/customerio/customerio-ios/compare/3.10.8...3.10.9) (2025-07-21)

### Bug Fixes

* add default implementation for SPI methods ([#936](https://github.com/customerio/customerio-ios/issues/936)) ([c7ba900](https://github.com/customerio/customerio-ios/commit/c7ba900e4e5d1c17e8fd598b645784d2f7e95c00))

## [3.10.8](https://github.com/customerio/customerio-ios/compare/3.10.7...3.10.8) (2025-07-08)

### Bug Fixes

* Preserve numeric types when doing sanitization for JSON ([#935](https://github.com/customerio/customerio-ios/issues/935)) ([cbf95fd](https://github.com/customerio/customerio-ios/commit/cbf95fdbdf72142f5b711ce9e0cb0ad81835ff41))

## [3.10.7](https://github.com/customerio/customerio-ios/compare/3.10.6...3.10.7) (2025-06-26)

### Bug Fixes

* add bridge classes for cross platform inline messaging support ([#933](https://github.com/customerio/customerio-ios/issues/933)) ([2a4dbb9](https://github.com/customerio/customerio-ios/commit/2a4dbb98a8cfe6a3eea6e5fd6adf61a0015d0fb8))

## [3.10.6](https://github.com/customerio/customerio-ios/compare/3.10.5...3.10.6) (2025-06-25)

### Bug Fixes

* Sanitize unsupported numeric values ([#930](https://github.com/customerio/customerio-ios/issues/930)) ([2a848e4](https://github.com/customerio/customerio-ios/commit/2a848e4ad5b2e9b215f23339bf29c9ffddd6d18e))

## [3.10.5](https://github.com/customerio/customerio-ios/compare/3.10.4...3.10.5) (2025-06-04)

### Bug Fixes

* Fix in-app messages not overlaying safe area top and bottom ([#925](https://github.com/customerio/customerio-ios/issues/925)) ([8ed7d7b](https://github.com/customerio/customerio-ios/commit/8ed7d7b828a38eb4c6bdffd5db0ccaa5ddf0cd72))

## [3.10.4](https://github.com/customerio/customerio-ios/compare/3.10.3...3.10.4) (2025-06-02)

### Bug Fixes

* FCM version upper and lower bound   ([#929](https://github.com/customerio/customerio-ios/issues/929)) ([a0211d3](https://github.com/customerio/customerio-ios/commit/a0211d32739bc54eb6e503e4ad1846d14ddaa241))

## [3.10.3](https://github.com/customerio/customerio-ios/compare/3.10.2...3.10.3) (2025-05-30)

### Bug Fixes

* premature deallocation of the rich push http client ([1edb75c](https://github.com/customerio/customerio-ios/commit/1edb75c141fbc20e42266f2a27c0ea0ff5fdb7e9))
* premature deallocation of the rich push http client ([#924](https://github.com/customerio/customerio-ios/issues/924)) ([9a985c1](https://github.com/customerio/customerio-ios/commit/9a985c1830990a8a2e68a44da5f7dbf4b7f47f62))

## [3.10.2](https://github.com/customerio/customerio-ios/compare/3.10.1...3.10.2) (2025-05-27)

### Bug Fixes

* multi screen views action handling ([#920](https://github.com/customerio/customerio-ios/issues/920)) ([0426e06](https://github.com/customerio/customerio-ios/commit/0426e0614c20b5aea68c8faebcdd60a5a557959a))

## [3.10.1](https://github.com/customerio/customerio-ios/compare/3.10.0...3.10.1) (2025-05-26)

### Bug Fixes

* Fixed issue with duplicate internal call for setting device token ([#922](https://github.com/customerio/customerio-ios/issues/922)) ([0f5d7f0](https://github.com/customerio/customerio-ios/commit/0f5d7f01bdeaeaf8fb324367a5f0df110f64e301))

## [3.10.0](https://github.com/customerio/customerio-ios/compare/3.9.0...3.10.0) (2025-05-23)

### Features

* support for FCM 11.12.0 ([#918](https://github.com/customerio/customerio-ios/issues/918)) ([dcc21e0](https://github.com/customerio/customerio-ios/commit/dcc21e0a0f881b31057c379a935ab24a948d0069))

## [3.9.0](https://github.com/customerio/customerio-ios/compare/3.8.2...3.9.0) (2025-05-15)

### Features

* Swizzling removal - Compatibility improvements for `showPushAppInForeground` ([#897](https://github.com/customerio/customerio-ios/issues/897)) ([b99818a](https://github.com/customerio/customerio-ios/commit/b99818a789156248e5c49d7e52985c178522a1f9))

## [3.8.2](https://github.com/customerio/customerio-ios/compare/3.8.1...3.8.2) (2025-04-22)

### Bug Fixes

* updated test as traits are empty by default and limit FCM ceiling version  ([#880](https://github.com/customerio/customerio-ios/issues/880)) ([78f11d6](https://github.com/customerio/customerio-ios/commit/78f11d6d3fc6cc6a4870dfc6b8e60f12d21d6d67))

## [3.8.1](https://github.com/customerio/customerio-ios/compare/3.8.0...3.8.1) (2025-04-02)

### Bug Fixes

* Analytics version updated to 1.7.3+cio.1 ([#874](https://github.com/customerio/customerio-ios/issues/874)) ([c8b4568](https://github.com/customerio/customerio-ios/commit/c8b45686fd7522ef6a7a56856de133e22483ebfc))

## [3.8.0](https://github.com/customerio/customerio-ios/compare/3.7.2...3.8.0) (2025-01-30)

### Features

* inline in-app  ([#864](https://github.com/customerio/customerio-ios/issues/864)) ([35fba9b](https://github.com/customerio/customerio-ios/commit/35fba9b8171ca50138553d2c2d6a87a747a90c49))

## [3.7.2](https://github.com/customerio/customerio-ios/compare/3.7.1...3.7.2) (2025-01-08)

### Bug Fixes

* Fix in-app messages overlay color ignored from message payload ([#843](https://github.com/customerio/customerio-ios/issues/843)) ([bbc708d](https://github.com/customerio/customerio-ios/commit/bbc708dbb5b72d124b09ad3536df064f91410ea5))

## [3.7.1](https://github.com/customerio/customerio-ios/compare/3.7.0...3.7.1) (2025-01-06)

### Bug Fixes

* interact with Gist timer on main ([#840](https://github.com/customerio/customerio-ios/issues/840)) ([93200a4](https://github.com/customerio/customerio-ios/commit/93200a420d589962d12c618f63b64dce03c8940b))

## [3.7.0](https://github.com/customerio/customerio-ios/compare/3.6.0...3.7.0) (2025-01-01)

### Features

* add option to disable screen view usage ([#844](https://github.com/customerio/customerio-ios/issues/844)) ([486e228](https://github.com/customerio/customerio-ios/commit/486e2281f91715fcbcfa9dbde01743329e838fda))

## [3.6.0](https://github.com/customerio/customerio-ios/compare/3.5.1...3.6.0) (2024-11-13)

### Features

* support for large in-app messages ([#831](https://github.com/customerio/customerio-ios/issues/831)) ([3731f68](https://github.com/customerio/customerio-ios/commit/3731f685a19bd1e9840c53ab3bcd70e37deac182))

## [3.5.1](https://github.com/customerio/customerio-ios/compare/3.5.0...3.5.1) (2024-10-25)

### Bug Fixes

* dismiss keyboard on showing in app message on CDP SDK ([#828](https://github.com/customerio/customerio-ios/issues/828)) ([faad28a](https://github.com/customerio/customerio-ios/commit/faad28a02f085b5f4a334bc9122dbfe862e38119))

## [3.5.0](https://github.com/customerio/customerio-ios/compare/3.4.1...3.5.0) (2024-10-16)

### Features

* support for wrapper SDKs ([#819](https://github.com/customerio/customerio-ios/issues/819)) ([171dfdc](https://github.com/customerio/customerio-ios/commit/171dfdc45a43f9560f24ae2d7ea2dcd3b71297c8))

## [3.4.1](https://github.com/customerio/customerio-ios/compare/3.4.0...3.4.1) (2024-10-01)

### Bug Fixes

* crash when switching screens frequently ([#820](https://github.com/customerio/customerio-ios/issues/820)) ([62268a4](https://github.com/customerio/customerio-ios/commit/62268a4a3248ba62f7898f6a0cb25e9e7cb5d015))

## [3.4.0](https://github.com/customerio/customerio-ios/compare/3.3.3...3.4.0) (2024-09-17)

### Features

* state-driven in-app messaging ([#815](https://github.com/customerio/customerio-ios/issues/815)) ([5cd651b](https://github.com/customerio/customerio-ios/commit/5cd651b0cc9a3593bdc1e782565bcf89ede87eb3))

## [3.3.3](https://github.com/customerio/customerio-ios/compare/3.3.2...3.3.3) (2024-08-08)

### Bug Fixes

* tuist users not able to install CIO iOS SDK SPM manifest issue ([#791](https://github.com/customerio/customerio-ios/issues/791)) ([cd1346a](https://github.com/customerio/customerio-ios/commit/cd1346a8ee9bd7c0b81c7e92d4ffc7507a904d9f))

## [3.3.2](https://github.com/customerio/customerio-ios/compare/3.3.1...3.3.2) (2024-06-27)

### Bug Fixes

* differentiate every push event handler installed in app ([#751](https://github.com/customerio/customerio-ios/issues/751)) ([ca5abb3](https://github.com/customerio/customerio-ios/commit/ca5abb349f4006a6de5f5b9c1355c7f422877c7c))

## [3.3.1](https://github.com/customerio/customerio-ios/compare/3.3.0...3.3.1) (2024-06-25)

### Bug Fixes

* display in-app messages with page rules set and kill/re-open app ([#746](https://github.com/customerio/customerio-ios/issues/746)) ([cfae57d](https://github.com/customerio/customerio-ios/commit/cfae57d1b675865ca980c22f52abaeee9c9baa33))

## [3.3.0](https://github.com/customerio/customerio-ios/compare/3.2.3...3.3.0) (2024-06-17)

### Features

* do not show modal message if change screens and page rule enabled ([#731](https://github.com/customerio/customerio-ios/issues/731)) ([cb1d014](https://github.com/customerio/customerio-ios/commit/cb1d014d52f7c53af6650e185857ba0e5468db49))

## [3.2.3](https://github.com/customerio/customerio-ios/compare/3.2.2...3.2.3) (2024-06-13)

### Bug Fixes

* 3rd party SDK compatibility when SDK forwards push events back to us ([#736](https://github.com/customerio/customerio-ios/issues/736)) ([ccb0f47](https://github.com/customerio/customerio-ios/commit/ccb0f47297cca52c5023d149a325d9099dbdccd8))

## [3.2.2](https://github.com/customerio/customerio-ios/compare/3.2.1...3.2.2) (2024-05-29)


### Bug Fixes

* action tracking for in-app ([#728](https://github.com/customerio/customerio-ios/issues/728)) ([c1f69c1](https://github.com/customerio/customerio-ios/commit/c1f69c167205238673265eda60aa5183bf14181a))

## [3.2.1](https://github.com/customerio/customerio-ios/compare/3.2.0...3.2.1) (2024-05-27)


### Bug Fixes

* crash on emulator while development ([#725](https://github.com/customerio/customerio-ios/issues/725)) ([7ca2dc2](https://github.com/customerio/customerio-ios/commit/7ca2dc2fb8b65bb5f01dbbe7fc14ec2c0b1b7031))

## [3.2.0](https://github.com/customerio/customerio-ios/compare/3.1.3...3.2.0) (2024-05-07)


### Features

* segment compatibility ([#685](https://github.com/customerio/customerio-ios/issues/685)) ([7298783](https://github.com/customerio/customerio-ios/commit/7298783adb888c014f30f04eb4d20e4bc6e9d810))

## [3.1.3](https://github.com/customerio/customerio-ios/compare/3.1.2...3.1.3) (2024-04-24)


### Bug Fixes

* update segment internal SPM dependencies with fixed version ([#708](https://github.com/customerio/customerio-ios/issues/708)) ([c02742e](https://github.com/customerio/customerio-ios/commit/c02742eed420bd40d87bf4bf22d6a7e7727cdaab))

## [3.1.2](https://github.com/customerio/customerio-ios/compare/3.1.1...3.1.2) (2024-04-16)


### Bug Fixes

* track bq migration for identify profile events with no attributes ([2fb4827](https://github.com/customerio/customerio-ios/commit/2fb4827ff0e59329e5bb2fc185b0e5781544c58a))

## [3.1.1](https://github.com/customerio/customerio-ios/compare/3.1.0...3.1.1) (2024-04-15)


### Bug Fixes

* added alias for Region ([#693](https://github.com/customerio/customerio-ios/issues/693)) ([1619c72](https://github.com/customerio/customerio-ios/commit/1619c72e9acbf0b95fa0d7e5f8e25bf4fd2fc1d2))

## [3.1.0](https://github.com/customerio/customerio-ios/compare/3.0.2...3.1.0) (2024-04-10)


### Features

* privacy manifest files ([#677](https://github.com/customerio/customerio-ios/issues/677)) ([e5c6dc7](https://github.com/customerio/customerio-ios/commit/e5c6dc7b6841ca31c02f2bd61cd49dc9c6604055))

## [3.0.2](https://github.com/customerio/customerio-ios/compare/3.0.1...3.0.2) (2024-04-09)


### Bug Fixes

* [visionos] Minor project cleanup ([#688](https://github.com/customerio/customerio-ios/issues/688)) ([d2934fe](https://github.com/customerio/customerio-ios/commit/d2934fe1ad5255f35568411ee0c5362c052cd7ed))

## [3.0.2](https://github.com/customerio/customerio-ios/compare/3.0.1...3.0.2) (2024-04-05)


### Bug Fixes

* [visionos] Minor project cleanup ([#688](https://github.com/customerio/customerio-ios/issues/688)) ([d2934fe](https://github.com/customerio/customerio-ios/commit/d2934fe1ad5255f35568411ee0c5362c052cd7ed))

## [3.0.1](https://github.com/customerio/customerio-ios/compare/3.0.0...3.0.1) (2024-03-21)


### Bug Fixes

* install 3.0 with Swift Package Manager from Xcode ([#660](https://github.com/customerio/customerio-ios/issues/660)) ([45b0367](https://github.com/customerio/customerio-ios/commit/45b0367451b81aae952ee4f248226be48a37650f))

## [3.0.0](https://github.com/customerio/customerio-ios/compare/2.12.5...3.0.0) (2024-03-20)


### ⚠ BREAKING CHANGES

* iOS as a source for Data Pipelines (#659)

### Features

* iOS as a source for Data Pipelines ([#659](https://github.com/customerio/customerio-ios/issues/659)) ([0a68373](https://github.com/customerio/customerio-ios/commit/0a683732a8eea6372445b30c4bcce2f1dc9caa86))
* migration module to cater to all migration tasks  ([#530](https://github.com/customerio/customerio-ios/issues/530)) ([2feb1d4](https://github.com/customerio/customerio-ios/commit/2feb1d4af49d1cf80ef1eecacb7ce2ea0a7881c9))


### Bug Fixes

* add attributes to properties  ([#649](https://github.com/customerio/customerio-ios/issues/649)) ([4b02e92](https://github.com/customerio/customerio-ios/commit/4b02e926e64ad3f26b111a7b7ff6a421d71203d9))
* all sdk modules can only be initialized once ([ae46c7f](https://github.com/customerio/customerio-ios/commit/ae46c7f01c73d5db5a40d23f5959be7bf83c2e93))
* app crash on identify method ([#458](https://github.com/customerio/customerio-ios/issues/458)) ([13e9862](https://github.com/customerio/customerio-ios/commit/13e9862b3e8161185e7f5dd823297187eb79d78a))
* compilation for test ([f14b773](https://github.com/customerio/customerio-ios/commit/f14b77331c372689cc8d1791b625500ab4b3182b))
* compilation issue ([420a61e](https://github.com/customerio/customerio-ios/commit/420a61e40d7a899bca7549390cbc33fbff16d7c4))
* eventbus handler ref ([#469](https://github.com/customerio/customerio-ios/issues/469)) ([8c8ef91](https://github.com/customerio/customerio-ios/commit/8c8ef91bfbd7722ecd911f6be83a7ec5e1cc0725))
* journey id in migration payload ([#653](https://github.com/customerio/customerio-ios/issues/653)) ([3b649c9](https://github.com/customerio/customerio-ios/commit/3b649c905946af1922665b183007b008d8bc0274))
* prevent duplicate automatic screenview events from being tracked ([fea9ec5](https://github.com/customerio/customerio-ios/commit/fea9ec5ea498e25b24d65ef9e619790102337a0d))
* pushEventHandler test ([dc80fc2](https://github.com/customerio/customerio-ios/commit/dc80fc2d66c290ad7080ac8e05a4cded2f729071))
* remove occurrence of autoTrackDeviceAttributes from all push modules ([#505](https://github.com/customerio/customerio-ios/issues/505)) ([8dc6507](https://github.com/customerio/customerio-ios/commit/8dc6507582f1aed97fb80229df152f2ec152b186))
* removed last_used from properties  ([#477](https://github.com/customerio/customerio-ios/issues/477)) ([b0b9631](https://github.com/customerio/customerio-ios/commit/b0b9631d88c558206f88d7de161ec51c7a15c2cf))
* sample app issues ([#551](https://github.com/customerio/customerio-ios/issues/551)) ([05544b3](https://github.com/customerio/customerio-ios/commit/05544b3014b5276d21be736a9618046321967f23))
* use git commit instead of git branch for segment dependency ([d245015](https://github.com/customerio/customerio-ios/commit/d2450154725c54898b5d08defacdd2e2f37406e8))

## [2.12.5](https://github.com/customerio/customerio-ios/compare/2.12.4...2.12.5) (2024-03-18)


### Bug Fixes

* do not bundle .md files in cocoapods deployments ([15dbb48](https://github.com/customerio/customerio-ios/commit/15dbb48b942008178f5d6433fe9fc144f7c740b9))

## [2.12.4](https://github.com/customerio/customerio-ios/compare/2.12.3...2.12.4) (2024-03-13)


### Bug Fixes

* call completionHandler if push handler does not implement optional function ([9996872](https://github.com/customerio/customerio-ios/commit/9996872e774a0c0c2135a0e02a398c07ab2397f8))
* forward push received app in foreground events to 3rd party callbacks ([bd55e2b](https://github.com/customerio/customerio-ios/commit/bd55e2b9b2aa349d7f78c1e76d22dfa1463e35ac))
* forward push response events to 3rd party callback functions, for CIO push ([121b157](https://github.com/customerio/customerio-ios/commit/121b157457708a6ac9f971a367f85d37a1684bde))
* open deep link from main thread as required by UIKit ([7d7867f](https://github.com/customerio/customerio-ios/commit/7d7867fa0265169daa4e62bd016dbfb3f1764d65))

## [2.12.3](https://github.com/customerio/customerio-ios/compare/2.12.2...2.12.3) (2024-03-05)


### Bug Fixes

* expo users reported app crash on didFailToRegisterForRemoteNotificationsWithError ([#575](https://github.com/customerio/customerio-ios/issues/575)) ([ac70292](https://github.com/customerio/customerio-ios/commit/ac702920fc205354715a99985eb5469f5a3d99da))

## [2.12.2](https://github.com/customerio/customerio-ios/compare/2.12.1...2.12.2) (2024-02-23)


### Bug Fixes

* rich push image downloading path conflict when its already downloaded ([#561](https://github.com/customerio/customerio-ios/issues/561)) ([67cbfd6](https://github.com/customerio/customerio-ios/commit/67cbfd6b7aeb46dae8700f4bfb94817e06ad002e))

## [2.12.1](https://github.com/customerio/customerio-ios/compare/2.12.0...2.12.1) (2024-02-15)


### Bug Fixes

* fixes an issue with multiple timers being scheduled ([#529](https://github.com/customerio/customerio-ios/issues/529)) ([ec383f1](https://github.com/customerio/customerio-ios/commit/ec383f1f92d0ecf819e90a87879c9ca870e0017d))

## [2.12.0](https://github.com/customerio/customerio-ios/compare/2.11.1...2.12.0) (2024-02-15)


### Features

* use new header to set polling interval ([#519](https://github.com/customerio/customerio-ios/issues/519)) ([05a1ebd](https://github.com/customerio/customerio-ios/commit/05a1ebd475b965974b9aae60895cdaf8ac11e113))

## [2.11.1](https://github.com/customerio/customerio-ios/compare/2.11.0...2.11.1) (2024-02-14)


### Bug Fixes

* enable logging for gist ([#524](https://github.com/customerio/customerio-ios/issues/524)) ([c786897](https://github.com/customerio/customerio-ios/commit/c786897bf9ce1ba15b0c2a1c23730346f9b1e70d))

## [2.11.0](https://github.com/customerio/customerio-ios/compare/2.10.2...2.11.0) (2024-02-12)


### Features

* automatic push click handling ([#403](https://github.com/customerio/customerio-ios/issues/403)) ([47e94c4](https://github.com/customerio/customerio-ios/commit/47e94c47b562380afbe1e727c90c9a51cdb9e02b))

## [2.10.2](https://github.com/customerio/customerio-ios/compare/2.10.1...2.10.2) (2024-01-18)


### Bug Fixes

* ensure messages are only shown once ([#468](https://github.com/customerio/customerio-ios/issues/468)) ([5cc6625](https://github.com/customerio/customerio-ios/commit/5cc66250347a2202297287b989cf1993a8c4248f))

## [2.10.1](https://github.com/customerio/customerio-ios/compare/2.10.0...2.10.1) (2023-11-22)


### Bug Fixes

* cocoapods APN customers app not compiling ([#414](https://github.com/customerio/customerio-ios/issues/414)) ([e7aaa23](https://github.com/customerio/customerio-ios/commit/e7aaa23320bde6fff8aa35a1def9c6ba05602c46))

## [2.10.0](https://github.com/customerio/customerio-ios/compare/2.9.2...2.10.0) (2023-11-08)


### Features

* auto fetch device token and auto register device (apns) ([#391](https://github.com/customerio/customerio-ios/issues/391)) ([2fce84d](https://github.com/customerio/customerio-ios/commit/2fce84d0fc7801ddefcd1085b9a17b0859165d3b))

## [2.9.2](https://github.com/customerio/customerio-ios/compare/2.9.1...2.9.2) (2023-11-07)


### Bug Fixes

* memory exception during SDK initialization async tasks ([#399](https://github.com/customerio/customerio-ios/issues/399)) ([3404523](https://github.com/customerio/customerio-ios/commit/3404523677bcf4a184b50ba88390596a3615bb6e))

## [2.9.1](https://github.com/customerio/customerio-ios/compare/2.9.0...2.9.1) (2023-11-07)


### Bug Fixes

* add priority field to message and sorting by priority within local store ([#401](https://github.com/customerio/customerio-ios/issues/401)) ([8315118](https://github.com/customerio/customerio-ios/commit/83151189b7fa6829bf4eca47431e8aeba2c943fd))

## [2.9.0](https://github.com/customerio/customerio-ios/compare/2.8.5...2.9.0) (2023-10-31)


### Features

* get currently registered device token ([#398](https://github.com/customerio/customerio-ios/issues/398)) ([cdedab0](https://github.com/customerio/customerio-ios/commit/cdedab0fa9a9894789f4807fc90e7b7119ff9ae9))

## [2.8.5](https://github.com/customerio/customerio-ios/compare/2.8.4...2.8.5) (2023-10-27)


### Bug Fixes

* when queue cannot find task, expect queue runs next task ([#397](https://github.com/customerio/customerio-ios/issues/397)) ([01ea7a6](https://github.com/customerio/customerio-ios/commit/01ea7a62981de1df13b3eec44d8c6433b77c5653))

## [2.8.4](https://github.com/customerio/customerio-ios/compare/2.8.3...2.8.4) (2023-10-18)


### Bug Fixes

* in-app positioning and persistence ([#393](https://github.com/customerio/customerio-ios/issues/393)) ([b5a2f18](https://github.com/customerio/customerio-ios/commit/b5a2f18688e2d6d139f25016ecd0215e4da259c6))

## [2.8.3](https://github.com/customerio/customerio-ios/compare/2.8.2...2.8.3) (2023-10-11)


### Bug Fixes

* prevent registering device with empty identifier existing BQ tasks ([#392](https://github.com/customerio/customerio-ios/issues/392)) ([867619f](https://github.com/customerio/customerio-ios/commit/867619f4885e0c2e438b55826557c3fa5649b035))

## [2.8.2](https://github.com/customerio/customerio-ios/compare/2.8.1...2.8.2) (2023-09-07)


### Bug Fixes

* reduce memory and cpu usage while running background queue ([#379](https://github.com/customerio/customerio-ios/issues/379)) ([87a7eed](https://github.com/customerio/customerio-ios/commit/87a7eed5dc8e101a0d1c3f0b6e83d8b7d637cfcb))

## [2.8.1](https://github.com/customerio/customerio-ios/compare/2.8.0...2.8.1) (2023-08-31)


### Bug Fixes

* added url path encoding ([#376](https://github.com/customerio/customerio-ios/issues/376)) ([fbfa384](https://github.com/customerio/customerio-ios/commit/fbfa384428fdcf3ea69d623e9728a76c4d5d0416))

## [2.8.0](https://github.com/customerio/customerio-ios/compare/2.7.8...2.8.0) (2023-08-31)


### Features

* filter automatic screenview tracking events ([#367](https://github.com/customerio/customerio-ios/issues/367)) ([1a535f9](https://github.com/customerio/customerio-ios/commit/1a535f96761fbeb1a31a7d0820cab77ec4e12c5f))

## [2.7.8](https://github.com/customerio/customerio-ios/compare/2.7.7...2.7.8) (2023-08-14)


### Bug Fixes

* cache queue inventory for lower CPU usage while running queue ([#368](https://github.com/customerio/customerio-ios/issues/368)) ([fdcb24c](https://github.com/customerio/customerio-ios/commit/fdcb24c4f68ca027458036920b09961e819af644))

## [2.7.7](https://github.com/customerio/customerio-ios/compare/2.7.6...2.7.7) (2023-07-26)


### Bug Fixes

* support json array in attributes ([#358](https://github.com/customerio/customerio-ios/issues/358)) ([a634358](https://github.com/customerio/customerio-ios/commit/a63435833b57f2a1405d018f158c1e945bf6c73d))

## [2.7.6](https://github.com/customerio/customerio-ios/compare/2.7.5...2.7.6) (2023-07-21)


### Bug Fixes

* apps initializing sdk multiple times in short amount of time may make SDK ignore requests ([#360](https://github.com/customerio/customerio-ios/issues/360)) ([09829e0](https://github.com/customerio/customerio-ios/commit/09829e0c55b3637d82059087bf72b1f1d14b0e59))

## [2.7.5](https://github.com/customerio/customerio-ios/compare/2.7.4...2.7.5) (2023-07-20)


### Bug Fixes

* deinit cleanup repo bad memory access ([#356](https://github.com/customerio/customerio-ios/issues/356)) ([0483fb0](https://github.com/customerio/customerio-ios/commit/0483fb04e02228bfe1dd1ff88e9e51e688b477fd))

## [2.7.4](https://github.com/customerio/customerio-ios/compare/2.7.3...2.7.4) (2023-07-17)


### Bug Fixes

* save device token in SDK even if no profile identified ([#354](https://github.com/customerio/customerio-ios/issues/354)) ([a49f72c](https://github.com/customerio/customerio-ios/commit/a49f72ce94549d4e9d754891e3b6f6b309f46e8a))

## [2.7.3](https://github.com/customerio/customerio-ios/compare/2.7.2...2.7.3) (2023-07-17)


### Bug Fixes

* prevent api calls when identifier is empty ([#353](https://github.com/customerio/customerio-ios/issues/353)) ([10b5db7](https://github.com/customerio/customerio-ios/commit/10b5db739444074847fb6e58e6554411e0a5fa74))

## [2.7.2](https://github.com/customerio/customerio-ios/compare/2.7.1...2.7.2) (2023-07-12)


### Bug Fixes

* gist migration to CIO ([#338](https://github.com/customerio/customerio-ios/issues/338)) ([#351](https://github.com/customerio/customerio-ios/issues/351)) ([5520a7c](https://github.com/customerio/customerio-ios/commit/5520a7ceb4d35170b4bf2d2493ceb9576ea8d3cf))

## [2.7.1](https://github.com/customerio/customerio-ios/compare/2.7.0...2.7.1) (2023-07-04)


### Bug Fixes

* bad memory access crash ([#342](https://github.com/customerio/customerio-ios/issues/342)) ([b83e6bd](https://github.com/customerio/customerio-ios/commit/b83e6bda1a0746eab65bb3d07887c3fcbcb67712))

## [2.7.0](https://github.com/customerio/customerio-ios/compare/2.6.1...2.7.0) (2023-06-21)


### Features

* include FCM SDK as a dependency to make FCM push setup easier ([#333](https://github.com/customerio/customerio-ios/issues/333)) ([233fc22](https://github.com/customerio/customerio-ios/commit/233fc228f768fb9e1a98dffd2b5c9d49d34c9cc2))

### [2.6.1](https://github.com/customerio/customerio-ios/compare/2.6.0...2.6.1) (2023-05-26)


### Bug Fixes

* internal module Common clashing with other Common modules in customers app ([#328](https://github.com/customerio/customerio-ios/issues/328)) ([817dd56](https://github.com/customerio/customerio-ios/commit/817dd5692c412e91b1edbac9af64c0f4844a4cb4))

## [2.6.0](https://github.com/customerio/customerio-ios/compare/2.5.3...2.6.0) (2023-05-26)


### Features

* in-app dismiss message ([#320](https://github.com/customerio/customerio-ios/issues/320)) ([e067001](https://github.com/customerio/customerio-ios/commit/e067001628423a2dc4d9a5c1836a9d985cf60150))

### [2.5.3](https://github.com/customerio/customerio-ios/compare/2.5.2...2.5.3) (2023-05-26)


### Bug Fixes

* in-app universal link redirection support ([#329](https://github.com/customerio/customerio-ios/issues/329)) ([51470e8](https://github.com/customerio/customerio-ios/commit/51470e80270092da1948f04a388aedaf0f2fcf35))

### [2.5.2](https://github.com/customerio/customerio-ios/compare/2.5.1...2.5.2) (2023-05-19)


### Bug Fixes

* exact version for gist ([#321](https://github.com/customerio/customerio-ios/issues/321)) ([4b75cc5](https://github.com/customerio/customerio-ios/commit/4b75cc53e8f15a5496df17e825e12b4f44c3efef))

### [2.5.2](https://github.com/customerio/customerio-ios/compare/2.5.1...2.5.2) (2023-05-19)


### Bug Fixes

* exact version for gist ([#321](https://github.com/customerio/customerio-ios/issues/321)) ([4b75cc5](https://github.com/customerio/customerio-ios/commit/4b75cc53e8f15a5496df17e825e12b4f44c3efef))

### [2.5.1](https://github.com/customerio/customerio-ios/compare/2.5.0...2.5.1) (2023-05-12)


### Bug Fixes

* sdk wrappers not having device token registered because of application lifecycle ([#285](https://github.com/customerio/customerio-ios/issues/285)) ([da7fc51](https://github.com/customerio/customerio-ios/commit/da7fc512e9308af208de8dea5aeaf95839a52fc1))

## [2.5.0](https://github.com/customerio/customerio-ios/compare/2.4.1...2.5.0) (2023-04-27)


### Features

* expose current SDK config options for reference ([#298](https://github.com/customerio/customerio-ios/issues/298)) ([6ac739b](https://github.com/customerio/customerio-ios/commit/6ac739b1550636db10230d8b2c10783f46626250))

### [2.4.1](https://github.com/customerio/customerio-ios/compare/2.4.0...2.4.1) (2023-04-27)


### Bug Fixes

* auto update gist in CocoaPods ([#303](https://github.com/customerio/customerio-ios/issues/303)) ([6096d17](https://github.com/customerio/customerio-ios/commit/6096d176cdc52e7e8a949960bfb9c4aa1541c8fd))

## [2.4.0](https://github.com/customerio/customerio-ios/compare/2.3.0...2.4.0) (2023-04-27)


### Features

* get the version of the SDK ([#299](https://github.com/customerio/customerio-ios/issues/299)) ([38a6b00](https://github.com/customerio/customerio-ios/commit/38a6b0061f0f5b317f592ec885f8746c65ab8ba5))

## [2.3.0](https://github.com/customerio/customerio-ios/compare/2.2.0...2.3.0) (2023-04-19)


### Features

* in app click tracking ([#284](https://github.com/customerio/customerio-ios/issues/284)) ([4ed8edb](https://github.com/customerio/customerio-ios/commit/4ed8edbd0f9e7a7aa6a708e525c6081e93658e98))

## [2.2.0](https://github.com/customerio/customerio-ios/compare/2.1.2...2.2.0) (2023-04-18)


### Features

* ui for new sample app with apns ([#282](https://github.com/customerio/customerio-ios/issues/282)) ([06e4a6b](https://github.com/customerio/customerio-ios/commit/06e4a6b71554610c7e7d3b95f62d129d934414be))

### [2.1.2](https://github.com/customerio/customerio-ios/compare/2.1.1...2.1.2) (2023-03-10)


### Bug Fixes

* delete tasks that returns http 400 ([#276](https://github.com/customerio/customerio-ios/issues/276)) ([aabfe9e](https://github.com/customerio/customerio-ios/commit/aabfe9ec02ec5b40326c60e973cdfa5f9338f85f))

### [2.1.1](https://github.com/customerio/customerio-ios/compare/2.1.0...2.1.1) (2023-03-08)


### Bug Fixes

* cocoapods app extension targets able to compile ([#277](https://github.com/customerio/customerio-ios/issues/277)) ([8dbca8f](https://github.com/customerio/customerio-ios/commit/8dbca8fab912913b5b26652098d5c1958dbdb4fd))

## [2.1.0](https://github.com/customerio/customerio-ios/compare/2.0.6...2.1.0) (2023-02-22)


### Features

* add in-app event listener ([#211](https://github.com/customerio/customerio-ios/issues/211)) ([737d43b](https://github.com/customerio/customerio-ios/commit/737d43b262cb467d6fb0dfc160d558ce3de09bf7))
* in-app feature no longer requires orgId ([#252](https://github.com/customerio/customerio-ios/issues/252)) ([acd12da](https://github.com/customerio/customerio-ios/commit/acd12dab64e119546379f52552f2434843252682))


### Bug Fixes

* access modifier for metric ([#263](https://github.com/customerio/customerio-ios/issues/263)) ([e641982](https://github.com/customerio/customerio-ios/commit/e641982c86e5e4347977f0c0af2615d4541ff0e5))
* added reusable code for wrapper SDKs ([#247](https://github.com/customerio/customerio-ios/issues/247)) ([36adf15](https://github.com/customerio/customerio-ios/commit/36adf158748b7dc439812807fd4d27a287a82e1a))
* in-app missing event ([#259](https://github.com/customerio/customerio-ios/issues/259)) ([43b3e97](https://github.com/customerio/customerio-ios/commit/43b3e9706b152fe2dead882336a3f416ba400b73))
* modify in-app event listener action parameters to new name ([#255](https://github.com/customerio/customerio-ios/issues/255)) ([b46528a](https://github.com/customerio/customerio-ios/commit/b46528a0cd6cda4f8428eef0001032a79338e1cf))
* region visibility modifier to be used by wrappers ([#260](https://github.com/customerio/customerio-ios/issues/260)) ([f0edfbc](https://github.com/customerio/customerio-ios/commit/f0edfbc52a4694b2cee29a431d8c0943f819815b))
* update the gist version in podspec ([#256](https://github.com/customerio/customerio-ios/issues/256)) ([5451488](https://github.com/customerio/customerio-ios/commit/545148820187c04938e717fce4e166cd77a78f92))

### [2.0.6](https://github.com/customerio/customerio-ios/compare/2.0.5...2.0.6) (2023-02-15)


### Bug Fixes

* universal links deep links open host app ([#268](https://github.com/customerio/customerio-ios/issues/268)) ([29c95b5](https://github.com/customerio/customerio-ios/commit/29c95b5b9810f6cdec22a15df643f8d1a9fb7d58))

### [2.0.5](https://github.com/customerio/customerio-ios/compare/2.0.4...2.0.5) (2023-02-10)


### Bug Fixes

* universal links when touch a push notification open host app ([#265](https://github.com/customerio/customerio-ios/issues/265)) ([7dcaf73](https://github.com/customerio/customerio-ios/commit/7dcaf736912e23cbc6dced0206c4a4f53c6e298d))


## [2.1.0-beta.2](https://github.com/customerio/customerio-ios/compare/2.1.0-beta.1...2.1.0-beta.2) (2023-02-09)


### Bug Fixes

* access modifier for metric ([#263](https://github.com/customerio/customerio-ios/issues/263)) ([e641982](https://github.com/customerio/customerio-ios/commit/e641982c86e5e4347977f0c0af2615d4541ff0e5))

## [2.1.0-beta.1](https://github.com/customerio/customerio-ios/compare/2.0.4...2.1.0-beta.1) (2023-02-07)


### Features

* add in-app event listener ([#211](https://github.com/customerio/customerio-ios/issues/211)) ([737d43b](https://github.com/customerio/customerio-ios/commit/737d43b262cb467d6fb0dfc160d558ce3de09bf7))
* in-app feature no longer requires orgId ([#252](https://github.com/customerio/customerio-ios/issues/252)) ([acd12da](https://github.com/customerio/customerio-ios/commit/acd12dab64e119546379f52552f2434843252682))


### Bug Fixes

* added reusable code for wrapper SDKs ([#247](https://github.com/customerio/customerio-ios/issues/247)) ([36adf15](https://github.com/customerio/customerio-ios/commit/36adf158748b7dc439812807fd4d27a287a82e1a))
* in-app missing event ([#259](https://github.com/customerio/customerio-ios/issues/259)) ([43b3e97](https://github.com/customerio/customerio-ios/commit/43b3e9706b152fe2dead882336a3f416ba400b73))
* modify in-app event listener action parameters to new name ([#255](https://github.com/customerio/customerio-ios/issues/255)) ([b46528a](https://github.com/customerio/customerio-ios/commit/b46528a0cd6cda4f8428eef0001032a79338e1cf))
* region visibility modifier to be used by wrappers ([#260](https://github.com/customerio/customerio-ios/issues/260)) ([f0edfbc](https://github.com/customerio/customerio-ios/commit/f0edfbc52a4694b2cee29a431d8c0943f819815b))
* update the gist version in podspec ([#256](https://github.com/customerio/customerio-ios/issues/256)) ([5451488](https://github.com/customerio/customerio-ios/commit/545148820187c04938e717fce4e166cd77a78f92))

### [2.0.4](https://github.com/customerio/customerio-ios/compare/2.0.3...2.0.4) (2023-01-17)


### Bug Fixes

* async running BQ operations in loop ([#250](https://github.com/customerio/customerio-ios/issues/250)) ([f0a3d9c](https://github.com/customerio/customerio-ios/commit/f0a3d9cf6c85d6efa619d748db16f4e04b596e9f))

### [2.0.3](https://github.com/customerio/customerio-ios/compare/2.0.2...2.0.3) (2023-01-11)


### Bug Fixes

* revert 2.0.2 as it was found unstable ([#249](https://github.com/customerio/customerio-ios/issues/249)) ([51b5831](https://github.com/customerio/customerio-ios/commit/51b58314705eaa336e2eeb3579b3ca7df0cfcaab))

### [2.0.2](https://github.com/customerio/customerio-ios/compare/2.0.1...2.0.2) (2023-01-06)


### Bug Fixes

* prevent stackoverflow while executing background queue with lots of tasks in it ([#245](https://github.com/customerio/customerio-ios/issues/245)) ([ef0c428](https://github.com/customerio/customerio-ios/commit/ef0c4285bbe1a908e9695258f84cde26b62eeb80))

### [2.0.1](https://github.com/customerio/customerio-ios/compare/2.0.0...2.0.1) (2022-12-22)


### Bug Fixes

* download rich push images from CDN ([#237](https://github.com/customerio/customerio-ios/issues/237)) ([b30cf02](https://github.com/customerio/customerio-ios/commit/b30cf02f2a27a210fe07e8bea61dc618c5c57b2d))

## [2.0.0](https://github.com/customerio/customerio-ios/compare/1.2.7...2.0.0) (2022-12-13)


### ⚠ BREAKING CHANGES

* make delivered push metric more reliable
* remove FCM dependency from cocoapods (#210)
* singleton API only way to use SDK now (#209)

### Bug Fixes

* add sdkwrapperconfig to rich push SDK config ([#226](https://github.com/customerio/customerio-ios/issues/226)) ([e43b4cf](https://github.com/customerio/customerio-ios/commit/e43b4cfe30c38e118b1c622675bab48c41072d30))
* do not modify custom attributes casing ([#234](https://github.com/customerio/customerio-ios/issues/234)) ([8160fdf](https://github.com/customerio/customerio-ios/commit/8160fdfb07f29a3e450cb8a5481b3ca75622cdce))
* fix compile time errors notification service extensions ([#214](https://github.com/customerio/customerio-ios/issues/214)) ([bd5911b](https://github.com/customerio/customerio-ios/commit/bd5911b1401e26112a900c6a0c6f132c3ab2c27a))
* make delivered push metric more reliable ([0478e52](https://github.com/customerio/customerio-ios/commit/0478e5273017867ecff194905d130cbf32d588ac))
* sdk not able to compile in ios app ([#225](https://github.com/customerio/customerio-ios/issues/225)) ([e4d1b3f](https://github.com/customerio/customerio-ios/commit/e4d1b3f2b4bda91862151947e480b0644d5cc704))


### Code Refactoring

* remove FCM dependency from cocoapods ([#210](https://github.com/customerio/customerio-ios/issues/210)) ([3547076](https://github.com/customerio/customerio-ios/commit/3547076a3694c211f1b11b2a61db7d6debe05a6b))
* singleton API only way to use SDK now ([#209](https://github.com/customerio/customerio-ios/issues/209)) ([72b7477](https://github.com/customerio/customerio-ios/commit/72b7477b16c490b9839fd48f51487e657440a75c))

## [2.0.0-beta.1](https://github.com/customerio/customerio-ios/compare/1.2.7...2.0.0-beta.1) (2022-12-09)


### ⚠ BREAKING CHANGES

* make delivered push metric more reliable
* remove FCM dependency from cocoapods (#210)
* singleton API only way to use SDK now (#209)

### Bug Fixes

* add sdkwrapperconfig to rich push SDK config ([#226](https://github.com/customerio/customerio-ios/issues/226)) ([e43b4cf](https://github.com/customerio/customerio-ios/commit/e43b4cfe30c38e118b1c622675bab48c41072d30))
* do not modify custom attributes casing ([#234](https://github.com/customerio/customerio-ios/issues/234)) ([8160fdf](https://github.com/customerio/customerio-ios/commit/8160fdfb07f29a3e450cb8a5481b3ca75622cdce))
* fix compile time errors notification service extensions ([#214](https://github.com/customerio/customerio-ios/issues/214)) ([bd5911b](https://github.com/customerio/customerio-ios/commit/bd5911b1401e26112a900c6a0c6f132c3ab2c27a))
* make delivered push metric more reliable ([0478e52](https://github.com/customerio/customerio-ios/commit/0478e5273017867ecff194905d130cbf32d588ac))
* sdk not able to compile in ios app ([#225](https://github.com/customerio/customerio-ios/issues/225)) ([e4d1b3f](https://github.com/customerio/customerio-ios/commit/e4d1b3f2b4bda91862151947e480b0644d5cc704))


### Code Refactoring

* remove FCM dependency from cocoapods ([#210](https://github.com/customerio/customerio-ios/issues/210)) ([3547076](https://github.com/customerio/customerio-ios/commit/3547076a3694c211f1b11b2a61db7d6debe05a6b))
* singleton API only way to use SDK now ([#209](https://github.com/customerio/customerio-ios/issues/209)) ([72b7477](https://github.com/customerio/customerio-ios/commit/72b7477b16c490b9839fd48f51487e657440a75c))

### [1.2.7](https://github.com/customerio/customerio-ios/compare/1.2.6...1.2.7) (2022-12-06)


### Bug Fixes

* push images and processing simple push ([#230](https://github.com/customerio/customerio-ios/issues/230)) ([f109f04](https://github.com/customerio/customerio-ios/commit/f109f04d04e2b87ef75707a15818050c7c84b45a))


## [2.0.0-alpha.2](https://github.com/customerio/customerio-ios/compare/2.0.0-alpha.1...2.0.0-alpha.2) (2022-12-02)


### Bug Fixes

* sdk not able to compile in ios app ([#225](https://github.com/customerio/customerio-ios/issues/225)) ([e4d1b3f](https://github.com/customerio/customerio-ios/commit/e4d1b3f2b4bda91862151947e480b0644d5cc704))

## [2.0.0-alpha.1](https://github.com/customerio/customerio-ios/compare/1.2.6...2.0.0-alpha.1) (2022-11-30)


### ⚠ BREAKING CHANGES

* make delivered push metric more reliable
* remove FCM dependency from cocoapods (#210)
* singleton API only way to use SDK now (#209)

### Bug Fixes

* fix compile time errors notification service extensions ([#214](https://github.com/customerio/customerio-ios/issues/214)) ([bd5911b](https://github.com/customerio/customerio-ios/commit/bd5911b1401e26112a900c6a0c6f132c3ab2c27a))
* make delivered push metric more reliable ([0478e52](https://github.com/customerio/customerio-ios/commit/0478e5273017867ecff194905d130cbf32d588ac))


### Code Refactoring

* remove FCM dependency from cocoapods ([#210](https://github.com/customerio/customerio-ios/issues/210)) ([3547076](https://github.com/customerio/customerio-ios/commit/3547076a3694c211f1b11b2a61db7d6debe05a6b))
* singleton API only way to use SDK now ([#209](https://github.com/customerio/customerio-ios/issues/209)) ([72b7477](https://github.com/customerio/customerio-ios/commit/72b7477b16c490b9839fd48f51487e657440a75c))

### [1.2.6](https://github.com/customerio/customerio-ios/compare/1.2.5...1.2.6) (2022-11-17)


### Bug Fixes

* device attributes shows sdk version instead of wrapper version ([e2462b9](https://github.com/customerio/customerio-ios/commit/e2462b9408fdaba2b690e3d1209aa17680457d92))

### [1.2.5](https://github.com/customerio/customerio-ios/compare/1.2.4...1.2.5) (2022-11-14)


### Bug Fixes

* fix compile time errors notification service extensions ([#216](https://github.com/customerio/customerio-ios/issues/216)) ([6e8484a](https://github.com/customerio/customerio-ios/commit/6e8484af6fc72c0e77cfd3d60bbb3fe808d067a8))

### [1.2.4](https://github.com/customerio/customerio-ios/compare/1.2.3...1.2.4) (2022-11-11)


### Bug Fixes

* updated gist version in podspec ([ab231b1](https://github.com/customerio/customerio-ios/commit/ab231b169208fb869fb1083869ee4c0cb854728b))

### [1.2.3](https://github.com/customerio/customerio-ios/compare/1.2.2...1.2.3) (2022-11-10)


### Bug Fixes

* install in-app bug fix via gist 2.2.1 ([38d64fd](https://github.com/customerio/customerio-ios/commit/38d64fd69ce5947a097c5cb3d249d40f74149ff0))

### [1.2.2](https://github.com/customerio/customerio-ios/compare/1.2.1...1.2.2) (2022-10-31)


### Bug Fixes

* updating gist dependency version ([0b8569c](https://github.com/customerio/customerio-ios/commit/0b8569ce0d11feb35e62be30d2788077f94f6016))

### [1.2.1](https://github.com/customerio/customerio-ios/compare/1.2.0...1.2.1) (2022-10-25)


### Bug Fixes

* added expo and flutter values in source enum ([274aa1c](https://github.com/customerio/customerio-ios/commit/274aa1ca6911636e285a8a3a509a891434d16614))

## [1.2.0](https://github.com/customerio/customerio-ios/compare/1.1.1...1.2.0) (2022-10-17)


### Features

* allow option to handle deep link yourself ([#177](https://github.com/customerio/customerio-ios/issues/177)) ([b8167ea](https://github.com/customerio/customerio-ios/commit/b8167ea6c34f5f863b597ee7e365377ff5c33dea))
* delete expired queue tasks ([dc22280](https://github.com/customerio/customerio-ios/commit/dc22280afd3c7a9e721e7e1105954f9656cbc7ea))
* in-app into develop to promote to alpha ([2b2712c](https://github.com/customerio/customerio-ios/commit/2b2712c09be4baf7dabd27af5af00d8a5e2d859d))
* sdk wrappers modify user-agent ([5c127e5](https://github.com/customerio/customerio-ios/commit/5c127e5f32a16e568f4fd969094223130de42e36))


### Bug Fixes

* cocoapods compiling of SDK ([a20e583](https://github.com/customerio/customerio-ios/commit/a20e58342bf5175cd42934cb778cedd1402dcb0f))
* compile sdk without xcode error app extensions ([#185](https://github.com/customerio/customerio-ios/issues/185)) ([5fc0fd5](https://github.com/customerio/customerio-ios/commit/5fc0fd5809ac6be4002605bb28a7649b664272f1))
* consolidate all apple platforms under ios ([423f050](https://github.com/customerio/customerio-ios/commit/423f05037fcfbfc7035e8317a52865b64601f8b4))
* deprecating creating own instances ([#202](https://github.com/customerio/customerio-ios/issues/202)) ([18859e6](https://github.com/customerio/customerio-ios/commit/18859e6c4b78365610b92f61eb12b3923c858941))
* image not shown in rich push notification ([9fb8490](https://github.com/customerio/customerio-ios/commit/9fb8490ae7bc068dd8ab11348b5cf1290da5b79e))
* improve reliability of screen view tracking ([60e9289](https://github.com/customerio/customerio-ios/commit/60e9289930485d3394911490bf6f05c7d1af521c))
* make sdkwrapperconfig accessible ([#188](https://github.com/customerio/customerio-ios/issues/188)) ([f996a68](https://github.com/customerio/customerio-ios/commit/f996a682dd1eedfc4f37bbd82644541423f4b8d6))
* queue attempts to run all tasks on each run ([80f90e9](https://github.com/customerio/customerio-ios/commit/80f90e97e9f9c76e7d235b2065c799c396414236))
* restricting create own instance ([085735c](https://github.com/customerio/customerio-ios/commit/085735ca08eb21b012f586ea6008d7e732a4e66f))
* some classes not found in tracking module ([45f178e](https://github.com/customerio/customerio-ios/commit/45f178ecd670514864194611506d652a5e8cd4b9))
* updating gist dependency version ([23c432e](https://github.com/customerio/customerio-ios/commit/23c432e520176aca1b1bdd39d25dffa8d4b7aa90))

## [1.2.0-beta.4](https://github.com/customerio/customerio-ios/compare/1.2.0-beta.3...1.2.0-beta.4) (2022-10-13)


### Bug Fixes

* restricting create own instance ([085735c](https://github.com/customerio/customerio-ios/commit/085735ca08eb21b012f586ea6008d7e732a4e66f))

## [1.2.0-beta.3](https://github.com/customerio/customerio-ios/compare/1.2.0-beta.2...1.2.0-beta.3) (2022-10-07)


### Bug Fixes

* deprecating creating own instances ([#202](https://github.com/customerio/customerio-ios/issues/202)) ([18859e6](https://github.com/customerio/customerio-ios/commit/18859e6c4b78365610b92f61eb12b3923c858941))

## [1.2.0-beta.2](https://github.com/customerio/customerio-ios/compare/1.2.0-beta.1...1.2.0-beta.2) (2022-10-04)


### Bug Fixes

* updating gist dependency version ([23c432e](https://github.com/customerio/customerio-ios/commit/23c432e520176aca1b1bdd39d25dffa8d4b7aa90))

## [1.2.0-beta.1](https://github.com/customerio/customerio-ios/compare/1.1.1...1.2.0-beta.1) (2022-09-08)


### Features

* allow option to handle deep link yourself ([#177](https://github.com/customerio/customerio-ios/issues/177)) ([b8167ea](https://github.com/customerio/customerio-ios/commit/b8167ea6c34f5f863b597ee7e365377ff5c33dea))
* delete expired queue tasks ([dc22280](https://github.com/customerio/customerio-ios/commit/dc22280afd3c7a9e721e7e1105954f9656cbc7ea))
* in-app into develop to promote to alpha ([2b2712c](https://github.com/customerio/customerio-ios/commit/2b2712c09be4baf7dabd27af5af00d8a5e2d859d))
* sdk wrappers modify user-agent ([5c127e5](https://github.com/customerio/customerio-ios/commit/5c127e5f32a16e568f4fd969094223130de42e36))


### Bug Fixes

* cocoapods compiling of SDK ([a20e583](https://github.com/customerio/customerio-ios/commit/a20e58342bf5175cd42934cb778cedd1402dcb0f))
* compile sdk without xcode error app extensions ([#185](https://github.com/customerio/customerio-ios/issues/185)) ([5fc0fd5](https://github.com/customerio/customerio-ios/commit/5fc0fd5809ac6be4002605bb28a7649b664272f1))
* consolidate all apple platforms under ios ([423f050](https://github.com/customerio/customerio-ios/commit/423f05037fcfbfc7035e8317a52865b64601f8b4))
* image not shown in rich push notification ([9fb8490](https://github.com/customerio/customerio-ios/commit/9fb8490ae7bc068dd8ab11348b5cf1290da5b79e))
* improve reliability of screen view tracking ([60e9289](https://github.com/customerio/customerio-ios/commit/60e9289930485d3394911490bf6f05c7d1af521c))
* make sdkwrapperconfig accessible ([#188](https://github.com/customerio/customerio-ios/issues/188)) ([f996a68](https://github.com/customerio/customerio-ios/commit/f996a682dd1eedfc4f37bbd82644541423f4b8d6))
* queue attempts to run all tasks on each run ([80f90e9](https://github.com/customerio/customerio-ios/commit/80f90e97e9f9c76e7d235b2065c799c396414236))
* some classes not found in tracking module ([45f178e](https://github.com/customerio/customerio-ios/commit/45f178ecd670514864194611506d652a5e8cd4b9))

## [1.2.0-alpha.4](https://github.com/customerio/customerio-ios/compare/1.2.0-alpha.3...1.2.0-alpha.4) (2022-09-01)


### Bug Fixes

* consolidate all apple platforms under ios ([423f050](https://github.com/customerio/customerio-ios/commit/423f05037fcfbfc7035e8317a52865b64601f8b4))
* image not shown in rich push notification ([9fb8490](https://github.com/customerio/customerio-ios/commit/9fb8490ae7bc068dd8ab11348b5cf1290da5b79e))

## [1.2.0-alpha.3](https://github.com/customerio/customerio-ios/compare/1.2.0-alpha.2...1.2.0-alpha.3) (2022-08-05)


### Features

* in-app into develop to promote to alpha ([2b2712c](https://github.com/customerio/customerio-ios/commit/2b2712c09be4baf7dabd27af5af00d8a5e2d859d))


### Bug Fixes

* make sdkwrapperconfig accessible ([#188](https://github.com/customerio/customerio-ios/issues/188)) ([f996a68](https://github.com/customerio/customerio-ios/commit/f996a682dd1eedfc4f37bbd82644541423f4b8d6))

## [1.2.0-alpha.2](https://github.com/customerio/customerio-ios/compare/1.2.0-alpha.1...1.2.0-alpha.2) (2022-07-26)


### Features

* allow option to handle deep link yourself ([#177](https://github.com/customerio/customerio-ios/issues/177)) ([b8167ea](https://github.com/customerio/customerio-ios/commit/b8167ea6c34f5f863b597ee7e365377ff5c33dea))


### Bug Fixes

* cocoapods compiling of SDK ([a20e583](https://github.com/customerio/customerio-ios/commit/a20e58342bf5175cd42934cb778cedd1402dcb0f))
* compile sdk without xcode error app extensions ([#185](https://github.com/customerio/customerio-ios/issues/185)) ([5fc0fd5](https://github.com/customerio/customerio-ios/commit/5fc0fd5809ac6be4002605bb28a7649b664272f1))

## [1.2.0-alpha.1](https://github.com/customerio/customerio-ios/compare/1.1.1...1.2.0-alpha.1) (2022-07-25)


### Features

* delete expired queue tasks ([dc22280](https://github.com/customerio/customerio-ios/commit/dc22280afd3c7a9e721e7e1105954f9656cbc7ea))
* sdk wrappers modify user-agent ([5c127e5](https://github.com/customerio/customerio-ios/commit/5c127e5f32a16e568f4fd969094223130de42e36))


### Bug Fixes

* improve reliability of screen view tracking ([60e9289](https://github.com/customerio/customerio-ios/commit/60e9289930485d3394911490bf6f05c7d1af521c))
* queue attempts to run all tasks on each run ([80f90e9](https://github.com/customerio/customerio-ios/commit/80f90e97e9f9c76e7d235b2065c799c396414236))
* some classes not found in tracking module ([45f178e](https://github.com/customerio/customerio-ios/commit/45f178ecd670514864194611506d652a5e8cd4b9))

### [1.1.1](https://github.com/customerio/customerio-ios/compare/1.1.0...1.1.1) (2022-06-10)


### Bug Fixes

* send attributes in all caps to API ([9eea27b](https://github.com/customerio/customerio-ios/commit/9eea27b29e11b2fed75bfe584f0a98f923e393fc))

## [1.1.0](https://github.com/customerio/customerio-ios/compare/1.0.3...1.1.0) (2022-06-01)


### Features

* add device_manufacturer device attribute ([585aefb](https://github.com/customerio/customerio-ios/commit/585aefbad99a06ac54c8358ffac89d3a5beba857))
* adding support for device attributes and custom device attributes ([#143](https://github.com/customerio/customerio-ios/issues/143)) ([84ead00](https://github.com/customerio/customerio-ios/commit/84ead00911416b39a25a2318c6e9a084bde22c75))


### Bug Fixes

* add siteid to logs help with multi-workspace ([#130](https://github.com/customerio/customerio-ios/issues/130)) ([0ad3906](https://github.com/customerio/customerio-ios/commit/0ad39061e5add7f69e9617056a99669b00814df9))
* change property name from push_subscribed to push_enabled ([2f071ec](https://github.com/customerio/customerio-ios/commit/2f071ec2d48465731cfbb17c051d8f16a5cbb10c))
* locale uses preferred language ([4a5ecf1](https://github.com/customerio/customerio-ios/commit/4a5ecf149cf43d5b0df3b0f01ef24063c1f3a6c8))
* missing public sdk functions ([0ca0618](https://github.com/customerio/customerio-ios/commit/0ca06183f9c0094019e3e58d0963b5931909c348))
* remove platform from os_version attribute ([f735197](https://github.com/customerio/customerio-ios/commit/f7351973d1a0edf47952133fa6b62bfe06a3e5a1))
* use dashes instead of underscores device locale ([f85e858](https://github.com/customerio/customerio-ios/commit/f85e858d673fa24da324e0feecb4678c241c907e))

## [1.1.0-beta.1](https://github.com/customerio/customerio-ios/compare/1.0.3...1.1.0-beta.1) (2022-04-19)


### Features

* add device_manufacturer device attribute ([585aefb](https://github.com/customerio/customerio-ios/commit/585aefbad99a06ac54c8358ffac89d3a5beba857))
* adding support for device attributes and custom device attributes ([#143](https://github.com/customerio/customerio-ios/issues/143)) ([84ead00](https://github.com/customerio/customerio-ios/commit/84ead00911416b39a25a2318c6e9a084bde22c75))


### Bug Fixes

* add siteid to logs help with multi-workspace ([#130](https://github.com/customerio/customerio-ios/issues/130)) ([0ad3906](https://github.com/customerio/customerio-ios/commit/0ad39061e5add7f69e9617056a99669b00814df9))
* change property name from push_subscribed to push_enabled ([2f071ec](https://github.com/customerio/customerio-ios/commit/2f071ec2d48465731cfbb17c051d8f16a5cbb10c))
* locale uses preferred language ([4a5ecf1](https://github.com/customerio/customerio-ios/commit/4a5ecf149cf43d5b0df3b0f01ef24063c1f3a6c8))
* missing public sdk functions ([0ca0618](https://github.com/customerio/customerio-ios/commit/0ca06183f9c0094019e3e58d0963b5931909c348))
* remove platform from os_version attribute ([f735197](https://github.com/customerio/customerio-ios/commit/f7351973d1a0edf47952133fa6b62bfe06a3e5a1))
* use dashes instead of underscores device locale ([f85e858](https://github.com/customerio/customerio-ios/commit/f85e858d673fa24da324e0feecb4678c241c907e))

## [1.1.0-alpha.3](https://github.com/customerio/customerio-ios/compare/1.1.0-alpha.2...1.1.0-alpha.3) (2022-04-19)


### Features

* add device_manufacturer device attribute ([585aefb](https://github.com/customerio/customerio-ios/commit/585aefbad99a06ac54c8358ffac89d3a5beba857))


### Bug Fixes

* locale uses preferred language ([4a5ecf1](https://github.com/customerio/customerio-ios/commit/4a5ecf149cf43d5b0df3b0f01ef24063c1f3a6c8))

## [1.1.0-alpha.2](https://github.com/customerio/customerio-ios/compare/1.1.0-alpha.1...1.1.0-alpha.2) (2022-03-25)


### Bug Fixes

* remove platform from os_version attribute ([f735197](https://github.com/customerio/customerio-ios/commit/f7351973d1a0edf47952133fa6b62bfe06a3e5a1))
* use dashes instead of underscores device locale ([f85e858](https://github.com/customerio/customerio-ios/commit/f85e858d673fa24da324e0feecb4678c241c907e))

## [1.1.0-alpha.1](https://github.com/customerio/customerio-ios/compare/1.0.3...1.1.0-alpha.1) (2022-03-22)


### Features

* adding support for device attributes and custom device attributes ([#143](https://github.com/customerio/customerio-ios/issues/143)) ([84ead00](https://github.com/customerio/customerio-ios/commit/84ead00911416b39a25a2318c6e9a084bde22c75))


### Bug Fixes

* add siteid to logs help with multi-workspace ([#130](https://github.com/customerio/customerio-ios/issues/130)) ([0ad3906](https://github.com/customerio/customerio-ios/commit/0ad39061e5add7f69e9617056a99669b00814df9))
* change property name from push_subscribed to push_enabled ([2f071ec](https://github.com/customerio/customerio-ios/commit/2f071ec2d48465731cfbb17c051d8f16a5cbb10c))
* missing public sdk functions ([0ca0618](https://github.com/customerio/customerio-ios/commit/0ca06183f9c0094019e3e58d0963b5931909c348))

## [1.0.3](https://github.com/customerio/customerio-ios/compare/1.0.2...1.0.3) (2022-03-15)


### Bug Fixes

* delete device token from profile on logout ([#145](https://github.com/customerio/customerio-ios/issues/145)) ([d976c27](https://github.com/customerio/customerio-ios/commit/d976c27b3200f124260c3d006f825613cb308b12))

## [1.0.2](https://github.com/customerio/customerio-ios/compare/1.0.1...1.0.2) (2022-02-07)


### Bug Fixes

* create valid JSON request body when sending nil as track events data ([#140](https://github.com/customerio/customerio-ios/issues/140)) ([c5d1a50](https://github.com/customerio/customerio-ios/commit/c5d1a50b46422257d4cd770ff052d5d9e6daee38))

## [1.0.1](https://github.com/customerio/customerio-ios/compare/1.0.0...1.0.1) (2022-02-02)


### Bug Fixes

* data:null as HTTP request body ([#135](https://github.com/customerio/customerio-ios/issues/135)) ([04c5211](https://github.com/customerio/customerio-ios/commit/04c5211ac83592e7191d7313a61e37cea8be38fa))

# 1.0.0 (2022-01-19)


### Bug Fixes

* add createdAt timestamp to added queue tasks  ([#106](https://github.com/customerio/customerio-ios/issues/106)) ([46aab62](https://github.com/customerio/customerio-ios/commit/46aab6212093ef374df7952f5c335e166a26498e))
* automatic screenview tracking correct siteid ([#120](https://github.com/customerio/customerio-ios/issues/120)) ([abd3ea9](https://github.com/customerio/customerio-ios/commit/abd3ea9fdf3b68bd85aa88e4e89d972182c1a3d9))
* background queue timer scheduling and running ([#114](https://github.com/customerio/customerio-ios/issues/114)) ([6be8a74](https://github.com/customerio/customerio-ios/commit/6be8a7404c5bee1d201138b20dc1abd017254546))
* call callback on main thread APN tokens ([#40](https://github.com/customerio/customerio-ios/issues/40)) ([982ce9d](https://github.com/customerio/customerio-ios/commit/982ce9d9a8277d72d3fa49c66537a0a6f5b6401a))
* change hostname for CIO API ([#109](https://github.com/customerio/customerio-ios/issues/109)) ([90e9407](https://github.com/customerio/customerio-ios/commit/90e9407ceb0c1f6f59c7ad7c835ac556651f55ef))
* convert APN device token to string ([#39](https://github.com/customerio/customerio-ios/issues/39)) ([1f64a13](https://github.com/customerio/customerio-ios/commit/1f64a13467966f077642745d9f60a168113bdbff))
* deep links previously being ignored ([#79](https://github.com/customerio/customerio-ios/issues/79)) ([2041767](https://github.com/customerio/customerio-ios/commit/204176735a8641a77d58232af1daa4e290ee0ca4))
* duplicate entries for active workspace ([#124](https://github.com/customerio/customerio-ios/issues/124)) ([c903e4a](https://github.com/customerio/customerio-ios/commit/c903e4a972bc8d1ea7ecbbd013b4fd5dfef6ddc2))
* improve user-agent with more detail ([#74](https://github.com/customerio/customerio-ios/issues/74)) ([4301034](https://github.com/customerio/customerio-ios/commit/43010347680d84dfa7d2b782bce18a25b40b8296))
* logs now show up in mac console app ([#80](https://github.com/customerio/customerio-ios/issues/80)) ([535d0be](https://github.com/customerio/customerio-ios/commit/535d0be1bdbd3a43d9ba1fe2fabeb4002ea5d35f))
* more safely handle 5xx, 401 status codes ([#107](https://github.com/customerio/customerio-ios/issues/107)) ([d56807b](https://github.com/customerio/customerio-ios/commit/d56807bdbda95e11d742916db4b19e545bead6d7))
* mutex locks shared across instances ([#119](https://github.com/customerio/customerio-ios/issues/119)) ([cb169bf](https://github.com/customerio/customerio-ios/commit/cb169bf71acd5c0fff9b971894465800b4a7bfbc))
* opened push metrics ([#70](https://github.com/customerio/customerio-ios/issues/70)) ([a277378](https://github.com/customerio/customerio-ios/commit/a2773782811b581d17cc2eb554c321d91c8b6b67))
* opened push metrics being sent to API again ([#111](https://github.com/customerio/customerio-ios/issues/111)) ([93971bf](https://github.com/customerio/customerio-ios/commit/93971bf8e8bf272fbcc73d327069ce0cd244066d))
* remove apn device token profile request body ([#41](https://github.com/customerio/customerio-ios/issues/41)) ([61946c4](https://github.com/customerio/customerio-ios/commit/61946c4dea617561891188aa537277cc67af35ae))
* remove custom jsonencoder public functions ([#122](https://github.com/customerio/customerio-ios/issues/122)) ([061a568](https://github.com/customerio/customerio-ios/commit/061a5684a170bd231d5583d56b32406f0086a456))
* rename singletons instance to shared ([#34](https://github.com/customerio/customerio-ios/issues/34)) ([3bf1384](https://github.com/customerio/customerio-ios/commit/3bf1384ce9b2d4a8551bb353c1b0e6ce195378df))
* rename stop identify function ([#31](https://github.com/customerio/customerio-ios/issues/31)) ([d97e931](https://github.com/customerio/customerio-ios/commit/d97e931fa7a001e7a58658471244dcfc1494a386))
* screen view tracking ([#108](https://github.com/customerio/customerio-ios/issues/108)) ([f836b9a](https://github.com/customerio/customerio-ios/commit/f836b9aaa59cd525afc4db935db4b378f71fa8f4))
* track events type in HTTP requests ([#117](https://github.com/customerio/customerio-ios/issues/117)) ([745d4ad](https://github.com/customerio/customerio-ios/commit/745d4ad642be84f27688b45e2608db1c44cf2798))


### Features

* add [String:Any] support to identify & track ([#94](https://github.com/customerio/customerio-ios/issues/94)) ([5a220c4](https://github.com/customerio/customerio-ios/commit/5a220c401c1df1153cdb0cb56efe5a885dd08c68))
* add screen view tracking ([#82](https://github.com/customerio/customerio-ios/issues/82)) ([c2034a6](https://github.com/customerio/customerio-ios/commit/c2034a6fcbcea15716529a4091538f5bb8dc6a00))
* automatic push events ([#63](https://github.com/customerio/customerio-ios/issues/63)) ([cf81b23](https://github.com/customerio/customerio-ios/commit/cf81b2381993d7108ee7b860d4221c929a98d5d7))
* create background queue  ([#99](https://github.com/customerio/customerio-ios/issues/99)) ([80fffb8](https://github.com/customerio/customerio-ios/commit/80fffb881f69337125b189fbf4de5c47bd6c22f2))
* create mocks for push messaging ([#35](https://github.com/customerio/customerio-ios/issues/35)) ([b2c5d62](https://github.com/customerio/customerio-ios/commit/b2c5d6221434e9c559bf818790c48d31decf7f77))
* event tracking ([#42](https://github.com/customerio/customerio-ios/issues/42)) ([be768bb](https://github.com/customerio/customerio-ios/commit/be768bbb32680ac0ca8dce098f62720394965f85))
* identify customer ([#27](https://github.com/customerio/customerio-ios/issues/27)) ([f79d1c9](https://github.com/customerio/customerio-ios/commit/f79d1c9737f215beef4b69167db31ac0d51a16dd))
* make US default region ([#28](https://github.com/customerio/customerio-ios/issues/28)) ([1d10a8f](https://github.com/customerio/customerio-ios/commit/1d10a8ffc773bf82f0b20abde09fbb95b01797e5))
* register device token with FCM ([#46](https://github.com/customerio/customerio-ios/issues/46)) ([f6a87e0](https://github.com/customerio/customerio-ios/commit/f6a87e0e889b9fdac2c8093a8f4fb4f5f0e9ea2a))
* register/delete device tokens ([#26](https://github.com/customerio/customerio-ios/issues/26)) ([d0ddc07](https://github.com/customerio/customerio-ios/commit/d0ddc07c6b2c25e1168be47e61821e78f5c158a5))
* rich push deep links ([#45](https://github.com/customerio/customerio-ios/issues/45)) ([fe21cc8](https://github.com/customerio/customerio-ios/commit/fe21cc87e7146c01df96fbda858e7bd69a6851cb))
* rich push images ([#59](https://github.com/customerio/customerio-ios/issues/59)) ([03fc284](https://github.com/customerio/customerio-ios/commit/03fc284f09bb79db53dbc42d78c39acd1204843e))
* save all siteids registered with SDK ([#30](https://github.com/customerio/customerio-ios/issues/30)) ([95db6dc](https://github.com/customerio/customerio-ios/commit/95db6dc9462a892f8c46d083be85a97dde1e0b76))
* subsequent identifies without passing identifier ([#96](https://github.com/customerio/customerio-ios/issues/96)) ([47d9166](https://github.com/customerio/customerio-ios/commit/47d916634a5ab34842a19074f3b3c110de4e0348))
* track push events ([#47](https://github.com/customerio/customerio-ios/issues/47)) ([a37e60e](https://github.com/customerio/customerio-ios/commit/a37e60ef390e8cb9c4693c08ae21221186fe8dd2))

# [1.0.0-beta.3](https://github.com/customerio/customerio-ios/compare/1.0.0-beta.2...1.0.0-beta.3) (2022-01-19)


### Bug Fixes

* duplicate entries for active workspace ([#124](https://github.com/customerio/customerio-ios/issues/124)) ([c903e4a](https://github.com/customerio/customerio-ios/commit/c903e4a972bc8d1ea7ecbbd013b4fd5dfef6ddc2))

# [1.0.0-beta.2](https://github.com/customerio/customerio-ios/compare/1.0.0-beta.1...1.0.0-beta.2) (2022-01-19)


### Bug Fixes

* add createdAt timestamp to added queue tasks  ([#106](https://github.com/customerio/customerio-ios/issues/106)) ([46aab62](https://github.com/customerio/customerio-ios/commit/46aab6212093ef374df7952f5c335e166a26498e))
* automatic screenview tracking correct siteid ([#120](https://github.com/customerio/customerio-ios/issues/120)) ([abd3ea9](https://github.com/customerio/customerio-ios/commit/abd3ea9fdf3b68bd85aa88e4e89d972182c1a3d9))
* background queue timer scheduling and running ([#114](https://github.com/customerio/customerio-ios/issues/114)) ([6be8a74](https://github.com/customerio/customerio-ios/commit/6be8a7404c5bee1d201138b20dc1abd017254546))
* change hostname for CIO API ([#109](https://github.com/customerio/customerio-ios/issues/109)) ([90e9407](https://github.com/customerio/customerio-ios/commit/90e9407ceb0c1f6f59c7ad7c835ac556651f55ef))
* more safely handle 5xx, 401 status codes ([#107](https://github.com/customerio/customerio-ios/issues/107)) ([d56807b](https://github.com/customerio/customerio-ios/commit/d56807bdbda95e11d742916db4b19e545bead6d7))
* mutex locks shared across instances ([#119](https://github.com/customerio/customerio-ios/issues/119)) ([cb169bf](https://github.com/customerio/customerio-ios/commit/cb169bf71acd5c0fff9b971894465800b4a7bfbc))
* opened push metrics being sent to API again ([#111](https://github.com/customerio/customerio-ios/issues/111)) ([93971bf](https://github.com/customerio/customerio-ios/commit/93971bf8e8bf272fbcc73d327069ce0cd244066d))
* remove custom jsonencoder public functions ([#122](https://github.com/customerio/customerio-ios/issues/122)) ([061a568](https://github.com/customerio/customerio-ios/commit/061a5684a170bd231d5583d56b32406f0086a456))
* screen view tracking ([#108](https://github.com/customerio/customerio-ios/issues/108)) ([f836b9a](https://github.com/customerio/customerio-ios/commit/f836b9aaa59cd525afc4db935db4b378f71fa8f4))
* track events type in HTTP requests ([#117](https://github.com/customerio/customerio-ios/issues/117)) ([745d4ad](https://github.com/customerio/customerio-ios/commit/745d4ad642be84f27688b45e2608db1c44cf2798))


### Features

* add [String:Any] support to identify & track ([#94](https://github.com/customerio/customerio-ios/issues/94)) ([5a220c4](https://github.com/customerio/customerio-ios/commit/5a220c401c1df1153cdb0cb56efe5a885dd08c68))
* add screen view tracking ([#82](https://github.com/customerio/customerio-ios/issues/82)) ([c2034a6](https://github.com/customerio/customerio-ios/commit/c2034a6fcbcea15716529a4091538f5bb8dc6a00))
* create background queue  ([#99](https://github.com/customerio/customerio-ios/issues/99)) ([80fffb8](https://github.com/customerio/customerio-ios/commit/80fffb881f69337125b189fbf4de5c47bd6c22f2))
* subsequent identifies without passing identifier ([#96](https://github.com/customerio/customerio-ios/issues/96)) ([47d9166](https://github.com/customerio/customerio-ios/commit/47d916634a5ab34842a19074f3b3c110de4e0348))

# [1.0.0-alpha.33](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.32...1.0.0-alpha.33) (2022-01-19)


### Bug Fixes

* more safely handle 5xx, 401 status codes ([#107](https://github.com/customerio/customerio-ios/issues/107)) ([d56807b](https://github.com/customerio/customerio-ios/commit/d56807bdbda95e11d742916db4b19e545bead6d7))

# [1.0.0-alpha.32](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.31...1.0.0-alpha.32) (2022-01-19)


### Bug Fixes

* automatic screenview tracking correct siteid ([#120](https://github.com/customerio/customerio-ios/issues/120)) ([abd3ea9](https://github.com/customerio/customerio-ios/commit/abd3ea9fdf3b68bd85aa88e4e89d972182c1a3d9))

# [1.0.0-alpha.31](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.30...1.0.0-alpha.31) (2022-01-19)


### Bug Fixes

* background queue timer scheduling and running ([#114](https://github.com/customerio/customerio-ios/issues/114)) ([6be8a74](https://github.com/customerio/customerio-ios/commit/6be8a7404c5bee1d201138b20dc1abd017254546))

# [1.0.0-alpha.30](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.29...1.0.0-alpha.30) (2022-01-18)


### Bug Fixes

* remove custom jsonencoder public functions ([#122](https://github.com/customerio/customerio-ios/issues/122)) ([061a568](https://github.com/customerio/customerio-ios/commit/061a5684a170bd231d5583d56b32406f0086a456))

# [1.0.0-alpha.29](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.28...1.0.0-alpha.29) (2022-01-18)


### Bug Fixes

* mutex locks shared across instances ([#119](https://github.com/customerio/customerio-ios/issues/119)) ([cb169bf](https://github.com/customerio/customerio-ios/commit/cb169bf71acd5c0fff9b971894465800b4a7bfbc))

# [1.0.0-alpha.28](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.27...1.0.0-alpha.28) (2022-01-14)


### Bug Fixes

* track events type in HTTP requests ([#117](https://github.com/customerio/customerio-ios/issues/117)) ([745d4ad](https://github.com/customerio/customerio-ios/commit/745d4ad642be84f27688b45e2608db1c44cf2798))

# [1.0.0-alpha.27](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.26...1.0.0-alpha.27) (2022-01-14)


### Bug Fixes

* screen view tracking ([#108](https://github.com/customerio/customerio-ios/issues/108)) ([f836b9a](https://github.com/customerio/customerio-ios/commit/f836b9aaa59cd525afc4db935db4b378f71fa8f4))

# [1.0.0-alpha.26](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.25...1.0.0-alpha.26) (2022-01-13)


### Bug Fixes

* opened push metrics being sent to API again ([#111](https://github.com/customerio/customerio-ios/issues/111)) ([93971bf](https://github.com/customerio/customerio-ios/commit/93971bf8e8bf272fbcc73d327069ce0cd244066d))

# [1.0.0-alpha.25](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.24...1.0.0-alpha.25) (2022-01-11)


### Bug Fixes

* change hostname for CIO API ([#109](https://github.com/customerio/customerio-ios/issues/109)) ([90e9407](https://github.com/customerio/customerio-ios/commit/90e9407ceb0c1f6f59c7ad7c835ac556651f55ef))

# [1.0.0-alpha.24](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.23...1.0.0-alpha.24) (2022-01-10)


### Bug Fixes

* add createdAt timestamp to added queue tasks  ([#106](https://github.com/customerio/customerio-ios/issues/106)) ([46aab62](https://github.com/customerio/customerio-ios/commit/46aab6212093ef374df7952f5c335e166a26498e))

# [1.0.0-alpha.23](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.22...1.0.0-alpha.23) (2021-12-17)


### Features

* create background queue  ([#99](https://github.com/customerio/customerio-ios/issues/99)) ([80fffb8](https://github.com/customerio/customerio-ios/commit/80fffb881f69337125b189fbf4de5c47bd6c22f2))

# [1.0.0-alpha.22](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.21...1.0.0-alpha.22) (2021-12-16)


### Features

* subsequent identifies without passing identifier ([#96](https://github.com/customerio/customerio-ios/issues/96)) ([47d9166](https://github.com/customerio/customerio-ios/commit/47d916634a5ab34842a19074f3b3c110de4e0348))

# [1.0.0-alpha.21](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.20...1.0.0-alpha.21) (2021-12-13)


### Features

* add [String:Any] support to identify & track ([#94](https://github.com/customerio/customerio-ios/issues/94)) ([5a220c4](https://github.com/customerio/customerio-ios/commit/5a220c401c1df1153cdb0cb56efe5a885dd08c68))

# [1.0.0-alpha.20](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.19...1.0.0-alpha.20) (2021-12-13)


### Features

* add screen view tracking ([#82](https://github.com/customerio/customerio-ios/issues/82)) ([c2034a6](https://github.com/customerio/customerio-ios/commit/c2034a6fcbcea15716529a4091538f5bb8dc6a00))

# [1.0.0-alpha.19](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.18...1.0.0-alpha.19) (2021-12-03)


### Bug Fixes

* logs now show up in mac console app ([#80](https://github.com/customerio/customerio-ios/issues/80)) ([535d0be](https://github.com/customerio/customerio-ios/commit/535d0be1bdbd3a43d9ba1fe2fabeb4002ea5d35f))

# 1.0.0-beta.1 (2021-12-15)


### Bug Fixes

* call callback on main thread APN tokens ([#40](https://github.com/customerio/customerio-ios/issues/40)) ([982ce9d](https://github.com/customerio/customerio-ios/commit/982ce9d9a8277d72d3fa49c66537a0a6f5b6401a))
* convert APN device token to string ([#39](https://github.com/customerio/customerio-ios/issues/39)) ([1f64a13](https://github.com/customerio/customerio-ios/commit/1f64a13467966f077642745d9f60a168113bdbff))
* deep links previously being ignored ([#79](https://github.com/customerio/customerio-ios/issues/79)) ([2041767](https://github.com/customerio/customerio-ios/commit/204176735a8641a77d58232af1daa4e290ee0ca4))
* improve user-agent with more detail ([#74](https://github.com/customerio/customerio-ios/issues/74)) ([4301034](https://github.com/customerio/customerio-ios/commit/43010347680d84dfa7d2b782bce18a25b40b8296))
* logs now show up in mac console app ([#80](https://github.com/customerio/customerio-ios/issues/80)) ([535d0be](https://github.com/customerio/customerio-ios/commit/535d0be1bdbd3a43d9ba1fe2fabeb4002ea5d35f))
* opened push metrics ([#70](https://github.com/customerio/customerio-ios/issues/70)) ([a277378](https://github.com/customerio/customerio-ios/commit/a2773782811b581d17cc2eb554c321d91c8b6b67))
* remove apn device token profile request body ([#41](https://github.com/customerio/customerio-ios/issues/41)) ([61946c4](https://github.com/customerio/customerio-ios/commit/61946c4dea617561891188aa537277cc67af35ae))
* rename singletons instance to shared ([#34](https://github.com/customerio/customerio-ios/issues/34)) ([3bf1384](https://github.com/customerio/customerio-ios/commit/3bf1384ce9b2d4a8551bb353c1b0e6ce195378df))
* rename stop identify function ([#31](https://github.com/customerio/customerio-ios/issues/31)) ([d97e931](https://github.com/customerio/customerio-ios/commit/d97e931fa7a001e7a58658471244dcfc1494a386))


### Features

* automatic push events ([#63](https://github.com/customerio/customerio-ios/issues/63)) ([cf81b23](https://github.com/customerio/customerio-ios/commit/cf81b2381993d7108ee7b860d4221c929a98d5d7))
* create mocks for push messaging ([#35](https://github.com/customerio/customerio-ios/issues/35)) ([b2c5d62](https://github.com/customerio/customerio-ios/commit/b2c5d6221434e9c559bf818790c48d31decf7f77))
* event tracking ([#42](https://github.com/customerio/customerio-ios/issues/42)) ([be768bb](https://github.com/customerio/customerio-ios/commit/be768bbb32680ac0ca8dce098f62720394965f85))
* identify customer ([#27](https://github.com/customerio/customerio-ios/issues/27)) ([f79d1c9](https://github.com/customerio/customerio-ios/commit/f79d1c9737f215beef4b69167db31ac0d51a16dd))
* make US default region ([#28](https://github.com/customerio/customerio-ios/issues/28)) ([1d10a8f](https://github.com/customerio/customerio-ios/commit/1d10a8ffc773bf82f0b20abde09fbb95b01797e5))
* register device token with FCM ([#46](https://github.com/customerio/customerio-ios/issues/46)) ([f6a87e0](https://github.com/customerio/customerio-ios/commit/f6a87e0e889b9fdac2c8093a8f4fb4f5f0e9ea2a))
* register/delete device tokens ([#26](https://github.com/customerio/customerio-ios/issues/26)) ([d0ddc07](https://github.com/customerio/customerio-ios/commit/d0ddc07c6b2c25e1168be47e61821e78f5c158a5))
* rich push deep links ([#45](https://github.com/customerio/customerio-ios/issues/45)) ([fe21cc8](https://github.com/customerio/customerio-ios/commit/fe21cc87e7146c01df96fbda858e7bd69a6851cb))
* rich push images ([#59](https://github.com/customerio/customerio-ios/issues/59)) ([03fc284](https://github.com/customerio/customerio-ios/commit/03fc284f09bb79db53dbc42d78c39acd1204843e))
* save all siteids registered with SDK ([#30](https://github.com/customerio/customerio-ios/issues/30)) ([95db6dc](https://github.com/customerio/customerio-ios/commit/95db6dc9462a892f8c46d083be85a97dde1e0b76))
* track push events ([#47](https://github.com/customerio/customerio-ios/issues/47)) ([a37e60e](https://github.com/customerio/customerio-ios/commit/a37e60ef390e8cb9c4693c08ae21221186fe8dd2))

# [1.0.0-alpha.18](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.17...1.0.0-alpha.18) (2021-11-18)


### Bug Fixes

* deep links previously being ignored ([#79](https://github.com/customerio/customerio-ios/issues/79)) ([2041767](https://github.com/customerio/customerio-ios/commit/204176735a8641a77d58232af1daa4e290ee0ca4))

# [1.0.0-alpha.17](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.16...1.0.0-alpha.17) (2021-11-03)


### Bug Fixes

* improve user-agent with more detail ([#74](https://github.com/customerio/customerio-ios/issues/74)) ([4301034](https://github.com/customerio/customerio-ios/commit/43010347680d84dfa7d2b782bce18a25b40b8296))

# [1.0.0-alpha.16](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.15...1.0.0-alpha.16) (2021-10-08)


### Bug Fixes

* opened push metrics ([#70](https://github.com/customerio/customerio-ios/issues/70)) ([a277378](https://github.com/customerio/customerio-ios/commit/a2773782811b581d17cc2eb554c321d91c8b6b67))

# [1.0.0-alpha.15](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.14...1.0.0-alpha.15) (2021-09-25)


### Features

* automatic push events ([#63](https://github.com/customerio/customerio-ios/issues/63)) ([cf81b23](https://github.com/customerio/customerio-ios/commit/cf81b2381993d7108ee7b860d4221c929a98d5d7))

# [1.0.0-alpha.14](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.13...1.0.0-alpha.14) (2021-09-24)


### Features

* rich push images ([#59](https://github.com/customerio/customerio-ios/issues/59)) ([03fc284](https://github.com/customerio/customerio-ios/commit/03fc284f09bb79db53dbc42d78c39acd1204843e))

# [1.0.0-alpha.13](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.12...1.0.0-alpha.13) (2021-09-23)


### Features

* rich push deep links ([#45](https://github.com/customerio/customerio-ios/issues/45)) ([fe21cc8](https://github.com/customerio/customerio-ios/commit/fe21cc87e7146c01df96fbda858e7bd69a6851cb))
* track push events ([#47](https://github.com/customerio/customerio-ios/issues/47)) ([a37e60e](https://github.com/customerio/customerio-ios/commit/a37e60ef390e8cb9c4693c08ae21221186fe8dd2))

# [1.0.0-alpha.13](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.12...1.0.0-alpha.13) (2021-09-22)


### Features

* track push events ([#47](https://github.com/customerio/customerio-ios/issues/47)) ([a37e60e](https://github.com/customerio/customerio-ios/commit/a37e60ef390e8cb9c4693c08ae21221186fe8dd2))

# [1.0.0-alpha.12](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.11...1.0.0-alpha.12) (2021-09-21)


### Features

* register device token with FCM ([#46](https://github.com/customerio/customerio-ios/issues/46)) ([f6a87e0](https://github.com/customerio/customerio-ios/commit/f6a87e0e889b9fdac2c8093a8f4fb4f5f0e9ea2a))

# [1.0.0-alpha.11](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.10...1.0.0-alpha.11) (2021-09-20)


### Features

* event tracking ([#42](https://github.com/customerio/customerio-ios/issues/42)) ([be768bb](https://github.com/customerio/customerio-ios/commit/be768bbb32680ac0ca8dce098f62720394965f85))

# [1.0.0-alpha.10](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.9...1.0.0-alpha.10) (2021-09-15)


### Bug Fixes

* remove apn device token profile request body ([#41](https://github.com/customerio/customerio-ios/issues/41)) ([61946c4](https://github.com/customerio/customerio-ios/commit/61946c4dea617561891188aa537277cc67af35ae))

# [1.0.0-alpha.9](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.8...1.0.0-alpha.9) (2021-09-15)


### Bug Fixes

* call callback on main thread APN tokens ([#40](https://github.com/customerio/customerio-ios/issues/40)) ([982ce9d](https://github.com/customerio/customerio-ios/commit/982ce9d9a8277d72d3fa49c66537a0a6f5b6401a))

# [1.0.0-alpha.8](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.7...1.0.0-alpha.8) (2021-09-15)


### Bug Fixes

* convert APN device token to string ([#39](https://github.com/customerio/customerio-ios/issues/39)) ([1f64a13](https://github.com/customerio/customerio-ios/commit/1f64a13467966f077642745d9f60a168113bdbff))

# [1.0.0-alpha.7](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.6...1.0.0-alpha.7) (2021-09-13)


### Features

* create mocks for push messaging ([#35](https://github.com/customerio/customerio-ios/issues/35)) ([b2c5d62](https://github.com/customerio/customerio-ios/commit/b2c5d6221434e9c559bf818790c48d31decf7f77))

# [1.0.0-alpha.6](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.5...1.0.0-alpha.6) (2021-09-13)


### Bug Fixes

* rename singletons instance to shared ([#34](https://github.com/customerio/customerio-ios/issues/34)) ([3bf1384](https://github.com/customerio/customerio-ios/commit/3bf1384ce9b2d4a8551bb353c1b0e6ce195378df))

# [1.0.0-alpha.5](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.4...1.0.0-alpha.5) (2021-09-10)


### Features

* register/delete device tokens ([#26](https://github.com/customerio/customerio-ios/issues/26)) ([d0ddc07](https://github.com/customerio/customerio-ios/commit/d0ddc07c6b2c25e1168be47e61821e78f5c158a5))

# [1.0.0-alpha.4](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.3...1.0.0-alpha.4) (2021-09-10)


### Bug Fixes

* rename stop identify function ([#31](https://github.com/customerio/customerio-ios/issues/31)) ([d97e931](https://github.com/customerio/customerio-ios/commit/d97e931fa7a001e7a58658471244dcfc1494a386))

# [1.0.0-alpha.3](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.2...1.0.0-alpha.3) (2021-09-10)


### Features

* save all siteids registered with SDK ([#30](https://github.com/customerio/customerio-ios/issues/30)) ([95db6dc](https://github.com/customerio/customerio-ios/commit/95db6dc9462a892f8c46d083be85a97dde1e0b76))

# [1.0.0-alpha.2](https://github.com/customerio/customerio-ios/compare/1.0.0-alpha.1...1.0.0-alpha.2) (2021-09-09)


### Features

* make US default region ([#28](https://github.com/customerio/customerio-ios/issues/28)) ([1d10a8f](https://github.com/customerio/customerio-ios/commit/1d10a8ffc773bf82f0b20abde09fbb95b01797e5))

# 1.0.0-alpha.1 (2021-09-09)


### Features

* identify customer ([#27](https://github.com/customerio/customerio-ios/issues/27)) ([f79d1c9](https://github.com/customerio/customerio-ios/commit/f79d1c9737f215beef4b69167db31ac0d51a16dd))
