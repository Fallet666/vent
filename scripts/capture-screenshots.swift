import AppKit
import SwiftUI
import ScreenCaptureKit

// Compiled alongside the real GUI sources by capture-screenshots.sh.
// This entry point never starts AppDelegate or connects to a hardware helper.
final class CaptureWindow: NSWindow {
    override var isKeyWindow: Bool { true }
    override var isMainWindow: Bool { true }
}

extension ContentView {
    init(preview: String, profile: VentProfile?, window: NSWindow) {
        self.init(onPanelHeightChange: { [weak window] height in
            window?.setContentSize(NSSize(width: AppDelegate.preferredPanelSize.width, height: max(250, height)))
        })
        _showsSettings = State(initialValue: preview == "menu" || preview == "editor")
        _settingsSection = State(initialValue: preview == "menu" ? .menuBar : .profiles)
        _profileToEdit = State(initialValue: preview == "editor" ? profile : nil)
    }
}

@main
struct CaptureScreenshots {
    @MainActor static func main() async throws {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let panelSize = AppDelegate.preferredPanelSize
        let output = CommandLine.arguments[1]
        defer { UserDefaults.standard.removePersistentDomain(forName: "dev.vent.documentation-capture") }
        let manager = VentDaemonManager.shared
        manager.isRefreshing = true // Block ContentView.onAppear's live refresh.
        manager.hasCompletedOnboarding = true
        manager.daemonOnline = true
        UserDefaults.standard.set(MenuBarMetric.icon.rawValue | MenuBarMetric.rpm.rawValue |
            MenuBarMetric.temperature.rawValue, forKey: MenuBarMetric.preferenceKey)
        manager.statusMessage = "Ready"
        manager.config = VentDaemonConfig(minTargetTemperature: 20, maxTargetTemperature: 95,
            defaultTargetTemperature: 55, minUsableTemperature: 20, maxUsableTemperature: 130)
        for dark in [false, true] {
            let appearance = NSAppearance(named: dark ? .darkAqua : .aqua)!
            app.appearance = appearance
            for scenario in ["temperature", "noise", "manual", "auto", "menu", "editor"] {
                manager.controlMode = scenario == "manual" ? .manualRPM : scenario == "auto" ? .auto : .autoTemp
                manager.targetTemperature = 55
                manager.averageTemperature = scenario == "noise" ? 76 : 58
                manager.autoTemperatureRPM = scenario == "noise" ? 5100 : 2800
                manager.separateFans = scenario == "manual"
                let rpm = scenario == "noise" ? 5100 : 2800
                manager.fans = (0..<2).map { index in
                    let target = scenario == "manual" ? 2500 + index * 1000 : rpm
                    return FanState(index: index, rpm: target, currentRPM: scenario == "auto" ? 0 : target,
                        minRPM: 1200, maxRPM: 6000, manualMode: scenario != "auto")
                }
                let gaming = manager.profiles.first { $0.name == "Gaming" }
                manager.selectedProfileID = manager.controlMode == .autoTemp ? gaming?.id : nil
                let window = CaptureWindow(contentRect: NSRect(origin: NSPoint(x: 40, y: 40), size: panelSize),
                    styleMask: .borderless, backing: .buffered, defer: false)
                let view = ContentView(preview: scenario, profile: gaming, window: window)
                    .environmentObject(manager)
                    .environment(\.colorScheme, dark ? .dark : .light)
                    .environment(\.controlActiveState, .key)
                    .frame(width: panelSize.width)
                    .transaction { $0.animation = nil; $0.disablesAnimations = true }
                let hosting = NSHostingView(rootView: view)
                hosting.sizingOptions = []
                hosting.appearance = appearance
                // Show the sample window so the system compositor renders glass layers.
                // A real window also supplies the correct Retina backing scale.
                window.isReleasedWhenClosed = false
                window.isOpaque = false
                window.backgroundColor = .clear
                window.hasShadow = false
                window.appearance = appearance
                window.contentView = hosting
                window.orderFrontRegardless()
                try await Task.sleep(for: .seconds(1))
                hosting.layoutSubtreeIfNeeded()
                window.displayIfNeeded()
                // Capture our own composited window, including glass/material layers.
                // currentProcess exposes only this process's content, without TCC access
                // to the user's other windows or desktop.
                try await Task.sleep(for: .milliseconds(250))
                let content = try await SCShareableContent.currentProcess
                guard let surface = content.windows.first(where: { $0.windowID == CGWindowID(window.windowNumber) }) else {
                    throw NSError(domain: "VentCapture", code: 1,
                        userInfo: [NSLocalizedDescriptionKey: "Capture window is unavailable"])
                }
                let filter = SCContentFilter(desktopIndependentWindow: surface)
                let configuration = SCStreamConfiguration()
                configuration.width = Int(panelSize.width * 2)
                configuration.height = Int(window.frame.height * 2)
                configuration.showsCursor = false
                configuration.ignoreShadowsSingleWindow = true
                configuration.captureResolution = .best
                let rendered = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: configuration)
                let bitmap = NSBitmapImageRep(cgImage: rendered)
                let url = URL(fileURLWithPath: output).appendingPathComponent("\(scenario)-\(dark ? "dark" : "light").png")
                try bitmap.representation(using: .png, properties: [:])!.write(to: url)
                window.orderOut(nil)
                print("Rendered \(url.lastPathComponent): \(configuration.width) × \(configuration.height)")
            }
        }
    }
}
