import SwiftUI

struct WelcomeView: View {
    let onContinue: () -> Void

    var body: some View {
        ZStack {
            RadialGradient(
                colors: [AwakeTheme.amber.opacity(0.20), Color.clear],
                center: .top,
                startRadius: 10,
                endRadius: 250
            )
            .ignoresSafeArea()

            VStack(spacing: 18) {
                ZStack {
                    Circle()
                        .fill(AwakeTheme.amber.opacity(0.15))
                        .frame(width: 64, height: 64)
                    Image(systemName: "cup.and.saucer.fill")
                        .font(.system(size: 27, weight: .bold))
                        .foregroundStyle(AwakeTheme.amber)
                        .shadow(color: AwakeTheme.amber.opacity(0.6), radius: 8)
                }
                .padding(.top, 6)

                VStack(spacing: 6) {
                    Text("Welcome to KeepAwake")
                        .font(.system(size: 19, weight: .bold))
                    Text("SMART MAC SLEEP CONTROLLER • DIGIREVLABS")
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .tracking(1.1)
                        .foregroundStyle(AwakeTheme.amber)
                }

                VStack(alignment: .leading, spacing: 11) {
                    row(
                        icon: "bolt.circle.fill",
                        title: "One-click awake timers in your menu bar",
                        subtitle: "Stay awake for 15m, 30m, 1h, 3h, custom duration, or indefinitely during builds, downloads, and demos."
                    )
                    row(
                        icon: "display",
                        title: "Keep Display On or Allow Screen Dim",
                        subtitle: "Keep your screen lit for presentations, or let your display dim while background tasks keep running."
                    )
                    row(
                        icon: "cursorarrow.motionlines",
                        title: "Built-in Smart Mouse Jiggler",
                        subtitle: "Optionally send subtle 1px or Zen Pulse cursor nudges every 15s–5m only while you're idle — never fights your mouse."
                    )
                    row(
                        icon: "battery.25percent",
                        title: "Smart Battery Guard",
                        subtitle: "Automatically releases the sleep lock if your MacBook battery drops to 20% (configurable) — powered by native IOKit."
                    )
                }
                .padding(14)
                .background(AwakeTheme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(AwakeTheme.border, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                Button(action: onContinue) {
                    HStack(spacing: 6) {
                        Text("Open KeepAwake")
                            .font(.system(size: 13, weight: .semibold))
                        Image(systemName: "arrow.right")
                            .font(.system(size: 12, weight: .bold))
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 38)
                    .background(AwakeTheme.amber)
                    .foregroundStyle(Color.black)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .shadow(color: AwakeTheme.amber.opacity(0.32), radius: 10, y: 3)
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.return, modifiers: [])
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 20)
        }
        .frame(width: 392)
        .background(AwakeTheme.background)
        .foregroundStyle(AwakeTheme.textPrimary)
    }

    private func row(icon: String, title: String, subtitle: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(AwakeTheme.amber)
                .frame(width: 24, height: 24)
                .background(AwakeTheme.amber.opacity(0.13))
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(AwakeTheme.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

