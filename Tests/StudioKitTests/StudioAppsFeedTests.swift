import XCTest
@testable import StudioKit

final class StudioAppsFeedTests: XCTestCase {
    private final class Server: URLProtocol {
        static var answer: (status: Int, body: String)?
        override class func canInit(with request: URLRequest) -> Bool { true }
        override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
        override func stopLoading() {}
        override func startLoading() {
            guard let answer = Self.answer else {
                client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
                return
            }
            let response = HTTPURLResponse(url: request.url!, statusCode: answer.status, httpVersion: nil, headerFields: nil)!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: Data(answer.body.utf8))
            client?.urlProtocolDidFinishLoading(self)
        }
    }

    private let newApp = #"{"apps":[{"id":"42","bundleID":"com.as.new","name":"New","blurb":"Just out"}]}"#

    override func setUp() {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [Server.self]
        StudioAppsFeed.session = URLSession(configuration: configuration)
        StudioAppsFeed.cacheURL = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).json")
        Server.answer = nil
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: StudioAppsFeed.cacheURL)
        StudioAppsFeed.session = .shared
        StudioAppsFeed.cacheURL = URL.cachesDirectory.appending(path: "studio-apps.json")
    }

    func testNewAppShowsAndStaysWithoutInternet() async {
        Server.answer = (200, newApp)
        let loaded = await StudioApps.loadOthers()
        XCTAssertEqual(loaded?.map(\.name), ["New"])

        Server.answer = nil
        let offline = await StudioApps.loadOthers()
        XCTAssertNil(offline)
        XCTAssertEqual(StudioApps.others.map(\.name), ["New"])
    }

    func testBuiltInListShowsWhenTheSiteNeverAnswered() async {
        let loaded = await StudioApps.loadOthers()
        XCTAssertNil(loaded)
        XCTAssertTrue(StudioApps.others.contains { $0.name == "AS Cleaner" })
    }

    func testTurningTheFeedOffBringsBackTheBuiltInList() async {
        Server.answer = (200, newApp)
        _ = await StudioApps.loadOthers()
        XCTAssertEqual(StudioApps.others.map(\.name), ["New"])

        let url = StudioKit.appsFeedURL
        defer { StudioKit.appsFeedURL = url }
        StudioKit.appsFeedURL = nil
        XCTAssertTrue(StudioApps.others.contains { $0.name == "AS Cleaner" })
    }

    func testBadAnswersAreIgnoredAndNotKept() async {
        for answer in [(404, newApp), (200, "<html>"), (200, #"{"apps":[]}"#)] {
            Server.answer = answer
            let loaded = await StudioApps.loadOthers()
            XCTAssertNil(loaded, "\(answer)")
            XCTAssertNil(StudioAppsFeed.cached, "\(answer)")
        }
    }

    func testOneBadEntryDoesNotHideTheOthers() {
        let feed = #"{"apps":[{"id":1},{"id":"1/../evil","bundleID":"b","name":"Evil","blurb":""},{"id":"42","bundleID":"c","name":"New","blurb":""}]}"#
        XCTAssertEqual(StudioAppsFeed.decode(Data(feed.utf8))?.map(\.name), ["New"])
    }

    func testABrokenPageKeepsTheAppInTheList() throws {
        let feed = #"{"apps":[{"id":"42","bundleID":"c","name":"New","blurb":"","detail":{"screenshots":"two"}},{"id":"43","bundleID":"d","name":"Good","blurb":"","detail":{"features":[{"symbol":"star","title":"A","text":"B"}],"screenshots":2}}]}"#
        let apps = try XCTUnwrap(StudioAppsFeed.decode(Data(feed.utf8)))
        XCTAssertEqual(apps.map(\.name), ["New", "Good"])
        XCTAssertNil(apps[0].detail)
        XCTAssertEqual(apps[1].detail?.features.first?.title, "A")
    }

    func testScreenshotsComeInOrderAndMissingOnesAreLeftOut() async {
        let app = StudioApp(id: "42", bundleID: "c", name: "New", blurb: "", detail: .init(features: [], screenshots: 3))
        Server.answer = (200, "picture")
        let all = await StudioAppsFeed.screenshots(for: app)
        XCTAssertEqual(all.count, 3)
        Server.answer = (404, "")
        let none = await StudioAppsFeed.screenshots(for: app)
        XCTAssertTrue(none.isEmpty)
    }

    func testRegionAndSystemLimitsComeFromTheFeed() throws {
        let feed = #"{"apps":[{"id":"42","bundleID":"c","name":"New","blurb":"","minimumOS":26,"regions":["US"]}]}"#
        let app = try XCTUnwrap(StudioAppsFeed.decode(Data(feed.utf8))?.first)
        XCTAssertTrue(app.isAvailable(region: "US", osVersion: 26))
        XCTAssertFalse(app.isAvailable(region: "TR", osVersion: 26))
        XCTAssertFalse(app.isAvailable(region: "US", osVersion: 18))
    }
}
