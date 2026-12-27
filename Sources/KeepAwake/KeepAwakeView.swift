import AppKit
import KeepAwakeCore
import SwiftUI

struct KeepAwakeView: View {
    @ObservedObject var controller: KeepAwakeController
    @ObservedObject var launchAtLogin: LaunchAtLoginManager
    let isWindowMode: Bool
    var isFloating: Binding<Bool>? = nil
    var onOpenMainWindow: (() -> Void)? = nil

    private var accent: Color {
        controller.isAwake ? AwakeTheme.amber : AwakeTheme.cyan
    }

    var body: some View {
        ZStack {
            RadialGradient(
                colors: [accent.opacity(controller.isAwake ? 0.22 : 0.08), Color.clear],
                center: .top,
                startRadius: 8,
                endRadius: 240
            )
            .ignoresSafeArea()

            VStack(spacing: 13) {
                headerBar
                    .padding(.top, isWindowMode ? 8 : 12)

                powerRingHero

                presetGrid

                sleepModeCard

                mouseJigglerCard

                batteryGuardCard

                footerBar
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 14)
        }
        .frame(width: 372)
        .background(AwakeTheme.background)
        .foregroundStyle(AwakeTheme.textPrimary)
        .animation(.easeOut(duration: 0.22), value: controller.isAwake)
        .animation(.easeOut(duration: 0.22), value: controller.sleepMode)
        .animation(.easeOut(duration: 0.22), value: controller.jigglerEnabled)
    }

    private var headerBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(controller.isAwake ? AwakeTheme.amber : AwakeTheme.textMuted.opacity(0.5))
                        .frame(width: 7, height: 7)
                        .shadow(color: controller.isAwake ? AwakeTheme.amber.opacity(0.9) : .clear, radius: 5)
                    Text("KEEPAWAKE")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .tracking(1.6)
                }
                Button {
                    if let url = URL(string: "https://digirevlabs.com") {
                        NSWorkspace.shared.open(url)
                    }
                } label: {
                    Text("by DigiRevLabs")
                        .font(.system(size: 9.5, design: .monospaced))
                        .foregroundStyle(accent.opacity(0.85))
                }
                .buttonStyle(.plain)
            }

            Spacer()

            if isWindowMode, let floating = isFloating {
                Button {
                    floating.wrappedValue.toggle()
                } label: {
                    Image(systemName: floating.wrappedValue ? "pin.fill" : "pin")
                        .font(.system(size: 11, weight: .semibold))
                        .frame(width: 26, height: 26)
                        .background(floating.wrappedValue ? AwakeTheme.amber.opacity(0.18) : AwakeTheme.surface)
                        .foregroundStyle(floating.wrappedValue ? AwakeTheme.amber : AwakeTheme.textMuted)
                        .clipShape(RoundedRectangle(cornerRadius: 7))
                }
                .buttonStyle(.plain)
                .help("Pin KeepAwake above windows")
            } else if let openMain = onOpenMainWindow {
                Button(action: openMain) {
                    Image(systemName: "macwindow.on.rectangle")
                        .font(.system(size: 11, weight: .semibold))
                        .frame(width: 26, height: 26)
                        .background(AwakeTheme.surface)
                        .foregroundStyle(AwakeTheme.textMuted)
                        .clipShape(RoundedRectangle(cornerRadius: 7))
                }
                .buttonStyle(.plain)
                .help("Pop out window")
            }

            Button {
                launchAtLogin.toggle()
            } label: {
                Image(systemName: launchAtLogin.isEnabled ? "sunrise.fill" : "sunrise")
                    .font(.system(size: 11, weight: .semibold))
                    .frame(width: 26, height: 26)
                    .background(launchAtLogin.isEnabled ? AwakeTheme.emerald.opacity(0.16) : AwakeTheme.surface)
                    .foregroundStyle(launchAtLogin.isEnabled ? AwakeTheme.emerald : AwakeTheme.textMuted)
                    .clipShape(RoundedRectangle(cornerRadius: 7))
            }
            .buttonStyle(.plain)
            .help(launchAtLogin.isEnabled ? "Launch at Login: Enabled" : "Enable Launch at Login")

            Button {
                NSApp.terminate(nil)
            } label: {
                Image(systemName: "power")
                    .font(.system(size: 11, weight: .semibold))
                    .frame(width: 26, height: 26)
                    .background(AwakeTheme.surface)
                    .foregroundStyle(AwakeTheme.textMuted)
                    .clipShape(RoundedRectangle(cornerRadius: 7))
            }
            .buttonStyle(.plain)
            .help("Quit KeepAwake")
        }
    }

    private var powerRingHero: some View {
        VStack(spacing: 10) {
            Button {
                controller.toggle()
            } label: {
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.08), lineWidth: 8)
                        .frame(width: 146, height: 146)

                    if controller.isAwake {
                        Circle()
                            .trim(from: 0, to: controller.progress)
                            .stroke(
                                AwakeTheme.amber.opacity(0.28),
                                style: StrokeStyle(lineWidth: 14, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                            .frame(width: 146, height: 146)

                        Circle()
                            .trim(from: 0, to: controller.progress)
                            .stroke(
                                AwakeTheme.amber,
                                style: StrokeStyle(lineWidth: 8, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                            .frame(width: 146, height: 146)
                    }

                    Circle()
                        .fill(AwakeTheme.surface)
                        .frame(width: 122, height: 122)
                        .overlay(
                            Circle().stroke(
                                controller.isAwake ? AwakeTheme.amber.opacity(0.4) : AwakeTheme.border,
                                lineWidth: 1
                            )
                        )

                    VStack(spacing: 4) {
                        Image(systemName: controller.isAwake ? "cup.and.saucer.fill" : "moon.zzz.fill")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(controller.isAwake ? AwakeTheme.amber : AwakeTheme.textMuted)

                        if controller.isAwake {
                            if let rem = controller.remainingSeconds {
                                Text(KeepAwakeFormatters.formatCountdown(rem))
                                    .font(.system(size: 19, weight: .bold, design: .monospaced))
                                    .monospacedDigit()
                            } else {
                                Text("INDEFINITE")
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .tracking(1.2)
                                    .foregroundStyle(AwakeTheme.amber)
                            }
                            Text("TAP TO STOP")
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(AwakeTheme.textMuted)
                        } else {
                            Text("SLEEP NORMAL")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .tracking(1.1)
                                .foregroundStyle(AwakeTheme.textMuted)
                            Text("TAP TO STAY AWAKE")
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(AwakeTheme.cyan)
                        }
                    }
                }
            }
            .buttonStyle(.plain)

            if controller.isAwake && controller.endDate != nil {
                HStack(spacing: 8) {
                    Button {
                        controller.extend(byMinutes: 15)
                    } label: {
                        Text("+15m")
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(AwakeTheme.amber.opacity(0.16))
                            .foregroundStyle(AwakeTheme.amber)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    Button {
                        controller.extend(byMinutes: 60)
                    } label: {
                        Text("+1h")
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(AwakeTheme.amber.opacity(0.16))
                            .foregroundStyle(AwakeTheme.amber)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            } else if let reason = controller.lastStopReason, reason != .manual {
                Text(reason.message)
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(AwakeTheme.amber)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(AwakeTheme.amber.opacity(0.12))
                    .clipShape(Capsule())
            }
        }
    }

    private var presetGrid: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("QUICK DURATION")
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .tracking(1.2)
                .foregroundStyle(AwakeTheme.textMuted)

            HStack(spacing: 6) {
                ForEach(AwakeDurationPreset.allCases) { preset in
                    let isSelected = controller.isAwake && controller.activePreset == preset
                    Button {
                        _ = controller.activate(preset: preset)
                    } label: {
                        Text(preset.shortLabel)
                            .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                            .frame(maxWidth: .infinity)
                            .frame(height: 34)
                            .background(isSelected ? AwakeTheme.amber : AwakeTheme.surface)
                            .foregroundStyle(isSelected ? Color.black : AwakeTheme.textPrimary)
                            .overlay(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .stroke(isSelected ? Color.clear : AwakeTheme.border, lineWidth: 1)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var sleepModeCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("ASSERTION MODE")
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .tracking(1.2)
                .foregroundStyle(AwakeTheme.textMuted)

            HStack(spacing: 6) {
                ForEach(SleepPreventionMode.allCases) { mode in
                    let selected = controller.sleepMode == mode
                    Button {
                        controller.sleepMode = mode
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 5) {
                                Image(systemName: mode == .displayAndSystem ? "sun.max.fill" : "cpu.fill")
                                    .font(.system(size: 10.5, weight: .bold))
                                Text(mode.title)
                                    .font(.system(size: 11, weight: .semibold))
                            }
                            .foregroundStyle(selected ? AwakeTheme.amber : AwakeTheme.textPrimary)

                            Text(mode == .displayAndSystem ? "Screen stays lit" : "Screen can dim")
                                .font(.system(size: 9.5))
                                .foregroundStyle(AwakeTheme.textMuted)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(9)
                        .background(selected ? AwakeTheme.amber.opacity(0.12) : AwakeTheme.surface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .stroke(selected ? AwakeTheme.amber.opacity(0.5) : AwakeTheme.border, lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var mouseJigglerCard: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                HStack(spacing: 5) {
                    Image(systemName: "cursorarrow.motionlines")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(controller.jigglerEnabled ? AwakeTheme.amber : AwakeTheme.textMuted)
                    Text("MOUSE JIGGLER")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .tracking(1.2)
                        .foregroundStyle(AwakeTheme.textMuted)
                    if controller.jigglerEnabled && controller.isAwake {
                        Text("\(controller.jiggleCountSession) NUDGES")
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1.5)
                            .background(AwakeTheme.amber.opacity(0.16))
                            .foregroundStyle(AwakeTheme.amber)
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                    }
                }
                Spacer()
                Toggle("", isOn: $controller.jigglerEnabled)
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .tint(AwakeTheme.amber)
            }

            if controller.jigglerEnabled {
                HStack(spacing: 5) {
                    Text("Every:")
                        .font(.system(size: 11))
                        .foregroundStyle(AwakeTheme.textMuted)
                    Spacer()
                    ForEach(JigglerInterval.allCases) { interval in
                        let selected = controller.jigglerInterval == interval
                        Button {
                            controller.jigglerInterval = interval
                        } label: {
                            Text(interval.label)
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(selected ? AwakeTheme.amber : AwakeTheme.background)
                                .foregroundStyle(selected ? Color.black : AwakeTheme.textMuted)
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                        }
                        .buttonStyle(.plain)
                    }
                }

                HStack(spacing: 6) {
                    ForEach(JigglerStyle.allCases) { style in
                        let selected = controller.jigglerStyle == style
                        Button {
                            controller.jigglerStyle = style
                        } label: {
                            Text(style.label)
                                .font(.system(size: 10, weight: .semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 5)
                                .background(selected ? AwakeTheme.cyan.opacity(0.18) : AwakeTheme.background)
                                .foregroundStyle(selected ? AwakeTheme.cyan : AwakeTheme.textMuted)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6)
                                        .stroke(selected ? AwakeTheme.cyan.opacity(0.45) : AwakeTheme.border, lineWidth: 1)
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        _ = controller.testJiggleNow()
                    } label: {
                        Text("Test")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(AwakeTheme.surfaceElevated)
                            .foregroundStyle(AwakeTheme.textPrimary)
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(AwakeTheme.border, lineWidth: 1))
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                    }
                    .buttonStyle(.plain)
                    .help("Send one subtle mouse nudge right now")
                }

                Toggle(isOn: $controller.jigglerOnlyWhenIdle) {
                    Text("Only jiggle when idle (never interrupts typing)")
                        .font(.system(size: 11))
                        .foregroundStyle(AwakeTheme.textMuted)
                }
                .toggleStyle(.switch)
                .controlSize(.small)

                if !controller.jigglerHasPermission {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(AwakeTheme.amber)
                        Text("Accessibility permission needed to nudge cursor")
                            .font(.system(size: 10))
                            .foregroundStyle(AwakeTheme.textMuted)
                        Spacer()
                        Button("Grant") {
                            controller.requestJigglerPermission()
                            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                                NSWorkspace.shared.open(url)
                            }
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 10, weight: .bold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(AwakeTheme.amber)
                        .foregroundStyle(Color.black)
                        .clipShape(RoundedRectangle(cornerRadius: 5))
                    }
                    .padding(7)
                    .background(AwakeTheme.amber.opacity(0.10))
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(AwakeTheme.amber.opacity(0.35), lineWidth: 1))
                    .clipShape(RoundedRectangle(cornerRadius: 7))
                }
            } else {
                Text("Subtly nudges cursor on a timer while awake to keep presence active.")
                    .font(.system(size: 10.5))
                    .foregroundStyle(AwakeTheme.textMuted)
            }
        }
        .padding(11)
        .background(AwakeTheme.surface)
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .stroke(controller.jigglerEnabled ? AwakeTheme.amber.opacity(0.35) : AwakeTheme.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
    }

    private var batteryGuardCard: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                HStack(spacing: 5) {
                    Image(systemName: controller.battery.isPluggedIn ? "bolt.fill" : "battery.75percent")
                        .font(.system(size: 10.5))
                        .foregroundStyle(controller.battery.isPluggedIn ? AwakeTheme.emerald : AwakeTheme.cyan)
                    Text("SMART BATTERY GUARD")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .tracking(1.2)
                        .foregroundStyle(AwakeTheme.textMuted)
                }
                Spacer()
                if let pct = controller.battery.percentage {
                    Text("\(pct)% \(controller.battery.isPluggedIn ? "• AC" : "• BAT")")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(controller.battery.isPluggedIn ? AwakeTheme.emerald : AwakeTheme.textPrimary)
                } else {
                    Text("AC POWER")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(AwakeTheme.emerald)
                }
            }

            HStack(spacing: 6) {
                Text("Pause at:")
                    .font(.system(size: 11))
                    .foregroundStyle(AwakeTheme.textMuted)
                Spacer()
                ForEach(BatteryGuardThreshold.allCases) { level in
                    let selected = controller.batteryGuard == level
                    Button {
                        controller.batteryGuard = level
                    } label: {
                        Text(level.label)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(selected ? AwakeTheme.cyan : AwakeTheme.background)
                            .foregroundStyle(selected ? Color.black : AwakeTheme.textMuted)
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                    }
                    .buttonStyle(.plain)
                }
            }

            Toggle(isOn: $controller.onlyWhilePluggedIn) {
                Text("Auto-pause immediately if unplugged from AC")
                    .font(.system(size: 11))
                    .foregroundStyle(AwakeTheme.textMuted)
            }
            .toggleStyle(.switch)
            .controlSize(.small)
        }
        .padding(11)
        .background(AwakeTheme.surface)
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .stroke(AwakeTheme.border, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
    }

    private var footerBar: some View {
        HStack {
            Text("Native IOKit • Zero shell spawns")
                .font(.system(size: 9.5, design: .monospaced))
                .foregroundStyle(AwakeTheme.textMuted)
            Spacer()
            Text("MIT Open Source")
                .font(.system(size: 9.5, design: .monospaced))
                .foregroundStyle(AwakeTheme.amber.opacity(0.8))
        }
    }
}

