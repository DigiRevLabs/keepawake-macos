import AppKit
import KeepAwakeCore
import SwiftUI

@main
struct KeepAwakeApp: App {
    @Environment(\.openWindow) private var openWindow
    @AppStorage("keepawake.hasSeenWelcome") private var hasSeenWelcome = false
    @StateObject private var controller = KeepAwakeController()
    @StateObject private var launchAtLogin = LaunchAtLoginManager()
    @State private var isFloating = false

    var body: some Scene {
        Window("KeepAwake", id: "main") {
            Group {
                if hasSeenWelcome {
                    KeepAwakeView(
                        controller: controller,
                        launchAtLogin: launchAtLogin,
                        isWindowMode: true,
                        isFloating: $isFloating
                    )
                } else {
                    WelcomeView {
                        withAnimation(.easeOut(duration: 0.25)) {
                            hasSeenWelcome = true
                        }
                    }
                }
            }
            .background(WindowConfigurator(isFloating: isFloating))
            .onAppear {
                NSApp.activate(ignoringOtherApps: true)
            }
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultPosition(.center)

        MenuBarExtra {
            KeepAwakeView(
                controller: controller,
                launchAtLogin: launchAtLogin,
                isWindowMode: false,
                onOpenMainWindow: {
                    NSApp.activate(ignoringOtherApps: true)
                    openWindow(id: "main")
                }
            )
        } label: {
            HStack(spacing: 3) {
                Image(systemName: controller.isAwake
                    ? (controller.jigglerEnabled ? "cursorarrow.motionlines" : "cup.and.saucer.fill")
                    : "cup.and.saucer")
                if let compact = controller.menuBarStatusText {
                    Text(compact)
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                }
            }
        }
        .menuBarExtraStyle(.window)
    }
}

