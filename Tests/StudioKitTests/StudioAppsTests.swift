import UIKit
import XCTest
@testable import StudioKit

final class StudioAppsTests: XCTestCase {
    private func names(than bundleID: String? = nil, region: String?, osVersion: Int) -> [String] {
        StudioApps.others(than: bundleID, region: region, osVersion: osVersion).map(\.name)
    }

    func testRunningAppIsLeftOut() {
        let names = names(than: "com.as.tvre.ios", region: "US", osVersion: 26)
        XCTAssertFalse(names.contains("AS Remote"))
        XCTAssertEqual(names.count, StudioApps.all.count - 1)
    }

    func testNamewiseShowsOnlyInTheUS() {
        XCTAssertTrue(names(region: "US", osVersion: 26).contains("Namewise"))
        XCTAssertFalse(names(region: "TR", osVersion: 26).contains("Namewise"))
        XCTAssertFalse(names(region: nil, osVersion: 26).contains("Namewise"))
        XCTAssertTrue(names(region: "TR", osVersion: 26).contains("Lightly"))
    }

    func testAppsThatNeedIOS26AreHiddenBelowIt() {
        let names = names(region: "US", osVersion: 18)
        XCTAssertTrue(Set(names).isDisjoint(with: ["FamilyBrief", "Lightly", "Namewise"]))
        XCTAssertTrue(names.contains("AS Cleaner"))
    }

    func testIdsAreUniqueAndEveryAppHasAnIcon() {
        XCTAssertEqual(Set(StudioApps.all.map(\.id)).count, StudioApps.all.count)
        XCTAssertEqual(Set(StudioApps.all.map(\.bundleID)).count, StudioApps.all.count)
        for app in StudioApps.all {
            XCTAssertNotNil(UIImage(named: app.iconName, in: .studioKit, with: nil), "\(app.name) has no icon")
        }
    }
}
