import CoreGraphics
import XCTest

final class DisplayUnitsTests: XCTestCase {
    private typealias Display = DisplayUnits.Numbered
    private let builtIn = Display(id: 1, unit: 0, vendor: 0x610)
    private let sidecar = Display(id: 12, unit: 4, vendor: 0x6161_706C)

    /// #533: the iPad left, our displays kept 4 and 5, and the iPad came back
    /// on 4 because only three displays were online.
    func testFindsForeignDisplayThatTookOurUnit() {
        let ours = Display(id: 30, unit: 4, vendor: DisplayUnits.ourVendor)
        let sibling = Display(id: 31, unit: 5, vendor: DisplayUnits.ourVendor)
        let online = [builtIn, ours, sibling, sidecar]

        XCTAssertEqual(DisplayUnits.foreignHolder(of: ours.id, in: online), sidecar.id)
        XCTAssertNil(DisplayUnits.foreignHolder(of: sibling.id, in: online))
    }

    func testIgnoresOurOwnDisplaysAndSpacers() {
        let ours = Display(id: 30, unit: 4, vendor: DisplayUnits.ourVendor)
        let spacer = Display(id: 32, unit: 4, vendor: DisplayUnits.ourVendor)

        XCTAssertNil(DisplayUnits.foreignHolder(of: ours.id, in: [builtIn, ours, spacer]))
    }

    /// A display reads as `UInt32.max` until WindowServer has numbered it.
    func testIgnoresDisplaysNotNumberedYet() {
        let ours = Display(id: 30, unit: .max, vendor: DisplayUnits.ourVendor)
        let joining = Display(id: 33, unit: .max, vendor: 0x610)

        XCTAssertNil(DisplayUnits.foreignHolder(of: ours.id, in: [builtIn, ours, joining]))
        XCTAssertNil(DisplayUnits.foreignHolder(of: 99, in: [builtIn, ours]))
    }

    func testPredictsWhenTheNextNumberIsForeign() {
        let ours = Display(id: 30, unit: 3, vendor: DisplayUnits.ourVendor)
        let spacer = Display(id: 32, unit: 4, vendor: DisplayUnits.ourVendor)

        XCTAssertFalse(DisplayUnits.nextUnitIsForeign(in: [builtIn, sidecar]))
        XCTAssertTrue(DisplayUnits.nextUnitIsForeign(in: [builtIn, sidecar, ours]))
        XCTAssertFalse(DisplayUnits.nextUnitIsForeign(in: [builtIn, sidecar, ours, spacer]))
        XCTAssertFalse(DisplayUnits.nextUnitIsForeign(in: [builtIn, ours, spacer]))
    }

    func testMoveLimitStopsARecurringClashAndRecovers() {
        var limit = DisplayUnits.MoveLimit()
        let t0 = Date(timeIntervalSinceReferenceDate: 0)

        for i in 0..<DisplayUnits.MoveLimit.moves { XCTAssertTrue(limit.allow(now: t0 + Double(i))) }
        XCTAssertFalse(limit.allow(now: t0 + 10))
        XCTAssertTrue(limit.allow(now: t0 + DisplayUnits.MoveLimit.window))
    }
}
