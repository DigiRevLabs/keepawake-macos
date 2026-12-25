import Foundation
import Observation

@MainActor
@Observable
public final class KeepAwakeController {
    public private(set) var isAwake: Bool = false
    public private(set) var activePreset: AwakeDurationPreset = .hour1
    public var sleepMode: SleepPreventionMode = .displayAndSystem {
        didSet {
            if isAwake && oldValue != sleepMode {
                reacquireAssertion()
            }
        }
    }
    public var batteryGuard: BatteryGuardThreshold = .percent20
    public var onlyWhilePluggedIn: Bool = false
    public var customMinutes: Int = 45
    public private(set) var startedAt: Date? = nil
    public private(set) var endDate: Date? = nil
    public private(set) var remainingSeconds: TimeInterval? = nil
    public private(set) var battery: BatterySnapshot = .desktopAC
    public private(set) var lastStopReason: AwakeStopReason? = nil
    public private(set) var activeSessionElapsed: TimeInterval = 0

    private let powerBackend: any PowerAssertionBackend
    private let batteryProvider: any BatteryStateProvider
    private var activeAssertionID: UInt32? = nil
    private var tickTimer: Timer?

    public init(
        powerBackend: any PowerAssertionBackend = IOKitPowerAssertionBackend(),
        batteryProvider: any BatteryStateProvider = IOKitBatteryProvider(),
        startTicker: Bool = true
    ) {
        self.powerBackend = powerBackend
        self.batteryProvider = batteryProvider
        self.battery = batteryProvider.readSnapshot()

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
        lastStopReason = nil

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
            } else {
                remainingSeconds = rem
            }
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
