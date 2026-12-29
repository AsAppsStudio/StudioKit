import Foundation

/// One AS Apps title on the App Store.
public struct StudioApp: Identifiable, Hashable, Sendable {
    /// App Store numeric id.
    public let id: String
    public let bundleID: String
    public let name: String
    public let blurb: String
    /// First iOS version the app installs on.
    var minimumOS = 17
    /// Region codes of the stores that carry the app, or `nil` when every store does.
    var regions: Set<String>?
    /// What the app's own page shows. Without it a tap opens the App Store straight away.
    var detail: Detail?

    struct Detail: Hashable, Sendable, Decodable {
        struct Feature: Hashable, Sendable, Decodable {
            /// SF Symbol name.
            let symbol: String
            let title: String
            let text: String
        }

        let features: [Feature]
        /// How many `shots/<app id>-<number>.jpg` files the site has, counted from 1.
        let screenshots: Int
    }

    public var storeURL: URL { URL(string: "https://apps.apple.com/app/id\(id)")! }
    /// Image set name in the package asset catalog.
    public var iconName: String { "icon-\(id)" }

    /// Whether someone in `region` on iOS `osVersion` can install the app.
    func isAvailable(region: String?, osVersion: Int) -> Bool {
        guard osVersion >= minimumOS else { return false }
        guard let regions else { return true }
        return region.map(regions.contains) ?? false
    }
}

public enum StudioApps {
    public static let all: [StudioApp] = [
        .init(id: "6758200639", bundleID: "com.as.tvre.ios", name: "AS Remote", blurb: "Universal TV remote & casting"),
        .init(id: "6757202297", bundleID: "com.as.cleaner", name: "AS Cleaner", blurb: "Free up photo storage"),
        .init(id: "6757927352", bundleID: "com.as.Authy", name: "Auth Kit", blurb: "2FA codes & passkeys"),
        .init(id: "6760897608", bundleID: "com.as.rock.scanner.ai", name: "AS Rock ID", blurb: "Identify rocks with AI"),
        .init(id: "6760654834", bundleID: "com.as.croncraft.app", name: "CronCraft", blurb: "Visual cron builder"),
        .init(id: "6763884150", bundleID: "com.as.ios.receiptrescue", name: "Receipt Rescue", blurb: "AI receipt tracker"),
        .init(id: "6788262183", bundleID: "com.as.familybrief", name: "FamilyBrief", blurb: "Private family planner", minimumOS: 26),
        .init(id: "6791677299", bundleID: "com.as.pocketpos", name: "PocketPOS", blurb: "Offline point of sale"),
        .init(id: "6804779818", bundleID: "com.as.ios.partygame", name: "Party Games", blurb: "22 games, one phone"),
        .init(id: "6823268520", bundleID: "com.as.lightly.ios", name: "Lightly", blurb: "Private drink tracker", minimumOS: 26),
        .init(id: "6838194229", bundleID: "com.as.namewise.ios", name: "Namewise", blurb: "Name change after marriage", minimumOS: 26, regions: ["US"]),
    ]

    /// Every app this device can install, except the running one.
    public static var others: [StudioApp] {
        installable(from: StudioAppsFeed.cached ?? all)
    }

    /// `others` from a fresh copy of the list, or `nil` when the site gives no usable answer.
    static func loadOthers() async -> [StudioApp]? {
        await StudioAppsFeed.load().map(installable)
    }

    private static func installable(from apps: [StudioApp]) -> [StudioApp] {
        others(
            in: apps,
            than: Bundle.main.bundleIdentifier,
            region: Locale.current.region?.identifier,
            osVersion: ProcessInfo.processInfo.operatingSystemVersion.majorVersion
        )
    }

    static func others(in apps: [StudioApp] = all, than bundleID: String?, region: String?, osVersion: Int) -> [StudioApp] {
        apps.filter { $0.bundleID != bundleID && $0.isAvailable(region: region, osVersion: osVersion) }
    }
}
