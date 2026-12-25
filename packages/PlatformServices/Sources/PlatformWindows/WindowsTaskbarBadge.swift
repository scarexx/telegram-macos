import PlatformServices

public protocol WindowsTaskbarBadgeHost: WindowsApplicationHost {
    var taskbarBadge: WindowsTaskbarBadge { get }
}

public extension WindowsTaskbarBadgeHost {
    var badge: String? {
        get { taskbarBadge.label }
        set { taskbarBadge.update(newValue) }
    }
}

public enum WindowsBadgeNotification: Equatable {
    case update(xml: String)
    case clear
}

public struct WindowsTaskbarOverlay: Equatable {
    public let text: String
    public let accessibilityDescription: String
}

public final class WindowsTaskbarBadge {
    public typealias Completion = (Bool) -> Void
    private let badge: DesktopUnreadBadge<Int32>
    public private(set) var label: String?

    public init(badgeUpdater: @escaping (WindowsBadgeNotification, @escaping Completion) -> Void) {
        badge = DesktopUnreadBadge { count, done in
            badgeUpdater(count == 0 ? .clear : .update(xml: "<badge value=\"\(count)\"/>"), done)
        }
    }

    public init(describeUnread: @escaping (Int32) -> String,
                setOverlayIcon: @escaping (WindowsTaskbarOverlay?, @escaping Completion) -> Void) {
        badge = DesktopUnreadBadge { count, done in
            let overlay = count == 0 ? nil : WindowsTaskbarOverlay(
                text: count > 99 ? "99+" : String(count),
                accessibilityDescription: describeUnread(count)
            )
            setOverlayIcon(overlay, done)
        }
    }

    public func update(_ label: String?) {
        let reset = label == self.label
        self.label = label
        badge.update(label, reset: reset)
    }

    public func taskbarButtonCreated() { update(label) }
    public func flush() { badge.flush() }
}
