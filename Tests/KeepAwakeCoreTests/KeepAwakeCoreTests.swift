import Foundation
import Testing
@testable import KeepAwakeCore

private final class MockPowerBackend: PowerAssertionBackend, @unchecked Sendable {
    private let lock = NSLock()
    var nextID: UInt32 = 100
    var activeIDs: [UInt32: SleepPreventionMode] = [:]
    var releasedIDs: [UInt32] = []

    func acquire(mode: SleepPreventionMode, reason: String) -> UInt32? {
        lock.lock()
        defer { lock.unlock() }
        let id = nextID
        nextID += 1
        activeIDs[id] = mode
        return id
    }

    func release(assertionID: UInt32) {
        lock.lock()
        defer { lock.unlock() }
        activeIDs.removeValue(forKey: assertionID)
        releasedIDs.append(assertionID)
    }
}

private final class MockBatteryProvider: BatteryStateProvider, @unchecked Sendable {
    private let lock = NSLock()
    var snapshot: BatterySnapshot

    init(snapshot: BatterySnapshot) {
        self.snapshot = snapshot
    }

    func set(_ next: BatterySnapshot) {
        lock.lock()
        snapshot = next
        lock.unlock()
    }

    func readSnapshot() -> BatterySnapshot {
        lock.lock()
        defer { lock.unlock() }
        return snapshot
    }
}

struct KeepAwakeCoreTests {
    @Test func formatsCountdownsAndCompactLabels() {
        #expect(KeepAwakeFormatters.formatCountdown(90) == "01:30")
        #expect(KeepAwakeFormatters.formatCountdown(3661) == "1:01:01")
        #expect(KeepAwakeFormatters.formatMenuBarCompact(45) == "45s")
        #expect(KeepAwakeFormatters.formatMenuBarCompact(1800) == "30m")
        #expect(KeepAwakeFormatters.formatMenuBarCompact(5400) == "1h30m")
    }

    @MainActor
    @Test func timerExpiresAndExtendsAccurately() {
        let power = MockPowerBackend()
        let battery = MockBatteryProvider(snapshot: .desktopAC)
        let ctrl = KeepAwakeController(powerBackend: power, batteryProvider: battery, startTicker: false)

        let t0 = Date(timeIntervalSince1970: 1_700_000_000)
        #expect(ctrl.activate(preset: .minutes30, now: t0) == true)
        #expect(ctrl.isAwake == true)
        #expect(power.activeIDs.count == 1)

        ctrl.tick(now: t0.addingTimeInterval(600))
        #expect(ctrl.isAwake == true)
        #expect(Int(ctrl.remainingSeconds ?? 0) == 1200)

        // Extend by +15m (900s) -> 2100s remaining
        ctrl.extend(byMinutes: 15, now: t0.addingTimeInterval(600))
        #expect(Int(ctrl.remainingSeconds ?? 0) == 2100)

        // Expire past endDate
        ctrl.tick(now: t0.addingTimeInterval(2705))
        #expect(ctrl.isAwake == false)
        #expect(ctrl.lastStopReason == .timerExpired)
        #expect(power.activeIDs.isEmpty)
    }

    @MainActor
    @Test func batteryGuardAutoReleasesBelowThresholdOnBatteryOnly() {
        let power = MockPowerBackend()
        let battery = MockBatteryProvider(
            snapshot: BatterySnapshot(hasBattery: true, percentage: 18, isPluggedIn: true, isCharging: true)
        )
        let ctrl = KeepAwakeController(powerBackend: power, batteryProvider: battery, startTicker: false)
        ctrl.batteryGuard = .percent20

        let t0 = Date(timeIntervalSince1970: 1_700_000_000)
        // Plugged in at 18% -> allowed!
        #expect(ctrl.activate(preset: .indefinite, now: t0) == true)
        #expect(ctrl.isAwake == true)

        // Unplugged at 18% -> must auto-pause and release assertion!
        battery.set(BatterySnapshot(hasBattery: true, percentage: 18, isPluggedIn: false, isCharging: false))
        ctrl.tick(now: t0.addingTimeInterval(5))
        #expect(ctrl.isAwake == false)
        #expect(ctrl.lastStopReason == .batteryGuard(threshold: 20, actual: 18))
        #expect(power.activeIDs.isEmpty)
    }

    @MainActor
    @Test func switchingModeReacquiresAssertionCleanly() {
        let power = MockPowerBackend()
        let battery = MockBatteryProvider(snapshot: .desktopAC)
        let ctrl = KeepAwakeController(powerBackend: power, batteryProvider: battery, startTicker: false)

        #expect(ctrl.activate(preset: .hour1) == true)
        #expect(power.activeIDs.values.first == .displayAndSystem)

        ctrl.sleepMode = .systemOnly
        #expect(power.activeIDs.count == 1)
        #expect(power.activeIDs.values.first == .systemOnly)
        #expect(power.releasedIDs.count == 1)

        ctrl.deactivate()
        #expect(power.activeIDs.isEmpty)
    }

    @Test func realIOKitAssertionAcquiresAndReleasesCleanly() {
        let backend = IOKitPowerAssertionBackend()
        let id = backend.acquire(mode: .systemOnly, reason: "KeepAwake Unit Test")
        #expect(id != nil)
        if let id {
            backend.release(assertionID: id)
        }
    }
}
