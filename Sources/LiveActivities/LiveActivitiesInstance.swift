import CioInternalCommon
import CioLiveActivities_Attributes
import Foundation

#if os(iOS)
import ActivityKit
#endif

// MARK: - LiveActivitiesInstance

/// The public Live Activities API surface, accessed via ``CustomerIO/liveActivities``.
///
/// Register the module with `SDKConfigBuilder.addModule(LiveActivitiesModule(config: ...))` before
/// `CustomerIO.initialize(withConfig:)`. Before initialization (or on iOS < 16.2) the accessor
/// returns a stub that logs an error and no-ops — it never throws or crashes because the module
/// wasn't ready yet.
///
/// **Example:**
/// ```swift
/// let config = SDKConfigBuilder(cdpApiKey: "your_key")
///     .addModule(LiveActivitiesModule(config:
///         LiveActivityConfigBuilder()
///             .register(CIOSegmentsAttributes.self)
///             .register(CIOCountdownTimerAttributes.self)
///             .build()))
///     .build()
/// CustomerIO.initialize(withConfig: config)
///
/// let handle = try CustomerIO.liveActivities.start(CIOSegmentsAttributes(header: "…"), contentState: .init(…))
/// ```
public protocol LiveActivitiesInstance: AnyObject {
    #if os(iOS)
    /// Start a Live Activity locally. Pass your fully-built `attributes` and initial
    /// `contentState`; the SDK requests the activity, mints and tracks its correlation id
    /// internally, and reports a `start` event.
    ///
    /// Works with any `ActivityAttributes` type — conforming to `CIOActivityAttribute` is only
    /// required for push-to-start.
    ///
    /// - Returns: A handle whose `end` reports an `end` event; `update` applies the new
    ///   content-state locally and is intentionally not reported. `nil` when the module isn't
    ///   initialized or `Attributes` wasn't registered — both are logged, never thrown, so an
    ///   initialization-timing race can't surface an error to the host app.
    /// - Throws: rethrows ActivityKit's `Activity.request` error (e.g. the user disabled Live
    ///   Activities, or the device doesn't support them) — a genuine runtime condition to handle.
    @available(iOS 16.2, *)
    @discardableResult
    func start<Attributes: ActivityAttributes>(
        _ attributes: Attributes,
        contentState: Attributes.ContentState,
        staleDate: Date?,
        relevanceScore: Double
    ) throws -> CIOLiveActivity<Attributes>?

    /// Start a Live Activity locally for a push-to-start-capable `CIOActivityAttribute` type. Same
    /// as the generic `start`, except the SDK mints the correlation id and injects it into
    /// `cioInstanceId` on your attributes before requesting the activity, matching the
    /// push-to-start contract.
    ///
    /// - Returns: A handle, or `nil` when the module isn't initialized or `Attributes` wasn't
    ///   registered (logged, never thrown).
    /// - Throws: rethrows ActivityKit's `Activity.request` error.
    @available(iOS 16.2, *)
    @discardableResult
    func start<Attributes: CIOActivityAttribute>(
        _ attributes: Attributes,
        contentState: Attributes.ContentState,
        staleDate: Date?,
        relevanceScore: Double
    ) throws -> CIOLiveActivity<Attributes>?

    /// Hand over an activity your app created directly with ActivityKit, so the SDK follows it: it
    /// reports a `start`, registers the push token, and reports the `end` when you end it through the
    /// returned handle or the user swipes it away. The handle's `update` applies locally and is not
    /// reported. An activity Customer.io already has a `start` for (one it started by push, or one you
    /// already handed over) doesn't get a second one.
    ///
    /// Like `start`, this needs an identified user and a registered device token to report anything.
    /// If either is missing, adopt the activity again once both are there.
    ///
    /// Call it as soon as you create the activity: one your app starts with ActivityKit and never
    /// hands over is not followed, so no `start`, push tokens or `end` are recorded for it.
    ///
    /// `Attributes` must have been registered via `LiveActivityConfigBuilder.register`. An
    /// unregistered type has no identifier the backend can match, so there is no meaningful `end`
    /// to report and `nil` is returned.
    ///
    /// - Returns: A handle, or `nil` when the module isn't initialized, `Attributes` wasn't
    ///   registered, or the activity has already ended (all logged, never thrown) — so the caller can
    ///   end the just-created activity rather than leaking it.
    @available(iOS 16.2, *)
    @discardableResult
    func adopt<Attributes: ActivityAttributes>(_ activity: Activity<Attributes>) -> CIOLiveActivity<Attributes>?
    #endif

    /// Report an `opened` for a Customer.io Live Activity tracking URL (the one the `cioWidgetUrl(_:)`
    /// widget modifier builds), and return the customer's deep link to navigate to.
    ///
    /// Call this from your `UISceneDelegate.scene(_:openURLContexts:)` /
    /// `UIApplicationDelegate.application(_:open:options:)` for each opened URL:
    /// - If `url` is a Customer.io tracking URL, the SDK reports an `opened` for the **exact delivery**
    ///   the user tapped and returns its `redirect` deep link (`nil` if none) for you to route.
    /// - Otherwise `url` is returned unchanged, so your existing routing handles non-CIO URLs.
    @discardableResult
    func handleWidgetUrl(_ url: URL) -> URL?
}

#if os(iOS)
public extension LiveActivitiesInstance {
    /// Convenience `start` using the default `staleDate` (`nil`) and `relevanceScore` (`0`).
    @available(iOS 16.2, *)
    @discardableResult
    func start<Attributes: ActivityAttributes>(
        _ attributes: Attributes,
        contentState: Attributes.ContentState
    ) throws -> CIOLiveActivity<Attributes>? {
        try start(attributes, contentState: contentState, staleDate: nil, relevanceScore: 0)
    }

    /// Convenience `start` (push-to-start overload) using the default `staleDate` and `relevanceScore`.
    @available(iOS 16.2, *)
    @discardableResult
    func start<Attributes: CIOActivityAttribute>(
        _ attributes: Attributes,
        contentState: Attributes.ContentState
    ) throws -> CIOLiveActivity<Attributes>? {
        try start(attributes, contentState: contentState, staleDate: nil, relevanceScore: 0)
    }
}
#endif

// MARK: - UninitializedLiveActivities

/// Stub returned by ``CustomerIO/liveActivities`` before the module is initialized (or on iOS < 16.2).
/// Every call logs an error and no-ops — it never throws or crashes, so a call made before
/// `CustomerIO.initialize(withConfig:)` finishes can't surface an error to a production host app.
final class UninitializedLiveActivities: LiveActivitiesInstance {
    private let logger: Logger
    private let bufferOpen: (CIOLiveActivityMetadata) -> Void

    init(logger: Logger, bufferOpen: @escaping (CIOLiveActivityMetadata) -> Void = { _ in }) {
        self.logger = logger
        self.bufferOpen = bufferOpen
    }

    #if os(iOS)
    @available(iOS 16.2, *)
    @discardableResult
    func start<Attributes: ActivityAttributes>(
        _ attributes: Attributes,
        contentState: Attributes.ContentState,
        staleDate: Date?,
        relevanceScore: Double
    ) throws -> CIOLiveActivity<Attributes>? {
        logger.moduleNotInitialized()
        return nil
    }

    @available(iOS 16.2, *)
    @discardableResult
    func start<Attributes: CIOActivityAttribute>(
        _ attributes: Attributes,
        contentState: Attributes.ContentState,
        staleDate: Date?,
        relevanceScore: Double
    ) throws -> CIOLiveActivity<Attributes>? {
        logger.moduleNotInitialized()
        return nil
    }

    @available(iOS 16.2, *)
    @discardableResult
    func adopt<Attributes: ActivityAttributes>(_ activity: Activity<Attributes>) -> CIOLiveActivity<Attributes>? {
        logger.moduleNotInitialized()
        return nil
    }
    #endif

    @discardableResult
    func handleWidgetUrl(_ url: URL) -> URL? {
        // Hosts are told to route *every* opened URL through here, so the overwhelmingly common case
        // is an ordinary app link. Hand those straight back without a diagnostic — there is nothing
        // Customer.io could have reported, so a log would only be noise on an app's normal deep links.
        guard let parsed = CioLiveActivityWidgetUrl.parse(url) else { return url }

        if #available(iOS 16.2, *) {
            if let deliveryId = parsed.deliveryId, !deliveryId.isEmpty {
                bufferOpen(CIOLiveActivityMetadata(deliveryId: deliveryId, deliveryToken: parsed.deliveryToken))
            }
        } else {
            logger.liveActivitiesUnsupportedOS()
        }

        // Parsing is pure, so the customer's deep link is still recoverable. Returning it keeps
        // routing identical to the initialized path. Returning the raw tracking URL instead would
        // hand the host an internal cio-live-activity:// link to navigate.
        return parsed.redirect
    }
}
