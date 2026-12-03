Pod::Spec.new do |spec|
  spec.name         = "CustomerIOMessagingInApp"
  spec.version      = "5.4.4" # Don't modify this line - it's automatically updated
  spec.summary      = "Official Customer.io SDK for iOS."
  spec.homepage     = "https://github.com/customerio/customerio-ios"
  spec.documentation_url = 'https://customer.io/docs/sdk/ios/'
  spec.changelog    = "https://github.com/customerio/customerio-ios/blob/#{spec.version.to_s}/CHANGELOG.md"
  spec.license      = { :type => "MIT", :file => "LICENSE" }
  spec.author       = { "CustomerIO Team" => "win@customer.io" }
  spec.source       = { :git => 'https://github.com/customerio/customerio-ios.git', :tag => spec.version.to_s }

  spec.swift_version = '5.3'
  spec.cocoapods_version = '>= 1.11.0'

  spec.platform = :ios # platforms SDK supports. Leave blank and it's assumed SDK supports all platforms. 
  spec.ios.deployment_target = "15.0"

  path_to_source_for_module = "Sources/MessagingInApp"
  spec.source_files = "#{path_to_source_for_module}/**/*{.swift}"
  spec.resource_bundle = {
    "#{spec.module_name}_Privacy" => "#{path_to_source_for_module}/Resources/PrivacyInfo.xcprivacy"
  }

  spec.module_name = "CioMessagingInApp"  # the `import X` name when using SDK in Swift files
  
  spec.dependency "CustomerIOCommon", "= #{spec.version.to_s}"
  # Same range as Package.swift: 3.3.x and 3.4.x, not 3.5 until it has been checked.
  spec.dependency "LDSwiftEventSource", ">= 3.3.0", "< 3.5.0"
 end
