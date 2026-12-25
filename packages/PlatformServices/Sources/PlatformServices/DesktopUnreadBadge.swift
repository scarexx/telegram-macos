package final class DesktopUnreadBadge<Count: FixedWidthInteger & SignedInteger> {
    package typealias Completion = (Bool) -> Void
    private final class Attempt {}

    private let send: (Count, @escaping Completion) -> Void
    private var active: Attempt?
    private var sending = false
    private var delivered: Count?
    private var desired: Count = 0

    package init(send: @escaping (Count, @escaping Completion) -> Void) {
        self.send = send
    }

    package func update(_ label: String?, reset: Bool = false) {
        if reset { (active, delivered) = (nil, nil) }
        desired = max(0, label.flatMap(Count.init) ?? 0)
        flush()
    }

    package func invalidate() {
        (active, delivered) = (nil, nil)
        flush()
    }

    package func flush() {
        guard !sending else { return }
        sending = true
        defer { sending = false }
        while active == nil && delivered != desired {
            let attempt = Attempt(), value = desired
            var refused = false
            active = attempt
            send(value) { [weak self] accepted in
                guard let self, self.active === attempt else { return }
                (self.active, self.delivered, refused) = (nil, accepted ? value : nil, !accepted)
                if self.desired != value { self.flush() }
            }
            if refused, desired == value { break }
        }
    }
}
