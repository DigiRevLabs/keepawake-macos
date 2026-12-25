import Foundation

public enum AwakeDurationPreset: String, CaseIterable, Codable, Sendable, Identifiable {
    case minutes15
    case minutes30
    case hour1
    case hours3
    case indefinite

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .minutes15: return "15m"
        case .minutes30: return "30m"
        case .hour1: return "1h"
        case .hours3: return "3h"
        case .indefinite: return "Indefinite"
        }
    }

    public var shortLabel: String {
        switch self {
        case .minutes15: return "15m"
        case .minutes30: return "30m"
        case .hour1: return "1h"
        case .hours3: return "3h"
        case .indefinite: return "∞"
        }
    }

    public var durationSeconds: TimeInterval? {
        switch self {
        case .minutes15: return 15 * 60
        case .minutes30: return 30 * 60
        case .hour1: return 60 * 60
        case .hours3: return 3 * 60 * 60
        case .indefinite: return nil
        }
    }
}

public enum SleepPreventionMode: String, CaseIterable, Codable, Sendable, Identifiable {
    case displayAndSystem
    case systemOnly

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .displayAndSystem: return "Keep Display On"
        case .systemOnly: return "Allow Display Dim"
        }
    }

    public var subtitle: String {
        switch self {
        case .displayAndSystem: return "Presentations, reading & live dashboards"
        case .systemOnly: return "Builds, renders & downloads while screen sleeps"
        }
    }
}

public enum BatteryGuardThreshold: Int, CaseIterable, Codable, Sendable, Identifiable {
    case off = 0
    case percent15 = 15
    case percent20 = 20
    case percent30 = 30

    public var id: Int { rawValue }

    public var label: String {
        self == .off ? "Off" : "\(rawValue)%"
    }
}

public enum JigglerInterval: Int, CaseIterable, Codable, Sendable, Identifiable {
    case seconds15 = 15
    case seconds30 = 30
    case seconds60 = 60
    case minutes3 = 180
    case minutes5 = 300

    public var id: Int { rawValue }

    public var label: String {
        switch self {
        case .seconds15: return "15s"
        case .seconds30: return "30s"
        case .seconds60: return "60s"
        case .minutes3: return "3m"
        case .minutes5: return "5m"
        }
    }

    public var seconds: TimeInterval {
        TimeInterval(rawValue)
    }
}

public enum JigglerStyle: String, CaseIterable, Codable, Sendable, Identifiable {
    case subtle
    case zenPulse

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .subtle: return "Subtle (1px)"
        case .zenPulse: return "Zen Pulse"
        }
    }
}

public struct BatterySnapshot: Sendable, Equatable {
    public let hasBattery: Bool
    public let percentage: Int?
    public let isPluggedIn: Bool
    public let isCharging: Bool
    public let minutesRemaining: Int?

    public init(
        hasBattery: Bool,
        percentage: Int?,
        isPluggedIn: Bool,
        isCharging: Bool,
        minutesRemaining: Int? = nil
    ) {
        self.hasBattery = hasBattery
        self.percentage = percentage
        self.isPluggedIn = isPluggedIn
        self.isCharging = isCharging
        self.minutesRemaining = minutesRemaining
    }

    public static let desktopAC = BatterySnapshot(
        hasBattery: false,
        percentage: nil,
        isPluggedIn: true,
        isCharging: false,
        minutesRemaining: nil
    )
}

public enum AwakeStopReason: Sendable, Equatable {
    case manual
    case timerExpired
    case batteryGuard(threshold: Int, actual: Int)
    case unpluggedGuard

    public var message: String {
        switch self {
        case .manual: return "Sleep prevention stopped"
        case .timerExpired: return "Timer finished — normal sleep restored"
        case .batteryGuard(let threshold, let actual):
            return "Auto-paused at \(actual)% battery (≤ \(threshold)% guard)"
        case .unpluggedGuard:
            return "Auto-paused because Mac switched to battery power"
        }
    }
}

public enum KeepAwakeFormatters {
    public static func formatCountdown(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(ceil(seconds)))
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        if h > 0 {
            return String(format: "%d:%02d:%02d", h, m, s)
        }
        return String(format: "%02d:%02d", m, s)
    }

    public static func formatMenuBarCompact(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(ceil(seconds)))
        let h = total / 3600
        let m = (total % 3600) / 60
        if h > 0 {
            return m > 0 ? "\(h)h\(m)m" : "\(h)h"
        }
        if m > 0 {
            return "\(m)m"
        }
        return "\(total)s"
    }
}

