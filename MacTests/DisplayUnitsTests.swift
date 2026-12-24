import CoreGraphics
import XCTest

final class DisplayUnitsTests: XCTestCase {
    private typealias Display = DisplayUnits.Numbered
    private let builtIn = Display(id: 1, unit: 0, vendor: 0x610)
    private let sidecar = Display(id: 12, unit: 4, vendor: 0x6161_706C)

    /// #533: the iPad left, our displays kept 4 and 5, and the iPad came back
    /// on 4 because only three displays were online.
    func testFindsTheSidecarDisplayThatTookOurUnit() {
        let ours = Display(id: 30, unit: 4, vendor: 0x5043)
        let sibling = Display(id: 31, unit: 5, vendor: 0x5043)
        let online = [builtIn, ours, sibling, sidecar]

        XCTAssertEqual(DisplayUnits.sidecarHolder(of: ours.id, in: online), sidecar.id)
        XCTAssertNil(DisplayUnits.sidecarHolder(of: sibling.id, in: online))
    }

    /// Not known to do harm, so nothing is rebuilt for it.
    func testIgnoresARealMonitorOnOurUnit() {
        let ours = Display(id: 30, unit: 4, vendor: 0x5043)
        let monitor = Display(id: 34, unit: 4, vendor: 0x4C2D)

        XCTAssertNil(DisplayUnits.sidecarHolder(of: ours.id, in: [builtIn, ours, monitor]))
        XCTAssertFalse(DisplayUnits.nextUnitIsSidecars(in: [builtIn, ours, monitor]))
    }

    func testIgnoresOurOwnDisplaysAndSpacers() {
        let ours = Display(id: 30, unit: 4, vendor: 0x5043)
        let spacer = Display(id: 32, unit: 4, vendor: 0x5043)

        XCTAssertNil(DisplayUnits.sidecarHolder(of: ours.id, in: [builtIn, ours, spacer]))
    }

    /// A display reads as `UInt32.max` until WindowServer has numbered it.
    func testIgnoresDisplaysNotNumberedYet() {
        let ours = Display(id: 30, unit: .max, vendor: 0x5043)
        let joining = Display(id: 33, unit: .max, vendor: 0x610)

        XCTAssertNil(DisplayUnits.sidecarHolder(of: ours.id, in: [builtIn, ours, joining]))
        XCTAssertNil(DisplayUnits.sidecarHolder(of: 99, in: [builtIn, ours]))
    }

    func testPredictsWhenTheNextNumberIsSidecars() {
        let ours = Display(id: 30, unit: 3, vendor: 0x5043)
        let spacer = Display(id: 32, unit: 4, vendor: 0x5043)

        XCTAssertFalse(DisplayUnits.nextUnitIsSidecars(in: [builtIn, sidecar]))
        XCTAssertTrue(DisplayUnits.nextUnitIsSidecars(in: [builtIn, sidecar, ours]))
        XCTAssertFalse(DisplayUnits.nextUnitIsSidecars(in: [builtIn, sidecar, ours, spacer]))
        XCTAssertFalse(DisplayUnits.nextUnitIsSidecars(in: [builtIn, ours, spacer]))
    }

    /// A clash the rebuild does not clear must not blink the screen forever.
    func testGivesUpOnAClashThatStays() {
        var attempts = DisplayUnits.MoveAttempts()

        for _ in 0..<DisplayUnits.MoveAttempts.most {
            XCTAssertTrue(attempts.allow(for: sidecar.id, online: [1, sidecar.id]))
        }
        for _ in 0..<100 { XCTAssertFalse(attempts.allow(for: sidecar.id, online: [1, sidecar.id])) }
        XCTAssertTrue(attempts.allow(for: 13, online: [1, sidecar.id, 13]), "another display is another clash")
        XCTAssertFalse(attempts.allow(for: sidecar.id, online: [1, sidecar.id, 13]))
    }

    func testADisplayThatCameBackIsTriedAgain() {
        var attempts = DisplayUnits.MoveAttempts()
        for _ in 0..<DisplayUnits.MoveAttempts.most { _ = attempts.allow(for: 12, online: [1, 12]) }

        XCTAssertTrue(attempts.allow(for: 13, online: [1, 13]))   // 12 left
        XCTAssertTrue(attempts.allow(for: 12, online: [1, 12]))
    }
}
