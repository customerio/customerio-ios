import CioDataPipelines

public func initializeCustomerIO() {
    CustomerIO.initialize(withConfig: SDKConfigBuilder(cdpApiKey: "placeholder-cdp-api-key").build())
}
