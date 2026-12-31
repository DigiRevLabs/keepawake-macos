import AppKit
import ServiceManagement
import SwiftUI

enum AwakeTheme {
    static let background = Color(red: 0.035, green: 0.035, blue: 0.043)       // #09090B
    static let surface = Color(red: 0.067, green: 0.067, blue: 0.078)          // #111114
    static let surfaceElevated = Color(red: 0.094, green: 0.094, blue: 0.110)  // #18181C
    static let border = Color.white.opacity(0.08)
    static let textPrimary = Color(red: 0.980, green: 0.980, blue: 0.980)      // #FAFAFA
    static let textMuted = Color(red: 0.631, green: 0.631, blue: 0.667)        // #A1A1AA

    static let amber = Color(red: 0.898, green: 0.643, blue: 0.263)            // #E5A443
    static let cyan = Color(red: 0.133, green: 0.827, blue: 0.933)             // #22D3EE
    static let emerald = Color(red: 0.204, green: 0.827, blue: 0.600)          // #34D399
    static let rose = Color(red: 0.973, green: 0.443, blue: 0.443)             // #F87171
}

struct WindowConfigurator: NSViewRepresentable {
    let isFloating: Bool

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async { apply(to: view.window) }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async { apply(to: nsView.window) }
    }

    private func apply(to window: NSWindow?) {
        guard let window else { return }
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.backgroundColor = NSColor(red: 0.035, green: 0.035, blue: 0.043, alpha: 1.0)
        window.level = isFloating ? .floating : .normal
        window.collectionBehavior.insert(.moveToActiveSpace)
    }
}

@MainActor
final class LaunchAtLoginManager: ObservableObject {
    @Published private(set) var isEnabled: Bool = SMAppService.mainApp.status == .enabled

    func toggle() {
        do {
            if isEnabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            // Ignored when running outside signed bundle
        }
        isEnabled = SMAppService.mainApp.status == .enabled
    }
}

