import PlatformServices
import XCTest

final class DesktopRunningApplicationTests: XCTestCase {
    private final class StubApplication: DesktopRunningApplication<Int> {
        var target: Int?
        var targetLookups = 0
        var activated: [Int] = []

        override func activationTarget() -> Int? {
            targetLookups += 1
            return target
        }

        override func activate(_ target: Int) {
            activated.append(target)
        }
    }

    func testRejectsNonPositiveProcessIdentifiers() {
        for pid: Int32 in [-10, 0] {
            XCTAssertNil(DesktopRunningApplication<Int>(processIdentifier: pid, startTime: 1, currentPID: { 1 }, liveStartTime: { 1 }))
        }
    }

    func testCurrentProcessTracksLivePID() throws {
        var currentPID: Int32 = 42
        let app = try XCTUnwrap(DesktopRunningApplication<Int>(processIdentifier: 42, startTime: 7, currentPID: { currentPID }, liveStartTime: { 7 }))
        XCTAssertTrue(app.isCurrent)
        currentPID = 99
        XCTAssertFalse(app.isCurrent)
    }

    func testTerminationDetectsExitAndRecycledPID() throws {
        var liveStart: UInt64? = 7
        let app = try XCTUnwrap(StubApplication(processIdentifier: 42, startTime: 7, currentPID: { 1 }, liveStartTime: { liveStart }))
        XCTAssertFalse(app.isTerminated)
        liveStart = 8
        XCTAssertTrue(app.isTerminated)
        liveStart = nil
        XCTAssertTrue(app.isTerminated)
        liveStart = 7
        XCTAssertFalse(app.isTerminated)
    }

    func testActivationRequiresLiveProcessAndTarget() throws {
        var liveStart: UInt64? = 7
        let app = try XCTUnwrap(StubApplication(processIdentifier: 42, startTime: 7, currentPID: { 1 }, liveStartTime: { liveStart }))
        XCTAssertNil(app.localizedName)
        XCTAssertNil(app.bundleIdentifier)
        XCTAssertFalse(app.canActivate)
        app.activate()
        XCTAssertEqual(app.activated, [])

        app.target = 101
        XCTAssertTrue(app.canActivate)
        app.activate()
        XCTAssertEqual(app.activated, [101])

        let lookupsBeforeTermination = app.targetLookups
        liveStart = 8
        XCTAssertFalse(app.canActivate)
        app.activate()
        XCTAssertEqual(app.targetLookups, lookupsBeforeTermination)
        XCTAssertEqual(app.activated, [101])
    }

    func testDefaultBaseHasNoMetadataOrActivationTarget() throws {
        let app = try XCTUnwrap(DesktopRunningApplication<Int>(processIdentifier: 5, startTime: 1, currentPID: { 5 }, liveStartTime: { 1 }))
        XCTAssertNil(app.localizedName)
        XCTAssertNil(app.bundleIdentifier)
        XCTAssertNil(app.activationTarget())
        XCTAssertFalse(app.canActivate)
        app.activate()
    }
}
