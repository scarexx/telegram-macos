import PlatformServices
import XCTest

final class DesktopUnreadBadgeTests: XCTestCase {
    func testSyncParsingDeduplicationRetryCoalescingAndInvalidate() {
        var counts: [Int64] = []
        weak var active: DesktopUnreadBadge<Int64>?
        let badge = DesktopUnreadBadge<Int64> { count, done in
            counts.append(count)
            if counts.count == 2 {
                active?.update("6")
                active?.update("7")
            }
            done(counts.count != 1)
        }
        active = badge
        for label in ["5", "5", "007", "-1", "", "abc", "9223372036854775808", nil] { badge.update(label) }
        badge.update("42")
        badge.update("42")
        badge.invalidate()
        XCTAssertEqual(counts, [5, 5, 7, 0, 42, 42])
    }

    func testAsyncCoalescingStaleAttemptAndRefusal() {
        var sent: [Int32] = []
        var replies: [(Bool) -> Void] = []
        let badge = DesktopUnreadBadge<Int32> { count, done in
            sent.append(count)
            replies.append(done)
        }
        badge.update("2")
        badge.update("4")
        badge.update(nil)
        XCTAssertEqual(sent, [2])
        replies[0](true)
        replies[0](false)
        XCTAssertEqual(sent, [2, 0])
        replies[1](false)
        XCTAssertEqual(sent, [2, 0])
        badge.flush()
        XCTAssertEqual(sent, [2, 0, 0])
        replies[2](true)
        badge.flush()
        XCTAssertEqual(sent, [2, 0, 0])
    }

    func testResetAndInvalidatePreemptActiveAttemptAndReplayOnSameSend() {
        var sent: [Int32] = []
        var replies: [(Bool) -> Void] = []
        weak var active: DesktopUnreadBadge<Int32>?
        var reenter = true
        let badge = DesktopUnreadBadge<Int32> { count, done in
            sent.append(count)
            if reenter {
                reenter = false
                active?.invalidate()
            }
            replies.append(done)
        }
        active = badge
        badge.update("5")
        XCTAssertEqual(sent, [5, 5])
        badge.update("5", reset: true)
        XCTAssertEqual(sent, [5, 5, 5])
        replies[0](true)
        replies[1](false)
        badge.update("6")
        XCTAssertEqual(sent, [5, 5, 5])
        replies[2](true)
        XCTAssertEqual(sent, [5, 5, 5, 6])
    }

    func testSyncFailureDrainsLatestWithoutNestingAndLateCompletionAfterReleaseIsSafe() {
        weak var active: DesktopUnreadBadge<Int32>?
        var sending = false
        var sent: [Int32] = []
        var lateReply: ((Bool) -> Void)?
        do {
            let badge = DesktopUnreadBadge<Int32> { count, done in
                XCTAssertFalse(sending)
                sending = true
                sent.append(count)
                if sent.count == 1 {
                    active?.update("6")
                    active?.update("7")
                    done(false)
                } else {
                    lateReply = done
                }
                sending = false
            }
            active = badge
            badge.update("5")
        }
        XCTAssertNil(active)
        lateReply?(true)
        XCTAssertEqual(sent, [5, 7])
    }
}
