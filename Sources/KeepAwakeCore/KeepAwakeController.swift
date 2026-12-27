import Combine
import Foundation

@MainActor
public final class KeepAwakeController: ObservableObject {
    @Published public private(set) var isAwake: Bool = false
    @Published public private(set) var activePreset: AwakeDurationPreset = .hour1
    @Published public var sleepMode: SleepPreventionMode = .displayAndSystem {
        didSet {
            if isAwake && oldValue != sleepMode {
                reacquireAssertion()
            }
        }
    }
    @Published public var batteryGuard: BatteryGuardThreshold = .percent20
    @Published public var onlyWhilePluggedIn: Bool = false
    @Published public var customMinutes: Int = 45
    @Published public private(set) var startedAt: Date? = nil
    @Published public private(set) var endDate: Date? = nil
    @Published public private(set) var remainingSeconds: TimeInterval? = nil
    @Published public private(set) var battery: BatterySnapshot = .desktopAC
    @Published public private(set) var lastStopReason: AwakeStopReason? = nil
    @Published public private(set) var activeSessionElapsed: TimeInterval = 0

    // Smart Mouse Jiggler state
    @Published public var jigglerEnabled: Bool = false {
        didSet {
            if persistSettings {
                UserDefaults.standard.set(jigglerEnabled, forKey: Self.jigglerEnabledKey)
            }
            refreshJigglerPermission()
        }
    }
    @Published public var jigglerInterval: JigglerInterval = .seconds60 {
        didSet {
            if persistSettings {
                UserDefaults.standard.set(jigglerInterval.rawValue, forKey: Self.jigglerIntervalKey)
            }
        }
    }
    @Published public var jigglerStyle: JigglerStyle = .subtle {
        didSet {
            if persistSettings {
                UserDefaults.standard.set(jigglerStyle.rawValue, forKey: Self.jigglerStyleKey)
            }
        }
    }
    @Published public var jigglerOnlyWhenIdle: Bool = true {
        didSet {
            if persistSettings {
                UserDefaults.standard.set(jigglerOnlyWhenIdle, forKey: Self.jigglerIdleOnlyKey)
            }
        }
    }
    @Published public private(set) var jigglerHasPermission: Bool = true
    @Published public private(set) var jiggleCountSession: Int = 0
    @Published public private(set) var lastJiggleAt: Date? = nil

    private let powerBackend: any PowerAssertionBackend
    private let batteryProvider: any BatteryStateProvider
    private let jigglerBackend: any MouseJigglerBackend
    private let persistSettings: Bool
    private var activeAssertionID: UInt32? = nil
    private var tickTimer: Timer?

    private static let jigglerEnabledKey = "keepawake.jiggler.enabled"
    private static let jigglerIntervalKey = "keepawake.jiggler.interval"
    private static let jigglerStyleKey = "keepawake.jiggler.style"
    private static let jigglerIdleOnlyKey = "keepawake.jiggler.onlyWhenIdle"

    public init(
        powerBackend: any PowerAssertionBackend = IOKitPowerAssertionBackend(),
        batteryProvider: any BatteryStateProvider = IOKitBatteryProvider(),
        jigglerBackend: any MouseJigglerBackend = CoreGraphicsMouseJigglerBackend(),
        startTicker: Bool = true,
        persistSettings: Bool = true
    ) {
        self.powerBackend = powerBackend
        self.batteryProvider = batteryProvider
        self.jigglerBackend = jigglerBackend
        self.persistSettings = persistSettings
        self.battery = batteryProvider.readSnapshot()
        self.jigglerHasPermission = jigglerBackend.hasPermission()

        if persistSettings {
            self.jigglerEnabled = UserDefaults.standard.bool(forKey: Self.jigglerEnabledKey)
            let savedInt = UserDefaults.standard.integer(forKey: Self.jigglerIntervalKey)
            if let interval = JigglerInterval(rawValue: savedInt) {
                self.jigglerInterval = interval
            }
            if let rawStyle = UserDefaults.standard.string(forKey: Self.jigglerStyleKey),
               let style = JigglerStyle(rawValue: rawStyle) {
                self.jigglerStyle = style
            }
            if UserDefaults.standard.object(forKey: Self.jigglerIdleOnlyKey) != nil {
                self.jigglerOnlyWhenIdle = UserDefaults.standard.bool(forKey: Self.jigglerIdleOnlyKey)
            }
        }

        if startTicker {
            startBackgroundTicker()
        }
    }

    public var progress: Double {
        guard isAwake, let startedAt, let endDate else { return isAwake ? 1.0 : 0.0 }
        let total = endDate.timeIntervalSince(startedAt)
        guard total > 0 else { return 0 }
        let rem = max(0, remainingSeconds ?? 0)
        return min(1.0, max(0.0, rem / total))
    }

    public var menuBarStatusText: String? {
        guard isAwake else { return nil }
        if let remainingSeconds {
            return KeepAwakeFormatters.formatMenuBarCompact(remainingSeconds)
        }
        return "∞"
    }

    @discardableResult
    public func activate(preset: AwakeDurationPreset, now: Date = Date()) -> Bool {
        activePreset = preset
        return activate(durationSeconds: preset.durationSeconds, now: now)
    }

    @discardableResult
    public func activateCustom(minutes: Int, now: Date = Date()) -> Bool {
        let clamped = min(720, max(1, minutes))
        customMinutes = clamped
        activePreset = .indefinite
        return activate(durationSeconds: TimeInterval(clamped * 60), now: now)
    }

    @discardableResult
    public func activate(durationSeconds: TimeInterval?, now: Date = Date()) -> Bool {
        refreshBattery()

        if let guardFailure = checkPowerGuards() {
            lastStopReason = guardFailure
            deactivate(reason: guardFailure)
            return false
        }

        releaseCurrentAssertion()
        guard let assertionID = powerBackend.acquire(
            mode: sleepMode,
            reason: "KeepAwake by DigiRevLabs (\(sleepMode.title))"
        ) else {
            return false
        }

        activeAssertionID = assertionID
        isAwake = true
        startedAt = now
        activeSessionElapsed = 0
        jiggleCountSession = 0
        lastJiggleAt = nil
        lastStopReason = nil
        refreshJigglerPermission()

        if let durationSeconds {
            endDate = now.addingTimeInterval(durationSeconds)
            remainingSeconds = durationSeconds
        } else {
            endDate = nil
            remainingSeconds = nil
        }
        return true
    }

    public func toggle(now: Date = Date()) {
        if isAwake {
            deactivate(reason: .manual)
        } else {
            _ = activate(preset: activePreset, now: now)
        }
    }

    public func extend(byMinutes minutes: Int, now: Date = Date()) {
        guard isAwake else {
            _ = activate(durationSeconds: TimeInterval(minutes * 60), now: now)
            return
        }
        let addSeconds = TimeInterval(minutes * 60)
        if let currentEnd = endDate {
            let newEnd = max(now, currentEnd).addingTimeInterval(addSeconds)
            endDate = newEnd
            remainingSeconds = newEnd.timeIntervalSince(now)
        } else {
            endDate = now.addingTimeInterval(addSeconds)
            remainingSeconds = addSeconds
        }
    }

    public func deactivate(reason: AwakeStopReason = .manual) {
        releaseCurrentAssertion()
        isAwake = false
        startedAt = nil
        endDate = nil
        remainingSeconds = nil
        activeSessionElapsed = 0
        lastStopReason = reason
    }

    public func tick(now: Date = Date()) {
        refreshBattery()
        guard isAwake else { return }

        if let startedAt {
            activeSessionElapsed = max(0, now.timeIntervalSince(startedAt))
        }

        if let guardFailure = checkPowerGuards() {
            deactivate(reason: guardFailure)
            return
        }

        if let endDate {
            let rem = endDate.timeIntervalSince(now)
            if rem <= 0 {
                deactivate(reason: .timerExpired)
                return
            } else {
                remainingSeconds = rem
            }
        }

        evaluateMouseJiggler(now: now)
    }

    public func refreshJigglerPermission() {
        jigglerHasPermission = jigglerBackend.hasPermission()
    }

    public func requestJigglerPermission() {
        jigglerBackend.requestPermission()
        refreshJigglerPermission()
    }

    @discardableResult
    public func testJiggleNow(now: Date = Date()) -> Bool {
        refreshJigglerPermission()
        let ok = jigglerBackend.performJiggle(style: jigglerStyle)
        if ok {
            jiggleCountSession += 1
            lastJiggleAt = now
        }
        return ok
    }

    private func evaluateMouseJiggler(now: Date) {
        guard isAwake, jigglerEnabled else { return }

        let anchor = lastJiggleAt ?? startedAt ?? now
        let elapsedSinceAnchor = now.timeIntervalSince(anchor)
        guard elapsedSinceAnchor >= jigglerInterval.seconds else { return }

        if jigglerOnlyWhenIdle {
            let userIdle = jigglerBackend.secondsSinceLastUserInput()
            // Never fight the user if they moved mouse or typed recently
            guard userIdle >= jigglerInterval.seconds else { return }
        }

        refreshJigglerPermission()
        if jigglerBackend.performJiggle(style: jigglerStyle) {
            jiggleCountSession += 1
            lastJiggleAt = now
        }
    }

    public func refreshBattery() {
        battery = batteryProvider.readSnapshot()
    }

    private func checkPowerGuards() -> AwakeStopReason? {
        if onlyWhilePluggedIn && battery.hasBattery && !battery.isPluggedIn {
            return .unpluggedGuard
        }
        if batteryGuard != .off,
           battery.hasBattery,
           !battery.isPluggedIn,
           let pct = battery.percentage,
           pct <= batteryGuard.rawValue {
            return .batteryGuard(threshold: batteryGuard.rawValue, actual: pct)
        }
        return nil
    }

    private func reacquireAssertion() {
        releaseCurrentAssertion()
        activeAssertionID = powerBackend.acquire(
            mode: sleepMode,
            reason: "KeepAwake by DigiRevLabs (\(sleepMode.title))"
        )
        if activeAssertionID == nil {
            isAwake = false
        }
    }

    private func releaseCurrentAssertion() {
        if let id = activeAssertionID {
            powerBackend.release(assertionID: id)
            activeAssertionID = nil
        }
    }

    private func startBackgroundTicker() {
        tickTimer?.invalidate()
        tickTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tick(now: Date())
            }
        }
    }
}

