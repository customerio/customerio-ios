import CioAnalytics

extension DataPipelineImplementation {
    /// Added ahead of the other plugins, so it gets each lifecycle callback before them, as Segment's plugin does.
    func addApplicationForegroundedPlugin() {
        #if os(iOS) || os(tvOS) || os(visionOS) || targetEnvironment(macCatalyst)
        guard moduleConfig.trackApplicationLifecycleEvents else { return }
        analytics.add(plugin: ApplicationForegroundedPlugin(segment: segment))
        #endif
    }

    /// Apps that initialize the SDK after launch (React Native, Flutter) would otherwise never track
    /// Application Installed, Application Updated or the first Application Opened.
    func replayMissedLaunchLifecycleEvents(enabled: Bool) {
        #if os(iOS)
        guard enabled else { return }
        MissedLaunchLifecycleReplay(analytics: analytics).start()
        #endif
    }
}
