import AppKit
import Combine
import SwiftUI

@MainActor
public final class AppDelegate: NSObject, NSApplicationDelegate {
    private static var sharedDelegate: AppDelegate?

    private var statusItem: NSStatusItem?
    private var panel: VentPanel?
    private var measuredPanelHeight: CGFloat?
    private var localEventMonitor: Any?
    private var globalEventMonitor: Any?
    static let preferredPanelSize = NSSize(width: 320, height: 300)
    private let daemon: VentDaemonManager
    private var awaitingTermination = false
    private var statusUpdates: AnyCancellable?

    public override init() {
        daemon = .shared
        super.init()
    }

    init(daemon: VentDaemonManager) {
        self.daemon = daemon
        super.init()
    }

    public static func start() {
        let application = NSApplication.shared
        let delegate = AppDelegate()
        sharedDelegate = delegate
        application.delegate = delegate
        application.run()
    }

    public func applicationDidFinishLaunching(_ notification: Notification) {
        NSApplication.shared.setActivationPolicy(.accessory)

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem = item

        if let button = item.button {
            button.title = ""
            button.font = .monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
            button.image = loadMenuBarImage()
            button.target = self
            button.action = #selector(togglePopover)
        }

        installOutsideClickMonitors()
        statusUpdates = daemon.objectWillChange.sink { [weak self] in
            DispatchQueue.main.async { self?.updateStatusItem() }
        }
        NotificationCenter.default.addObserver(self, selector: #selector(updateStatusItem),
            name: UserDefaults.didChangeNotification, object: nil)
        updateStatusItem()

        let mainMenu = NSMenu()
        let appMenuItem = NSMenuItem()
        mainMenu.addItem(appMenuItem)
        let quitItem = NSMenuItem(title: "Quit Vent", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quitItem.keyEquivalentModifierMask = [.command]
        appMenuItem.submenu = NSMenu()
        appMenuItem.submenu?.addItem(quitItem)
        NSApplication.shared.mainMenu = mainMenu

        daemon.refresh()
        daemon.checkForUpdatesIfEnabled()

        performPendingDaemonUpdateIfNeeded()
    }

    private func performPendingDaemonUpdateIfNeeded() {
        guard VentDaemonManager.consumePendingHelperUpdate(currentVersion: daemon.bundledVersion) else { return }

        DispatchQueue.main.async {
            self.showPanel()
            self.daemon.installOrUpdateDaemon()
        }
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
        if let localEventMonitor {
            NSEvent.removeMonitor(localEventMonitor)
        }
        if let globalEventMonitor {
            NSEvent.removeMonitor(globalEventMonitor)
        }
    }

    public func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showPopover()
        return true
    }

    public func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard !awaitingTermination else { return .terminateLater }
        awaitingTermination = true
        daemon.prepareForTermination { restored in
            self.awaitingTermination = false
            sender.reply(toApplicationShouldTerminate: restored)
            if !restored {
                let alert = NSAlert()
                alert.messageText = VentLanguage.text("Could not restore automatic fan control")
                alert.informativeText = VentLanguage.text("Vent could not confirm that macOS took over fan control. Check the helper and try quitting again.")
                alert.addButton(withTitle: VentLanguage.text("Keep Vent Open"))
                NSApplication.shared.activate(ignoringOtherApps: true)
                alert.runModal()
            }
        }
        return .terminateLater
    }

    @objc private func togglePopover() {
        if panel?.isVisible == true {
            closePanel()
        } else {
            showPanel()
        }
    }

    private func showPopover() {
        showPanel()
    }

    private func showPanel() {
        guard let button = statusItem?.button,
              let buttonWindow = button.window,
              let screen = buttonWindow.screen ?? NSScreen.main else { return }
        daemon.isPanelVisible = true
        daemon.checkLegacyHelper()
        daemon.refresh()

        let panel = panel ?? makePanel()
        self.panel = panel
        var panelSize = Self.preferredPanelSize
        if let measuredPanelHeight {
            panelSize.height = measuredPanelHeight
        } else if !daemon.hasCompletedOnboarding && !daemon.daemonOnline {
            panelSize.height = 360
        } else if daemon.controlMode == .auto {
            panelSize.height = 250
        }
        panelSize.height = min(panelSize.height, screen.visibleFrame.height - 24)
        panel.setFrame(NSRect(origin: panelOrigin(for: button, panelSize: panelSize, screen: screen),
                              size: panelSize), display: false)
        panel.orderFrontRegardless()
    }

    private func closePanel() {
        daemon.isPanelVisible = false
        panel?.orderOut(nil)
    }

    private func installOutsideClickMonitors() {
        localEventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
            guard let self else { return event }
            if event.window !== self.panel, event.window !== self.panel?.attachedSheet,
               event.window !== self.statusItem?.button?.window, NSApp.modalWindow == nil {
                self.closePanel()
            }
            return event
        }

        globalEventMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            self?.closePanelIfClickIsOutside(at: NSEvent.mouseLocation)
        }
    }

    private func closePanelIfClickIsOutside(at location: NSPoint) {
        guard let panel, panel.isVisible, panel.attachedSheet == nil, NSApp.modalWindow == nil else { return }
        if let button = statusItem?.button, let window = button.window,
           window.convertToScreen(button.convert(button.bounds, to: nil)).contains(location) { return }
        if !panel.frame.contains(location) { closePanel() }
    }

    private func makePanel() -> VentPanel {
        let content = ContentView(onPanelHeightChange: { [weak self] height in
            self?.fitPanel(to: height)
        })
            .environmentObject(daemon)
            .environment(\.controlActiveState, .key)
            .frame(width: Self.preferredPanelSize.width)
        let hostingView = NSHostingView(rootView: content)
        // Keep AppKit sizing separate from the SwiftUI content measurement.
        hostingView.sizingOptions = []
        hostingView.translatesAutoresizingMaskIntoConstraints = false
        hostingView.wantsLayer = true
        hostingView.layer?.backgroundColor = NSColor.clear.cgColor
        let panel = VentPanel(
            contentRect: NSRect(origin: .zero, size: Self.preferredPanelSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.standardWindowButton(.closeButton)?.isHidden = true
        panel.standardWindowButton(.miniaturizeButton)?.isHidden = true
        panel.standardWindowButton(.zoomButton)?.isHidden = true
        panel.isMovable = false
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        panel.becomesKeyOnlyIfNeeded = true
        panel.worksWhenModal = true
        panel.animationBehavior = .none
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.contentView = hostingView
        return panel
    }

    private func fitPanel(to height: CGFloat) {
        let preferredHeight = max(height, 250)
        measuredPanelHeight = preferredHeight
        guard let panel, panel.isVisible, let screen = panel.screen else { return }

        var frame = panel.frame
        let availableHeight = frame.maxY - screen.visibleFrame.minY - 8
        let fittedHeight = min(preferredHeight, availableHeight)
        guard fittedHeight > 0, fittedHeight != frame.height else { return }
        frame.origin.y = frame.maxY - fittedHeight
        frame.size.height = fittedHeight
        panel.setFrame(frame, display: true)
    }

    private func panelOrigin(for button: NSStatusBarButton, panelSize: NSSize, screen: NSScreen) -> NSPoint {
        guard let buttonWindow = button.window else { return NSPoint(x: 24, y: 24) }
        let buttonFrame = buttonWindow.convertToScreen(button.convert(button.bounds, to: nil))
        let visibleFrame = screen.visibleFrame
        let preferredX = buttonFrame.midX - panelSize.width / 2
        let preferredY = buttonFrame.minY - panelSize.height - 8
        let clampedX = min(max(preferredX, visibleFrame.minX + 8), visibleFrame.maxX - panelSize.width - 8)
        let clampedY = max(preferredY, visibleFrame.minY + 8)
        return NSPoint(x: clampedX, y: clampedY)
    }

    @objc private func quit() {
        daemon.quit()
    }

    @objc private func updateStatusItem() {
        guard let button = statusItem?.button else { return }
        let mask = UserDefaults.standard.object(forKey: MenuBarMetric.preferenceKey) as? Int ?? MenuBarMetric.icon.rawValue
        let summary = daemon.menuBarSummary(mask: mask)
        let showIcon = MenuBarMetric.icon.isEnabled(in: mask) || summary.isEmpty
        let imagePosition: NSControl.ImagePosition = showIcon ? (summary.isEmpty ? .imageOnly : .imageLeading) : .noImage
        if button.title != summary { button.title = summary }
        if (button.image != nil) != showIcon { button.image = showIcon ? loadMenuBarImage() : nil }
        if button.imagePosition != imagePosition { button.imagePosition = imagePosition }
        let length = summary.isEmpty ? NSStatusItem.squareLength : NSStatusItem.variableLength
        if statusItem?.length != length { statusItem?.length = length }
    }

    private func loadMenuBarImage() -> NSImage? {
        FanMenuBarIcon.make(size: 18)
    }
}

final class VentPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

@MainActor
final class VentDaemonManager: ObservableObject {
    static let shared = VentDaemonManager()
    static let updateChecksEnabledKey = "checkForUpdatesAutomatically"
    static let lastUpdateCheckDateKey = "lastUpdateCheckDate"
    static let onboardingCompletedKey = "onboardingCompleted"

    @AppStorage(onboardingCompletedKey) var hasCompletedOnboarding = false

    @Published var fans: [FanState] = []
    @Published var daemonOnline = false
    @Published var legacyHelperLoaded = false
    private var checkingLegacyHelper = false

    func checkLegacyHelper() {
        guard !checkingLegacyHelper else { return }
        checkingLegacyHelper = true
        Task {
            let loaded = await Task.detached(priority: .utility) {
                VentInstaller.legacyHelperLoaded()
            }.value
            if legacyHelperLoaded != loaded { legacyHelperLoaded = loaded }
            checkingLegacyHelper = false
        }
    }

    @Published var statusMessage = VentLanguage.text("Connecting...")
    @Published var averageTemperature: Double?
    @Published private(set) var sensorTemperatures: [VentDaemonTemperature] = []
    @Published var controlMode: VentMode = .auto
    @Published var targetTemperature: Double = 0
    @Published var autoTemperatureRPM: Int?
    @Published var separateFans = false
    @Published var config: VentDaemonConfig?
    @Published var isInstalling = false
    @Published var isUninstalling = false
    @Published var helperVersion: String?
    @Published var bundledVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "development"
    @Published var latestReleaseVersion: String?
    @Published var latestReleaseURL: URL?
    @Published var updateCheckMessage: String?
    @Published var isCheckingForUpdates = false
    @Published var isRefreshing = false
    @Published var isDownloadingUpdate = false
    @Published var updateDownloadProgress: Double = 0
    @Published var isInstallingUpdate = false
    @Published var profiles: [VentProfile] = []
    @Published var selectedProfileID: UUID?

    static let loudFanNotificationsEnabledKey = "loudFanNotificationEnabled"
    private let commandQueue = DispatchQueue(label: "dev.vent.fan-commands")
    private let notifyLoudFans: (@escaping (Bool) -> Void) -> Void
    private var loudFanAlertState = LoudFanAlertState()
    private var requestingNotificationPermission = false
    private var notificationInFlight = false
    private var notificationGeneration = 0
    private var initialConnectionCheckCompleted = false
    private var hasConnectedToDaemon = false
    private var terminationCompletions: [(Bool) -> Void] = []
    private(set) var isTerminating = false
    private var automaticControlRestoredForTermination = false
    private var refreshTask: Task<Void, Never>?
    var isPanelVisible = false
    private var smoothedAverageTemperature: Double?
    private let fetchRelease: (UpdateChannel) async throws -> GitHubRelease?
    private var updateCheckTask: Task<Void, Never>?
    private var updateCheckGeneration = 0
    private var fanCommandGeneration = 0
    private var lastTemperatureProfileID: UUID?
    private var latestRelease: GitHubRelease?
    private var updateDownloader: UpdateDownloader?

    init(startRefreshLoop: Bool = true, fetchRelease: @escaping (UpdateChannel) async throws -> GitHubRelease? = { try await ReleaseChecker.fetch(channel: $0) }, notifyLoudFans: @escaping (@escaping (Bool) -> Void) -> Void = { LoudFanNotifier.shared.send(completion: $0) }) {
        self.notifyLoudFans = notifyLoudFans
        self.fetchRelease = fetchRelease
        UserDefaults.standard.register(defaults: [
            Self.updateChecksEnabledKey: true,
            UpdateChannel.preferenceKey: UpdateChannel.stable.rawValue,
            "updateDaemonWithGUI": true
        ])
        if startRefreshLoop { self.startRefreshLoop() }
        loadProfiles()
    }

    func refresh() {
        guard !isRefreshing, !isTerminating else { return }
        isRefreshing = true
        let generation = fanCommandGeneration

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }

            let online = VentDaemonClient.shared.isRunning()
            DispatchQueue.main.async {
                self.initialConnectionCheckCompleted = true
                if online { self.hasConnectedToDaemon = true }
            }
            guard online else {
                DispatchQueue.main.async {
                    self.isRefreshing = false
                    self.daemonOnline = false
                    self.fans = []
                    self.averageTemperature = nil
                    self.sensorTemperatures = []
                    self.helperVersion = nil
                    self.statusMessage = VentLanguage.text("Helper not installed")
                }
                return
            }

            let version = VentDaemonClient.shared.version()
            let daemonFans = VentDaemonClient.shared.fans() ?? []
            let daemonConfig = VentDaemonClient.shared.config()
            let temperatures = VentDaemonClient.shared.temperatures() ?? []
            let modeStatus = self.commandQueue.sync { VentDaemonClient.shared.modeStatus() }

            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                guard !self.isTerminating else { self.isRefreshing = false; return }
                self.hasConnectedToDaemon = true
                self.helperVersion = version
                if let daemonConfig {
                    self.config = daemonConfig
                    if self.targetTemperature <= 0 {
                        self.targetTemperature = daemonConfig.defaultTargetTemperature
                    }
                }
                var newFans = daemonFans.map { fan in
                    let preferredRPM = fan.targetRPM > 0 ? fan.targetRPM : fan.currentRPM
                    let safeRPM = preferredRPM > 0 ? preferredRPM : fan.minRPM
                    return FanState(
                        index: fan.index,
                        rpm: safeRPM,
                        currentRPM: fan.currentRPM,
                        minRPM: fan.minRPM,
                        maxRPM: fan.maxRPM,
                        manualMode: fan.manualMode
                    )
                }
                if generation != self.fanCommandGeneration || modeStatus?.mode != .manualRPM {
                    for index in newFans.indices {
                        if let previous = self.fans.first(where: { $0.index == newFans[index].index }) {
                            newFans[index].rpm = previous.rpm
                        }
                    }
                }
                if self.fans != newFans {
                    self.fans = newFans
                }

                self.sensorTemperatures = temperatures.filter { $0.value.isFinite }.sorted { $0.key < $1.key }
                let fallbackAverageTemperature = self.hottestTemperature(from: temperatures)
                if let modeStatus, generation == self.fanCommandGeneration {
                    self.controlMode = modeStatus.mode
                    self.targetTemperature = modeStatus.targetTemperature
                    self.averageTemperature = self.smoothedTemperature(modeStatus.averageTemperature ?? fallbackAverageTemperature)
                    self.autoTemperatureRPM = modeStatus.autoRPM
                    self.syncSelectedProfileWithDaemon(mode: modeStatus.mode, targetTemp: modeStatus.targetTemperature)
                } else {
                    self.averageTemperature = self.smoothedTemperature(fallbackAverageTemperature)
                }
                self.daemonOnline = true
                self.checkLoudFanNotification()
                if self.statusMessage != VentLanguage.text("Ready") {
                    self.statusMessage = VentLanguage.text("Ready")
                }
                self.isRefreshing = false
            }
        }
    }

    var helperNeedsUpdate: Bool {
        guard let helperVersion else { return !daemonOnline }
        return compareReleaseVersions(helperVersion, bundledVersion) == .orderedAscending
    }

    var appUpdateAvailable: Bool {
        guard let latestReleaseVersion else { return false }
        return compareReleaseVersions(latestReleaseVersion, bundledVersion) == .orderedDescending
    }

    var dmgDownloadURL: URL? {
        latestRelease?.dmgDownloadURL
    }

    func checkForUpdatesIfEnabled() {
        guard UserDefaults.standard.bool(forKey: Self.updateChecksEnabledKey) else { return }
        checkForUpdates(manual: false)
    }

    private static let updateCheckInterval: TimeInterval = 24 * 60 * 60

    private func shouldPerformScheduledCheck() -> Bool {
        guard UserDefaults.standard.bool(forKey: Self.updateChecksEnabledKey) else { return false }
        let lastCheckDate = UserDefaults.standard.object(forKey: Self.lastUpdateCheckDateKey) as? Date ?? .distantPast
        return Date().timeIntervalSince(lastCheckDate) >= Self.updateCheckInterval
    }

    func updateChannelChanged() {
        updateCheckGeneration += 1
        updateCheckTask?.cancel()
        isCheckingForUpdates = false
        latestRelease = nil
        latestReleaseVersion = nil
        latestReleaseURL = nil
        updateCheckMessage = nil
        UserDefaults.standard.removeObject(forKey: Self.lastUpdateCheckDateKey)
        checkForUpdatesIfEnabled()
    }

    func checkForUpdates(manual: Bool) {
        guard !isCheckingForUpdates, !isDownloadingUpdate, !isInstallingUpdate, !isTerminating else { return }
        let channel = UpdateChannel.saved()
        let generation = updateCheckGeneration
        isCheckingForUpdates = true
        if manual { updateCheckMessage = nil }

        updateCheckTask = Task {
            do {
                let release = try await fetchRelease(channel)
                guard generation == updateCheckGeneration, channel == UpdateChannel.saved() else { return }
                UserDefaults.standard.set(Date(), forKey: Self.lastUpdateCheckDateKey)
                latestRelease = release
                latestReleaseVersion = release?.tagName
                latestReleaseURL = release?.htmlURL
                updateCheckMessage = appUpdateAvailable ?
                    String(format: VentLanguage.text("Version %@ is available"), release!.tagName) : VentLanguage.text("Vent is up to date")
                isCheckingForUpdates = false
            } catch {
                guard generation == updateCheckGeneration, channel == UpdateChannel.saved() else { return }
                if manual {
                    updateCheckMessage = VentLanguage.text("Could not check for updates")
                }
                isCheckingForUpdates = false
            }
        }
    }

    func openLatestRelease() {
        guard let latestReleaseURL else { return }
        NSWorkspace.shared.open(latestReleaseURL)
    }

    static let pendingDaemonUpdateKey = "pendingDaemonUpdateAfterGUI"
    static let pendingDaemonVersionKey = "pendingDaemonUpdateVersion"

    static func consumePendingHelperUpdate(currentVersion: String, defaults: UserDefaults = .standard) -> Bool {
        let requested = defaults.bool(forKey: pendingDaemonUpdateKey)
        let expected = defaults.string(forKey: pendingDaemonVersionKey)
        defaults.removeObject(forKey: pendingDaemonUpdateKey)
        defaults.removeObject(forKey: pendingDaemonVersionKey)
        // The legacy boolean supports the first update from older builds.
        return requested && (expected == nil || expected == currentVersion)
    }

    private func clearPendingHelperUpdate() {
        UserDefaults.standard.removeObject(forKey: Self.pendingDaemonUpdateKey)
        UserDefaults.standard.removeObject(forKey: Self.pendingDaemonVersionKey)
    }

    func downloadAndInstallUpdate() {
        guard appUpdateAvailable, !isCheckingForUpdates, !isDownloadingUpdate, !isInstallingUpdate, !isTerminating else { return }
        guard let dmgURL = dmgDownloadURL else {
            updateCheckMessage = VentLanguage.text("Download URL not available")
            return
        }

        isDownloadingUpdate = true
        updateDownloadProgress = 0
        updateCheckMessage = VentLanguage.text("Starting download...")
        isCheckingForUpdates = false

        let downloader = UpdateDownloader()
        updateDownloader = downloader
        downloader.onProgressUpdate = { [weak self] progress in
            self?.updateDownloadProgress = progress
            self?.updateCheckMessage = String(format: VentLanguage.text("Downloading... %d%%"), Int(progress * 100))
        }
        downloader.onDownloadComplete = { [weak self] downloadResult in
            self?.updateDownloader = nil
            switch downloadResult {
            case .success(let fileURL):
                self?.performInstall(from: fileURL)
            case .failure(let downloadError):
                self?.isDownloadingUpdate = false
                self?.updateCheckMessage = String(format: VentLanguage.text("Download failed: %@"), downloadError.localizedDescription)
                self?.clearPendingHelperUpdate()
            }
        }
        downloader.startDownload(from: dmgURL)
    }

    private func performInstall(from dmgURL: URL) {
        isDownloadingUpdate = false
        isInstallingUpdate = true
        updateCheckMessage = nil
        guard let tag = latestReleaseVersion else {
            isInstallingUpdate = false
            try? FileManager.default.removeItem(at: dmgURL.deletingLastPathComponent())
            return
        }
        let version = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
        let destination = Bundle.main.bundleURL
        Task {
            do {
                let prepared = try await Task.detached {
                    defer { try? FileManager.default.removeItem(at: dmgURL.deletingLastPathComponent()) }
                    return try AppUpdateInstaller.prepare(dmg: dmgURL, destination: destination, version: version)
                }.value
                prepareForTermination { restored in
                    guard restored else {
                        prepared.discard()
                        self.isInstallingUpdate = false
                        self.updateCheckMessage = VentLanguage.text("Could not restore automatic fan control")
                        self.clearPendingHelperUpdate()
                        return
                    }
                    do {
                        try prepared.launch(waitingFor: ProcessInfo.processInfo.processIdentifier)
                        if UserDefaults.standard.bool(forKey: "updateDaemonWithGUI") {
                            UserDefaults.standard.set(true, forKey: Self.pendingDaemonUpdateKey)
                            UserDefaults.standard.set(version, forKey: Self.pendingDaemonVersionKey)
                        }
                        NSApplication.shared.terminate(nil)
                    } catch {
                        prepared.discard()
                        self.isInstallingUpdate = false
                        self.cancelTermination()
                        self.clearPendingHelperUpdate()
                        self.updateCheckMessage = String(format: VentLanguage.text("Install failed: %@"), error.localizedDescription)
                    }
                }
            } catch {
                isInstallingUpdate = false
                clearPendingHelperUpdate()
                updateCheckMessage = String(format: VentLanguage.text("Install failed: %@"), error.localizedDescription)
            }
        }
    }

    func normalizedReleaseVersion(_ version: String) -> String {
        VentUtils.normalizedReleaseVersion(version)
    }

    func compareReleaseVersions(_ leftVersion: String, _ rightVersion: String) -> ComparisonResult {
        VentUtils.compareReleaseVersions(leftVersion, rightVersion)
    }

    func releaseVersionComponents(_ version: String) -> [Int] {
        VentUtils.releaseVersionComponents(version)
    }

    func setControlMode(_ mode: VentMode) {
        guard daemonOnline, !isTerminating else { return }
        let modeTargetTemperature = targetTemperature > 0 ? targetTemperature : config?.defaultTargetTemperature
        controlMode = mode
        syncSelectedProfileWithDaemon(mode: mode, targetTemp: modeTargetTemperature ?? 0)
        let rpm = commonRPM
        fanCommandGeneration += 1
        commandQueue.async {
            let _ = VentDaemonClient.shared.setMode(mode, targetTemperature: modeTargetTemperature)
            if mode == .manualRPM {
                let _ = VentDaemonClient.shared.setAllFans(rpm: rpm)
            }
        }
    }

    func setTargetTemperature(_ temperature: Double) {
        if let config {
            targetTemperature = min(max(temperature, config.minTargetTemperature), config.maxTargetTemperature)
        } else {
            targetTemperature = temperature
        }
        selectedProfileID = nil
        guard daemonOnline, !isTerminating, controlMode == .autoTemp else { return }
        let temp = targetTemperature
        fanCommandGeneration += 1
        commandQueue.async {
            let _ = VentDaemonClient.shared.setMode(.autoTemp, targetTemperature: temp)
        }
    }

    func setFan(index: Int, rpm: Int) {
        guard daemonOnline, !isTerminating else { return }
        selectedProfileID = nil
        let clampedRPM = clamped(rpm: rpm, for: index)
        let currentMode = controlMode
        let temp = targetTemperature
        let isSeparate = separateFans
        if let fanIndex = fans.firstIndex(where: { $0.index == index }) {
            fans[fanIndex].rpm = clampedRPM
        }
        fanCommandGeneration += 1
        commandQueue.async {
            if currentMode != .manualRPM {
                VentDaemonClient.shared.setMode(.manualRPM, targetTemperature: temp)
            }
            if isSeparate {
                let _ = VentDaemonClient.shared.setFan(index: index, rpm: clampedRPM)
            } else {
                let _ = VentDaemonClient.shared.setAllFans(rpm: clampedRPM)
            }
        }
    }

    func setAllFans(rpm: Int) {
        guard daemonOnline, !isTerminating else { return }
        selectedProfileID = nil
        let clampedRPM = clampedForAllFans(rpm: rpm)
        let currentMode = controlMode
        let temp = targetTemperature
        for fanIndex in fans.indices {
            fans[fanIndex].rpm = clampedRPM
        }
        fanCommandGeneration += 1
        commandQueue.async {
            if currentMode != .manualRPM {
                let _ = VentDaemonClient.shared.setMode(.manualRPM, targetTemperature: temp)
            }
            let _ = VentDaemonClient.shared.setAllFans(rpm: clampedRPM)
        }
    }

    func setAutoAll() {
        guard daemonOnline, !isTerminating else { return }
        selectedProfileID = nil
        fanCommandGeneration += 1
        commandQueue.async {
            let _ = VentDaemonClient.shared.setMode(.auto)
        }
    }

    func installOrUpdateDaemon() {
        guard !isInstalling, !isUninstalling, !isTerminating else { return }
        isInstalling = true
        defer { isInstalling = false }
        let alert = NSAlert()
        alert.messageText = "Vent · " + (daemonOnline ? (helperNeedsUpdate ? VentLanguage.text("Update Helper") : VentLanguage.text("Reinstall Helper")) : VentLanguage.text("Install Helper"))
        alert.informativeText = VentLanguage.text("Vent needs permission to install its fan control helper (ventd). macOS will ask for administrator approval. Vent never receives your password.")
        alert.addButton(withTitle: VentLanguage.text("Continue"))
        alert.addButton(withTitle: VentLanguage.text("Cancel"))
        NSApp.activate(ignoringOtherApps: true)
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        let result = VentInstaller.installOrUpdateDaemon()
        if result.success { hasCompletedOnboarding = true }
        finishHelperAction(result)
    }

    private func finishHelperAction(_ result: InstallResult) {
        statusMessage = result.message
        if !result.success && !result.cancelled {
            let alert = NSAlert()
            alert.messageText = "Vent"
            alert.informativeText = result.message
            alert.runModal()
        }
        refresh()
    }

    func uninstallDaemon() {
        guard !isInstalling, !isUninstalling, !isTerminating else { return }
        isUninstalling = true
        defer { isUninstalling = false }
        let result = VentInstaller.uninstallDaemon()
        if result.success {
            hasConnectedToDaemon = false
            daemonOnline = false
            controlMode = .auto
            fans = []
        }
        finishHelperAction(result)
    }

    func disableLegacyHelper() {
        guard legacyHelperLoaded, !isInstalling, !isUninstalling, !isTerminating else { return }
        isUninstalling = true
        defer { isUninstalling = false }
        let result = VentInstaller.disableLegacyHelper()
        checkLegacyHelper()
        if !result.success { finishHelperAction(result) }
    }

    func confirmAndUninstallDaemon() {
        guard !isInstalling, !isUninstalling, !isTerminating else { return }
        let alert = NSAlert()
        alert.messageText = "Uninstall privileged helper?"
        alert.informativeText = "Vent will switch fans back to Auto, stop the daemon, and remove installed helper binaries. The app itself will stay installed."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Uninstall")
        alert.addButton(withTitle: "Cancel")
        if alert.runModal() == .alertFirstButtonReturn {
            uninstallDaemon()
        }
    }

    func quit() {
        NSApplication.shared.terminate(nil)
    }

    // The termination delegate waits for the helper acknowledgement before exit.
    // All previously accepted fan writes finish before this final Auto command.
    func prepareForTermination(completion: @escaping (Bool) -> Void) {
        if automaticControlRestoredForTermination {
            Self.onTerminationRunLoop { completion(true) }
            return
        }
        if isTerminating {
            terminationCompletions.append(completion)
            return
        }
        guard !isInstalling, !isUninstalling else {
            Self.onTerminationRunLoop { completion(false) }
            return
        }
        terminationCompletions = [completion]
        isTerminating = true
        refreshTask?.cancel()
        commandQueue.async {
            let client = VentDaemonClient.shared
            let response = client.sendCommand("MODE AUTO")
            let helperAbsent = response == nil && client.helperIsAbsent()
            Self.onTerminationRunLoop {
                // Only a completed, offline first probe can establish "no helper".
                // A helper seen even once must acknowledge Auto before we exit.
                let neverConnected = self.initialConnectionCheckCompleted && !self.hasConnectedToDaemon && !self.daemonOnline
                let restored = response == "OK" || (helperAbsent && neverConnected)
                self.automaticControlRestoredForTermination = restored
                if restored {
                    self.controlMode = .auto
                } else {
                    self.cancelTermination()
                }
                let completions = self.terminationCompletions
                self.terminationCompletions.removeAll()
                completions.forEach { $0(restored) }
            }
        }
    }

    // AppKit may pump a nested run loop inside terminate(_:). A main-queue
    // callback can deadlock if the caller is already a main-queue task.
    nonisolated private static func onTerminationRunLoop(_ action: @escaping @MainActor () -> Void) {
        RunLoop.main.perform(inModes: [.common]) {
            MainActor.assumeIsolated { action() }
        }
        CFRunLoopWakeUp(CFRunLoopGetMain())
    }

    private func cancelTermination() {
        isTerminating = false
        automaticControlRestoredForTermination = false
        startRefreshLoop()
    }

    func loudFanNotificationsChanged(enabled: Bool) {
        notificationGeneration += 1
        let generation = notificationGeneration
        loudFanAlertState = LoudFanAlertState()
        notificationInFlight = false
        requestingNotificationPermission = enabled
        guard enabled else { return }
        LoudFanNotifier.shared.requestAuthorization { [weak self] granted in
            DispatchQueue.main.async {
                guard let self, self.notificationGeneration == generation else { return }
                self.requestingNotificationPermission = false
                if granted && UserDefaults.standard.bool(forKey: Self.loudFanNotificationsEnabledKey) {
                    self.refresh()
                }
            }
        }
    }

    private func checkLoudFanNotification() {
        guard !requestingNotificationPermission, !notificationInFlight else { return }
        let enabled = UserDefaults.standard.bool(forKey: Self.loudFanNotificationsEnabledKey)
        guard loudFanAlertState.shouldNotify(enabled: enabled, noiseRatio: LoudFanAlertState.noiseRatio(for: fans)) else { return }
        notificationInFlight = true
        let generation = notificationGeneration
        notifyLoudFans { [weak self] accepted in
            DispatchQueue.main.async {
                guard let self, self.notificationGeneration == generation else { return }
                self.notificationInFlight = false
                // Denied permission or a failed add must not consume the episode.
                // Re-check on the next sample, including after settings change.
                if !accepted { self.loudFanAlertState = LoudFanAlertState() }
            }
        }
    }

    var commonMinRPM: Int {
        fans.map(\.minRPM).max() ?? 0
    }

    var commonMaxRPM: Int {
        fans.map(\.maxRPM).min() ?? 0
    }

    var commonRPM: Int {
        fans.first?.rpm ?? commonMinRPM
    }

    var hasValidCommonRange: Bool {
        commonMaxRPM > commonMinRPM
    }

    private func startRefreshLoop() {
        refreshTask?.cancel()
        refreshTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                let mask = UserDefaults.standard.integer(forKey: MenuBarMetric.preferenceKey)
                guard self.isPanelVisible || mask & ~MenuBarMetric.icon.rawValue != 0 ||
                        UserDefaults.standard.bool(forKey: Self.loudFanNotificationsEnabledKey) else {
                    try? await Task.sleep(nanoseconds: 500_000_000)
                    continue
                }
                self.refresh()
                try? await Task.sleep(nanoseconds: self.isPanelVisible ? 1_000_000_000 : 2_000_000_000)
            }
        }
    }

    private func clamped(rpm: Int, for index: Int) -> Int {
        guard let fan = fans.first(where: { $0.index == index }), fan.hasValidRange else {
            return rpm
        }
        return min(max(rpm, fan.minRPM), fan.maxRPM)
    }

    private func clampedForAllFans(rpm: Int) -> Int {
        guard hasValidCommonRange else { return rpm }
        return min(max(rpm, commonMinRPM), commonMaxRPM)
    }

    private func hottestTemperature(from temperatures: [VentDaemonTemperature]) -> Double? {
        let minUsable = config?.minUsableTemperature ?? 0
        let maxUsable = config?.maxUsableTemperature ?? Double.greatestFiniteMagnitude
        return hottestTemperature(from: temperatures, minUsable: minUsable, maxUsable: maxUsable)
    }

    func hottestTemperature(from temperatures: [VentDaemonTemperature], minUsable: Double, maxUsable: Double) -> Double? {
        VentUtils.hottestTemperature(from: temperatures, minUsable: minUsable, maxUsable: maxUsable)
    }

    private func smoothedTemperature(_ temperature: Double?) -> Double? {
        guard let temperature else { return smoothedAverageTemperature }
        guard let previousTemperature = smoothedAverageTemperature else {
            smoothedAverageTemperature = temperature
            return temperature
        }
        let smoothedTemperature = previousTemperature * 0.85 + temperature * 0.15
        smoothedAverageTemperature = smoothedTemperature
        return smoothedTemperature
    }
}

final class UpdateDownloader: NSObject, URLSessionDownloadDelegate {
    var onProgressUpdate: ((Double) -> Void)?
    var onDownloadComplete: ((Result<URL, Error>) -> Void)?
    private var session: URLSession?
    private var completed = false

    func startDownload(from downloadURL: URL) {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForResource = 120
        session = URLSession(configuration: configuration, delegate: self, delegateQueue: .main)
        let task = session?.downloadTask(with: downloadURL)
        task?.resume()
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        let progress = totalBytesExpectedToWrite > 0 ? Double(totalBytesWritten) / Double(totalBytesExpectedToWrite) : 0
        onProgressUpdate?(progress)
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        guard let response = downloadTask.response as? HTTPURLResponse, (200..<300).contains(response.statusCode) else {
            finish(.failure(URLError(.badServerResponse)))
            return
        }
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("vent-download-\(UUID().uuidString)")
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
            let destination = directory.appendingPathComponent("Vent.dmg")
            try FileManager.default.moveItem(at: location, to: destination)
            finish(.success(destination))
        } catch {
            try? FileManager.default.removeItem(at: directory)
            finish(.failure(error))
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if let error { finish(.failure(error)) }
    }

    private func finish(_ result: Result<URL, Error>) {
        guard !completed else { return }
        completed = true
        session?.finishTasksAndInvalidate()
        session = nil
        onDownloadComplete?(result)
    }
}

struct InstallResult {
    var cancelled = false
    let success: Bool
    let message: String
}

enum VentInstaller {
    // Pre-rename Fan Control has a separate launchd job. Never contact its socket.
    static func legacyHelperLoaded() -> Bool {
        guard FileManager.default.fileExists(atPath: "/Library/LaunchDaemons/com.fanctl.daemon.plist") else { return false }
        let query = Process()
        query.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        query.arguments = ["print", "system/com.fanctl.daemon"]
        let output = Pipe()
        query.standardOutput = output
        query.standardError = FileHandle.nullDevice
        do { try query.run() } catch { return false }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        query.waitUntilExit()
        return query.terminationStatus == 0 && matchesLegacyHelper(String(decoding: data, as: UTF8.self))
    }

    static func matchesLegacyHelper(_ description: String) -> Bool {
        let lines = description.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
        return lines.contains("state = running") && lines.contains("program = /usr/local/bin/fanctld") &&
            lines.contains("path = /Library/LaunchDaemons/com.fanctl.daemon.plist")
    }

    // Only the pre-rename job is eligible. Keep the files in place for rollback.
    static let disableLegacyScript = #"""
    set -eu
    export PATH=/usr/bin:/bin:/usr/sbin:/sbin
    job=system/com.fanctl.daemon
    plist=/Library/LaunchDaemons/com.fanctl.daemon.plist
    [ ! -L "$plist" ] && [ "$(stat -f '%Su %Sp' "$plist")" = 'root -rw-r--r--' ] || exit 1
    [ "$(plutil -extract Label raw "$plist")" = com.fanctl.daemon ]
    [ "$(plutil -extract ProgramArguments.0 raw "$plist")" = /usr/local/bin/fanctld ]
    details=$(launchctl print "$job")
    printf '%s\n' "$details" | grep -Eq '^[[:space:]]*program = /usr/local/bin/fanctld$'
    printf '%s\n' "$details" | grep -Eq '^[[:space:]]*path = /Library/LaunchDaemons/com\.fanctl\.daemon\.plist$'
    launchctl disable "$job"
    launchctl bootout "$job"
    launchctl print-disabled system | grep -Eq '"com\.fanctl\.daemon"[[:space:]]*=>[[:space:]]*disabled'
    """#

    @MainActor static func disableLegacyHelper() -> InstallResult {
        runPrivilegedScript(disableLegacyScript,
            prompt: VentLanguage.text("Vent needs permission to disable the separate Fan Control service (fanctld)."),
            successMessage: "Fan Control disabled")
    }

    @MainActor static func installOrUpdateDaemon() -> InstallResult {
        guard let ventdPath = bundledOrDevelopmentBinary(named: "ventd"),
              let ventctlPath = bundledOrDevelopmentBinary(named: "ventctl") else {
            return InstallResult(success: false, message: "Bundled daemon binaries not found")
        }

        let script = """
        set -e
        mkdir -p /usr/local/bin
        cp -f \(shellQuoted(ventdPath)) /usr/local/bin/ventd
        cp -f \(shellQuoted(ventctlPath)) /usr/local/bin/ventctl
        chmod 755 /usr/local/bin/ventd /usr/local/bin/ventctl
        chown root:wheel /usr/local/bin/ventd /usr/local/bin/ventctl 2>/dev/null || true
        launchctl bootout system/com.vent.daemon 2>/dev/null || true
        killall ventd 2>/dev/null || true
        rm -f /tmp/ventd.sock /tmp/ventd.pid
        touch /var/log/ventd.log /var/log/ventd.err
        chmod 644 /var/log/ventd.log /var/log/ventd.err
        cat > /Library/LaunchDaemons/com.vent.daemon.plist << 'PLISTEOF'
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0">
        <dict>
            <key>Label</key>
            <string>com.vent.daemon</string>
            <key>ProgramArguments</key>
            <array>
                <string>/usr/local/bin/ventd</string>
            </array>
            <key>RunAtLoad</key>
            <true/>
            <key>KeepAlive</key>
            <true/>
            <key>ThrottleInterval</key>
            <integer>5</integer>
            <key>StandardOutPath</key>
            <string>/var/log/ventd.log</string>
            <key>StandardErrorPath</key>
            <string>/var/log/ventd.err</string>
        </dict>
        </plist>
        PLISTEOF
        chmod 644 /Library/LaunchDaemons/com.vent.daemon.plist
        launchctl bootstrap system /Library/LaunchDaemons/com.vent.daemon.plist 2>/dev/null || launchctl load /Library/LaunchDaemons/com.vent.daemon.plist
        """

        return runPrivilegedScript(script, prompt: VentLanguage.text("Vent needs permission to install its fan control helper (ventd)."), successMessage: "Helper installed/updated")
    }

    @MainActor static func uninstallDaemon() -> InstallResult {
        let script = """
        set -e
        if [ -S /var/run/vent/ventd.sock ]; then
            printf 'MODE AUTO\\n' | nc -U /var/run/vent/ventd.sock >/dev/null 2>&1 || true
            printf 'SHUTDOWN\\n' | nc -U /var/run/vent/ventd.sock >/dev/null 2>&1 || true
        fi
        launchctl bootout system/com.vent.daemon 2>/dev/null || true
        killall ventd 2>/dev/null || true
        rm -f /Library/LaunchDaemons/com.vent.daemon.plist
        rm -f /usr/local/bin/ventd /usr/local/bin/ventctl
        rm -f /tmp/ventd.sock /tmp/ventd.pid
        """

        return runPrivilegedScript(script, prompt: VentLanguage.text("Vent needs permission to remove its fan control helper (ventd)."), successMessage: "Helper uninstalled")
    }

    // Keep the authorization request in Vent. Never write a privileged script to a user-writable file.
    static func authorizationSource(_ script: String, prompt: String) -> String {
        let command = "/bin/bash -c " + shellQuoted(script)
        return "do shell script \(appleScriptString(command)) with prompt \(appleScriptString(prompt)) with administrator privileges"
    }

    @MainActor private static func runPrivilegedScript(_ script: String, prompt: String, successMessage: String) -> InstallResult {
        var error: NSDictionary?
        let request = NSAppleScript(source: authorizationSource(script, prompt: prompt))
        guard request?.executeAndReturnError(&error) != nil, error == nil else {
            let cancelled = error?[NSAppleScript.errorNumber] as? Int == -128
            return InstallResult(cancelled: cancelled, success: false,
                                 message: VentLanguage.text("Vent could not change the helper."))
        }
        return InstallResult(success: true, message: successMessage)
    }

    private static func bundledOrDevelopmentBinary(named name: String) -> String? {
        if let bundledURL = Bundle.main.url(forResource: name, withExtension: nil),
           FileManager.default.isExecutableFile(atPath: bundledURL.path) {
            return bundledURL.path
        }

        let currentDirectory = FileManager.default.currentDirectoryPath
        let bundleParent = Bundle.main.bundleURL.deletingLastPathComponent()
        let projectFromLocalAppBundle = bundleParent.deletingLastPathComponent()
        let developmentCandidates = [
            URL(fileURLWithPath: currentDirectory).appendingPathComponent("build/\(name)").path,
            URL(fileURLWithPath: currentDirectory).deletingLastPathComponent().deletingLastPathComponent()
                .appendingPathComponent("build/\(name)").path,
            projectFromLocalAppBundle.appendingPathComponent("build/\(name)").path,
        ]

        return developmentCandidates.first { FileManager.default.isExecutableFile(atPath: $0) }
    }

    private static func shellQuoted(_ value: String) -> String {
        "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    private static func appleScriptString(_ value: String) -> String {
        let escaped = value
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\n", with: "\\n")
            .replacingOccurrences(of: "\r", with: "\\r")
        return "\"\(escaped)\""
    }
}

public struct FanState: Identifiable, Equatable {
    public var id: Int { index }
    public let index: Int
    public var rpm: Int
    public var currentRPM: Int
    public let minRPM: Int
    public let maxRPM: Int
    public let manualMode: Bool

    public var hasValidRange: Bool {
        maxRPM > minRPM
    }

    public init(index: Int, rpm: Int, currentRPM: Int, minRPM: Int, maxRPM: Int, manualMode: Bool) {
        self.index = index
        self.rpm = rpm
        self.currentRPM = currentRPM
        self.minRPM = minRPM
        self.maxRPM = maxRPM
        self.manualMode = manualMode
    }

    public static func == (lhs: FanState, rhs: FanState) -> Bool {
        lhs.index == rhs.index && lhs.rpm == rhs.rpm && lhs.currentRPM == rhs.currentRPM &&
        lhs.minRPM == rhs.minRPM && lhs.maxRPM == rhs.maxRPM && lhs.manualMode == rhs.manualMode
    }
}

public struct VentProfile: Codable, Identifiable, Equatable {
    public var id: UUID
    public var name: String
    public var mode: VentMode
    public var targetTemperature: Double
    public var separateFans: Bool
    public var fanRPMs: [Int]
    var customized: Bool?

    public var isStockProfile: Bool {
        Self.stockProfileIDs.contains(id)
    }

    public init(id: UUID, name: String, mode: VentMode, targetTemperature: Double, separateFans: Bool, fanRPMs: [Int]) {
        self.id = id
        self.name = name
        self.mode = mode
        self.targetTemperature = targetTemperature
        self.separateFans = separateFans
        self.fanRPMs = fanRPMs
    }

    private static let stockProfileIDs: Set<UUID> = [
        UUID(uuidString: "00000000-0000-0000-0000-000000000001")!,
        UUID(uuidString: "00000000-0000-0000-0000-000000000002")!,
        UUID(uuidString: "00000000-0000-0000-0000-000000000003")!,
        UUID(uuidString: "00000000-0000-0000-0000-000000000004")!,
    ]
}

extension VentDaemonManager {
    private static let profilesKey = "savedProfiles"
    private static let selectedProfileIDKey = "selectedProfileID"

    private static let quietProfile = VentProfile(
        id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!,
        name: "Quiet",
        mode: .autoTemp,
        targetTemperature: 70,
        separateFans: false,
        fanRPMs: []
    )

    private static let normalProfile = VentProfile(
        id: UUID(uuidString: "00000000-0000-0000-0000-000000000002")!,
        name: "Normal",
        mode: .autoTemp,
        targetTemperature: 45,
        separateFans: false,
        fanRPMs: []
    )

    private static let gamingProfile = VentProfile(
        id: UUID(uuidString: "00000000-0000-0000-0000-000000000003")!,
        name: "Gaming",
        mode: .autoTemp,
        targetTemperature: 55,
        separateFans: false,
        fanRPMs: []
    )

    private static let lapProfile = VentProfile(
        id: UUID(uuidString: "00000000-0000-0000-0000-000000000004")!,
        name: "Lap",
        mode: .autoTemp,
        targetTemperature: 30,
        separateFans: false,
        fanRPMs: []
    )

    private static var stockProfiles: [VentProfile] {
        [quietProfile, normalProfile, gamingProfile, lapProfile]
    }

    func loadProfiles() {
        guard let data = UserDefaults.standard.data(forKey: Self.profilesKey),
              let loaded = try? JSONDecoder().decode([VentProfile].self, from: data) else {
            profiles = Self.stockProfiles
            selectedProfileID = Self.normalProfile.id
            persistProfiles()
            return
        }
        // Refresh factory definitions until the user edits them.
        profiles = loaded.map { saved in
            if saved.customized == true { return saved }
            return Self.stockProfiles.first { $0.id == saved.id } ?? saved
        }
        if let savedID = UserDefaults.standard.string(forKey: Self.selectedProfileIDKey),
           let uuid = UUID(uuidString: savedID),
           profiles.contains(where: { $0.id == uuid }) {
            selectedProfileID = uuid
        } else {
            selectedProfileID = nil
        }
    }

    private func persistProfiles() {
        guard let data = try? JSONEncoder().encode(profiles) else { return }
        UserDefaults.standard.set(data, forKey: Self.profilesKey)
        UserDefaults.standard.set(selectedProfileID?.uuidString, forKey: Self.selectedProfileIDKey)
    }

    func saveCurrentAsProfile(name: String) {
        let rpmValues = fans.map { $0.currentRPM > 0 ? $0.currentRPM : $0.rpm }
        let newProfile = VentProfile(
            id: UUID(),
            name: name,
            mode: controlMode,
            targetTemperature: targetTemperature,
            separateFans: separateFans,
            fanRPMs: rpmValues
        )
        profiles.append(newProfile)
        selectedProfileID = newProfile.id
        persistProfiles()
    }

    func applyProfile(_ profile: VentProfile) {
        guard daemonOnline, !isTerminating else { return }

        selectedProfileID = profile.id
        controlMode = profile.mode
        if profile.mode == .autoTemp {
            targetTemperature = profile.targetTemperature
            lastTemperatureProfileID = profile.id
        }
        persistProfiles()

        let mode = profile.mode
        let temp = profile.targetTemperature
        let separate = profile.separateFans
        let rpms = profile.fanRPMs
        let fanCount = fans.count

        fanCommandGeneration += 1
        commandQueue.async {
            VentDaemonClient.shared.setMode(mode, targetTemperature: temp)
            if mode == .manualRPM {
                if !separate, let firstRPM = rpms.first {
                    VentDaemonClient.shared.setAllFans(rpm: firstRPM)
                } else {
                    for (index, rpmValue) in rpms.enumerated() {
                        guard index < fanCount else { break }
                        VentDaemonClient.shared.setFan(index: index, rpm: rpmValue)
                    }
                }
            }
        }

        DispatchQueue.main.async {
            if mode == .manualRPM {
                self.separateFans = separate
            }
        }
    }

    func deleteProfile(_ profile: VentProfile) {
        profiles.removeAll { $0.id == profile.id }
        if selectedProfileID == profile.id { selectedProfileID = nil }
        persistProfiles()
    }

    func updateProfile(_ profile: VentProfile) {
        guard let index = profiles.firstIndex(where: { $0.id == profile.id }) else { return }
        let previous = profiles[index]
        guard profile != previous else { return }
        var saved = profile
        if saved.isStockProfile { saved.customized = true }
        profiles[index] = saved
        persistProfiles()

        var renamed = previous
        renamed.name = profile.name
        if selectedProfileID == saved.id, profile != renamed {
            applyProfile(saved)
        }
    }

    private func syncSelectedProfileWithDaemon(mode: VentMode, targetTemp: Double) {
        if let selected = profiles.first(where: { $0.id == selectedProfileID }),
           selected.mode == mode,
           mode != .autoTemp || abs(selected.targetTemperature - targetTemp) < 0.01 {
            if mode == .autoTemp { lastTemperatureProfileID = selected.id }
            return
        }

        var match: VentProfile?
        if mode == .autoTemp {
            let matches = profiles.filter { $0.mode == .autoTemp && abs($0.targetTemperature - targetTemp) < 0.01 }
            match = matches.first { $0.id == lastTemperatureProfileID } ?? matches.first
            lastTemperatureProfileID = match?.id
        }
        guard selectedProfileID != match?.id else { return }
        selectedProfileID = match?.id
        UserDefaults.standard.set(selectedProfileID?.uuidString, forKey: Self.selectedProfileIDKey)
    }
}
