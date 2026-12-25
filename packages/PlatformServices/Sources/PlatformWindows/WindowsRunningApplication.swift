import Foundation
import PlatformServices

public struct WindowsProcessRecord: Equatable {
    public var startTime: UInt64
    public var displayName: String?
    public var appUserModelID: String?

    public init(startTime: UInt64, displayName: String? = nil, appUserModelID: String? = nil) {
        self.startTime = startTime
        self.displayName = displayName
        self.appUserModelID = appUserModelID
    }
}

public struct WindowsWindowRecord: Equatable {
    public var handle: UInt
    public var processIdentifier: Int32
    public var appUserModelID: String?
    public var displayName: String?
    public var isEnabled: Bool
    public var isVisible: Bool
    public var isCloaked: Bool
    public var isToolWindow: Bool
    public var isTopLevel: Bool
    public var isMinimized: Bool
    public var isLastActive: Bool

    public init(
        handle: UInt,
        processIdentifier: Int32,
        appUserModelID: String? = nil,
        displayName: String? = nil,
        isEnabled: Bool = true,
        isVisible: Bool = true,
        isCloaked: Bool = false,
        isToolWindow: Bool = false,
        isTopLevel: Bool = true,
        isMinimized: Bool = false,
        isLastActive: Bool = false
    ) {
        self.handle = handle
        self.processIdentifier = processIdentifier
        self.appUserModelID = appUserModelID
        self.displayName = displayName
        self.isEnabled = isEnabled
        self.isVisible = isVisible
        self.isCloaked = isCloaked
        self.isToolWindow = isToolWindow
        self.isTopLevel = isTopLevel
        self.isMinimized = isMinimized
        self.isLastActive = isLastActive
    }

    var canReceiveActivation: Bool {
        handle != 0 && processIdentifier > 0 && isEnabled && isVisible && !isCloaked && !isToolWindow && isTopLevel
    }
}

public protocol WindowsProcessShell: AnyObject {
    var currentProcessIdentifier: Int32 { get }
    func process(_ processIdentifier: Int32) -> WindowsProcessRecord?
    func foregroundWindow() -> WindowsWindowRecord?
    func windows(of processIdentifier: Int32) -> [WindowsWindowRecord]
    func restore(_ handle: UInt) -> Bool
    func focus(_ handle: UInt) -> Bool
}

final class WindowsRunningApplication: DesktopRunningApplication<WindowsWindowRecord> {
    private let shell: WindowsProcessShell
    private let foreground: WindowsWindowRecord?

    init?(processIdentifier: Int32, shell: WindowsProcessShell, foreground: WindowsWindowRecord? = nil) {
        guard processIdentifier > 0, let process = shell.process(processIdentifier),
              foreground.map({ $0.processIdentifier == processIdentifier && $0.handle != 0 }) ?? true else { return nil }
        self.shell = shell
        self.foreground = foreground
        super.init(processIdentifier: processIdentifier, startTime: process.startTime, currentPID: { shell.currentProcessIdentifier }, liveStartTime: { shell.process(processIdentifier)?.startTime })
    }

    private var liveProcess: WindowsProcessRecord? { shell.process(processIdentifier).flatMap { $0.startTime == startTime ? $0 : nil } }
    override var localizedName: String? { foreground?.displayName.flatMap { $0.isEmpty ? nil : $0 } ?? liveProcess?.displayName }
    override var bundleIdentifier: String? { foreground?.appUserModelID.flatMap { $0.isEmpty ? nil : $0 } ?? liveProcess?.appUserModelID }

    override func activationTarget() -> WindowsWindowRecord? {
        let candidates = shell.windows(of: processIdentifier).filter(\.canReceiveActivation)
        if let foreground, let match = candidates.first(where: { $0.handle == foreground.handle && !$0.isMinimized }) { return match }
        let ready = candidates.filter { !$0.isMinimized }, pool = ready.isEmpty ? candidates : ready
        return pool.first(where: \.isLastActive) ?? pool.first
    }

    override func activate(_ window: WindowsWindowRecord) {
        if !window.isMinimized || shell.restore(window.handle) { _ = shell.focus(window.handle) }
    }
}
