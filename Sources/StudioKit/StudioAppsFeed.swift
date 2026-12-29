import Foundation

/// The list of AS Apps titles on asapps.studio, so a new app shows up without a release of every app.
///
/// The request carries nothing about the person. When it fails, the last list that arrived is used,
/// or the one built into this package.
enum StudioAppsFeed {
    private struct Feed: Decodable {
        struct Entry: Decodable {
            let id: String
            let bundleID: String
            let name: String
            let blurb: String
            var minimumOS: Int?
            var regions: Set<String>?
            var detail: Lenient<StudioApp.Detail>?
        }

        /// Turns a part this version cannot read into `nil` instead of failing the whole list.
        struct Lenient<Value: Decodable>: Decodable {
            let value: Value?
            init(from decoder: Decoder) { value = try? Value(from: decoder) }
        }

        let apps: [Lenient<Entry>]
    }

    // Injection points for tests.
    static var session: URLSession = .shared
    static var cacheURL = URL.cachesDirectory.appending(path: "studio-apps.json")

    static var cached: [StudioApp]? {
        guard StudioKit.appsFeedURL != nil else { return nil }
        return (try? Data(contentsOf: cacheURL)).flatMap(decode)
    }

    /// Loads the list and keeps it for the next launch. Returns `nil` when there is no usable answer.
    static func load() async -> [StudioApp]? {
        guard let url = StudioKit.appsFeedURL else { return nil }
        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10)
        guard let (data, response) = try? await session.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let apps = decode(data)
        else { return nil }
        try? data.write(to: cacheURL, options: .atomic)
        return apps
    }

    static func decode(_ data: Data) -> [StudioApp]? {
        guard let feed = try? JSONDecoder().decode(Feed.self, from: data) else { return nil }
        var seen = Set<String>()
        let apps = feed.apps.compactMap(\.value).compactMap { entry -> StudioApp? in
            // The id goes into the App Store link, so only digits get through.
            guard !entry.id.isEmpty, entry.id.allSatisfy({ $0.isASCII && $0.isNumber }),
                  !entry.name.isEmpty, seen.insert(entry.id).inserted
            else { return nil }
            return StudioApp(
                id: entry.id, bundleID: entry.bundleID, name: entry.name, blurb: entry.blurb,
                minimumOS: entry.minimumOS ?? 17, regions: entry.regions, detail: entry.detail?.value
            )
        }
        return apps.isEmpty ? nil : apps
    }

    /// `icons/<id>.png` next to the list.
    static func icon(for app: StudioApp) async -> Data? {
        await file("icons/\(app.id).png")
    }

    /// `shots/<id>-<number>.jpg` next to the list, in order. Leaves out the ones that do not load.
    static func screenshots(for app: StudioApp) async -> [Data] {
        let count = min(max(app.detail?.screenshots ?? 0, 0), 10)
        return await withTaskGroup(of: (Int, Data?).self) { group in
            for index in 0..<count {
                group.addTask { (index, await file("shots/\(app.id)-\(index + 1).jpg")) }
            }
            var loaded: [Int: Data] = [:]
            for await (index, data) in group { loaded[index] = data }
            return loaded.sorted { $0.key < $1.key }.map(\.value)
        }
    }

    private static func file(_ path: String) async -> Data? {
        guard let feed = StudioKit.appsFeedURL else { return nil }
        let url = feed.deletingLastPathComponent().appending(path: path)
        // Without internet, the copy the system kept is better than nothing.
        for policy in [URLRequest.CachePolicy.useProtocolCachePolicy, .returnCacheDataDontLoad] {
            let request = URLRequest(url: url, cachePolicy: policy, timeoutInterval: 10)
            if let (data, response) = try? await session.data(for: request) {
                return (response as? HTTPURLResponse)?.statusCode == 200 ? data : nil
            }
        }
        return nil
    }
}
