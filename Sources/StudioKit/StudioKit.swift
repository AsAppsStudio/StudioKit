import Foundation

/// Shared hooks for every AS Apps host app.
public enum StudioKit {
    /// Analytics sink. Apps with analytics assign it at launch; `nil` means events are dropped.
    public static var track: (@Sendable (String, [String: String]) -> Void)?

    /// Where the list of AS Apps titles lives. `nil` keeps the app on the built-in list.
    public static var appsFeedURL = URL(string: "https://asapps.studio/studiokit/apps.json")
}

extension Bundle {
    /// This package's resources, for its own tests.
    static let studioKit = Bundle.module
}
