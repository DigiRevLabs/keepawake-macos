import ApplicationServices
import CoreGraphics
import Foundation
import IOKit.ps
import IOKit.pwr_mgt

public protocol PowerAssertionBackend: Sendable {
    func acquire(mode: SleepPreventionMode, reason: String) -> UInt32?
    func release(assertionID: UInt32)
}

public protocol BatteryStateProvider: Sendable {
    func readSnapshot() -> BatterySnapshot
}

public protocol MouseJigglerBackend: Sendable {
    func hasPermission() -> Bool
    func requestPermission()
    func secondsSinceLastUserInput() -> TimeInterval
    @discardableResult
    func performJiggle(style: JigglerStyle) -> Bool
}

public struct CoreGraphicsMouseJigglerBackend: MouseJigglerBackend {
    public init() {}

    public func hasPermission() -> Bool {
        CGPreflightPostEventAccess()
    }

    public func requestPermission() {
        _ = CGRequestPostEventAccess()
    }

    public func secondsSinceLastUserInput() -> TimeInterval {
        let mouseIdle = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .mouseMoved)
        let keyIdle = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .keyDown)
        let clickIdle = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .leftMouseDown)
        let scrollIdle = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .scrollWheel)
        return min(mouseIdle, min(keyIdle, min(clickIdle, scrollIdle)))
    }

    @discardableResult
    public func performJiggle(style: JigglerStyle) -> Bool {
        guard let currentPos = CGEvent(source: nil)?.location else { return false }

        let offsets: [(CGFloat, CGFloat)] = switch style {
        case .subtle:
            [(1, 0), (0, 0)]
        case .zenPulse:
            [(4, 0), (4, 3), (0, 3), (0, 0)]
        }

        let source = CGEventSource(stateID: .hidSystemState)
        for (dx, dy) in offsets {
            let target = CGPoint(x: currentPos.x + dx, y: currentPos.y + dy)
            guard let ev = CGEvent(
                mouseEventSource: source,
                mouseType: .mouseMoved,
                mouseCursorPosition: target,
                mouseButton: .left
            ) else {
                return false
            }
            ev.post(tap: .cghidEventTap)
            if style == .zenPulse {
                usleep(18_000)
            }
        }
        return true
    }
}

public struct IOKitPowerAssertionBackend: PowerAssertionBackend {
    public init() {}

    public func acquire(mode: SleepPreventionMode, reason: String) -> UInt32? {
        let assertionType: CFString = switch mode {
        case .displayAndSystem:
            kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString
        case .systemOnly:
            kIOPMAssertionTypePreventUserIdleSystemSleep as CFString
        }

        var assertionID: IOPMAssertionID = 0
        let result = IOPMAssertionCreateWithName(
            assertionType,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            reason as CFString,
            &assertionID
        )
        return result == kIOReturnSuccess ? assertionID : nil
    }

    public func release(assertionID: UInt32) {
        IOPMAssertionRelease(assertionID)
    }
}

public struct IOKitBatteryProvider: BatteryStateProvider {
    public init() {}

    public func readSnapshot() -> BatterySnapshot {
        guard let blob = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(blob)?.takeRetainedValue() as? [CFTypeRef],
              !list.isEmpty else {
            return .desktopAC
        }

        for ps in list {
            guard let desc = IOPSGetPowerSourceDescription(blob, ps)?.takeUnretainedValue() as? [String: Any] else {
                continue
            }
            let type = desc[kIOPSTypeKey as String] as? String
            if type == kIOPSInternalBatteryType as String || desc[kIOPSCurrentCapacityKey as String] != nil {
                let current = desc[kIOPSCurrentCapacityKey as String] as? Int
                let maxCap = desc[kIOPSMaxCapacityKey as String] as? Int
                let pct: Int? = if let current, let maxCap, maxCap > 0 {
                    Int((Double(current) / Double(maxCap) * 100.0).rounded())
                } else {
                    current
                }
                let powerState = desc[kIOPSPowerSourceStateKey as String] as? String
                let isPluggedIn = (powerState == kIOPSACPowerValue as String)
                let isCharging = (desc[kIOPSIsChargingKey as String] as? Bool) ?? false
                let rawMinutes = desc[kIOPSTimeToEmptyKey as String] as? Int
                let validMinutes = (rawMinutes != nil && rawMinutes! > 0 && rawMinutes! < 6000) ? rawMinutes : nil

                return BatterySnapshot(
                    hasBattery: true,
                    percentage: pct,
                    isPluggedIn: isPluggedIn,
                    isCharging: isCharging,
                    minutesRemaining: validMinutes
                )
            }
        }

        return .desktopAC
    }
}

