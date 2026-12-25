import Foundation

open class DesktopRunningApplication<Target>: PlatformRunningApplication {
    public let processIdentifier: Int32
    public let startTime: UInt64
    private let currentPID: () -> Int32
    private let liveStartTime: () -> UInt64?

    public init?(processIdentifier: Int32, startTime: UInt64, currentPID: @escaping () -> Int32, liveStartTime: @escaping () -> UInt64?) {
        guard processIdentifier > 0 else { return nil }
        (self.processIdentifier, self.startTime, self.currentPID, self.liveStartTime) = (processIdentifier, startTime, currentPID, liveStartTime)
    }

    open var localizedName: String? { nil }
    open var bundleIdentifier: String? { nil }
    open func activationTarget() -> Target? { nil }
    open func activate(_ target: Target) {}

    public var isCurrent: Bool { processIdentifier == currentPID() }
    public var isTerminated: Bool { liveStartTime() != startTime }
    public var canActivate: Bool { !isTerminated && activationTarget() != nil }
    public func activate() { if !isTerminated, let target = activationTarget() { activate(target) } }
}
