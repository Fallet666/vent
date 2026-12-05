import SwiftUI
import ServiceManagement

struct ContentView: View {
    @EnvironmentObject var daemon: VentDaemonManager
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage("temperatureUnit") private var temperatureUnitRaw = TemperatureUnit.celsius.rawValue
    @AppStorage(VentDaemonManager.updateChecksEnabledKey) private var updateChecksAutomatically = true
    @AppStorage(UpdateChannel.preferenceKey) private var updateChannelRaw = UpdateChannel.stable.rawValue
    @AppStorage("launchAtLogin") private var launchAtLogin = false
    @AppStorage("updateDaemonWithGUI") private var updateDaemonWithGUI = true
    @AppStorage("loudFanNotificationEnabled") private var loudFanNotificationEnabled = false
    @AppStorage(MenuBarMetric.sensorKey) private var menuBarSensor = ""
    @AppStorage(MenuBarMetric.preferenceKey) private var menuBarMask = MenuBarMetric.icon.rawValue
    @State private var confirmsUpdate = false
    @State private var launchAtLoginError: String?
    @State private var showsSettings = false
    @State private var settingsSection = SettingsSection.general
    @State private var settingsNeedsScroll = false
    @State private var showsProfileNameInput = false
    @State private var newProfileName = ""
    @State private var profileToEdit: VentProfile?

    private var temperatureUnit: TemperatureUnit {
        TemperatureUnit(rawValue: temperatureUnitRaw) ?? .celsius
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        VStack(spacing: 10) {
            if showsSettings {
                settingsView
            } else {
                ScrollView {
                    VStack(spacing: 14) {
                        if !daemon.hasCompletedOnboarding && !daemon.daemonOnline {
                            OnboardingView().environmentObject(daemon)
                        } else {
                            mainView
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }

            footerView
        }
        .padding(.horizontal, 12)
        .padding(.top, 12)
        .padding(.bottom, 10)
        .frame(maxHeight: .infinity)
        .background {
            let dark = colorScheme == .dark
            shape.fill(.regularMaterial)
                .overlay {
                    shape.fill(LinearGradient(
                        colors: [
                            Color(red: 0.23, green: 0.73, blue: 0.92).opacity(dark ? 0.24 : 0.27),
                            Color(red: 0.27, green: 0.48, blue: 0.94).opacity(dark ? 0.09 : 0.07),
                            Color(red: 0.59, green: 0.36, blue: 0.91).opacity(dark ? 0.23 : 0.16),
                        ],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    ))
                }
                .overlay {
                    shape.strokeBorder(LinearGradient(
                        colors: [.white.opacity(dark ? 0.56 : 0.96), .white.opacity(0.08), .white.opacity(dark ? 0.25 : 0.78)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    ), lineWidth: 1)
                }
        }
        .onAppear { daemon.refresh() }
        .alert("Install Vent update?", isPresented: $confirmsUpdate) {
            Button("Cancel", role: .cancel) {}
            Button("Continue") { daemon.downloadAndInstallUpdate() }
        } message: {
            Text("Vent will close briefly and reopen after installation. macOS may ask for permission to update the helper.")
        }
        .alert("Save Profile", isPresented: $showsProfileNameInput) {
            TextField("Profile name", text: $newProfileName)
            Button("Cancel", role: .cancel) { }
            Button("Save") {
                let trimmedName = newProfileName.trimmingCharacters(in: .whitespaces)
                if !trimmedName.isEmpty {
                    daemon.saveCurrentAsProfile(name: trimmedName)
                }
            }
        }
    }

    @ViewBuilder
    private var mainView: some View {
        if daemon.daemonOnline {
            temperatureView
            noiseWarningBanner
            profilePickerView
            modePicker
            activeModeView
                .transition(.asymmetric(
                    insertion: .move(edge: .bottom).combined(with: .opacity),
                    removal: .move(edge: .top).combined(with: .opacity)
                ))
        } else {
            offlineView
        }
    }

    private var temperatureView: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 1) {
                Text("Temperature")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text(temperatureText(daemon.averageTemperature))
                    .font(.system(size: 42, weight: .semibold, design: .rounded))
                    .contentTransition(.numericText())
                    .animation(.interactiveSpring(response: 0.3, dampingFraction: 0.8), value: daemon.averageTemperature)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 1) {
                Text(rpmSummaryTitle)
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text(rpmSummaryText)
                    .font(.title3.monospacedDigit().weight(.semibold))
                    .contentTransition(.numericText())
                    .animation(.interactiveSpring(response: 0.3, dampingFraction: 0.8), value: rpmSummaryText)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 20)
        .background {
            if #available(macOS 26, *) {
                Color.clear
                    .glassEffect(.regular.tint(Color.cyan.opacity(0.15)), in: .rect(cornerRadius: 17))
            } else {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(.white.opacity(0.08))
            }
        }
        .glassRim(RoundedRectangle(cornerRadius: 17))
    }

    private var fansNoiseLevel: Double? {
        guard let ratio = LoudFanAlertState.noiseRatio(for: daemon.fans), ratio >= 0.7 else { return nil }
        return ratio
    }

    private var noiseWarningBanner: some View {
        Group {
            if let level = fansNoiseLevel {
                HStack(spacing: 4) {
                    Image(systemName: "speaker.wave.3.fill")
                        .font(.caption2)
                    Text(String(format: String(localized: "Fans at %d%% — may be loud"), Int(level * 100)))
                        .font(.caption2)
                }
                .foregroundColor(.orange)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 3)
                .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: fansNoiseLevel != nil)
    }

    private var profilePickerView: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(daemon.profiles) { profile in
                    let isSelected = daemon.selectedProfileID == profile.id
                    Button {
                        daemon.applyProfile(profile)
                    } label: {
                        Text(profile.name)
                            .font(.caption)
                            .fontWeight(isSelected ? .semibold : .regular)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(isSelected ? Color.accentColor.opacity(0.18) : Color.primary.opacity(0.06))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .stroke(isSelected ? Color.accentColor : Color.primary.opacity(0.12), lineWidth: isSelected ? 1.2 : 0.7)
                            )
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button("Edit Profile") {
                            editProfile(profile)
                        }
                        Button("Delete", role: .destructive) {
                            withAnimation { daemon.deleteProfile(profile) }
                        }
                    }
                }
                Button {
                    newProfileName = ""
                    showsProfileNameInput = true
                } label: {
                    Image(systemName: "plus")
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .stroke(Color.primary.opacity(0.12), lineWidth: 0.7)
                        )
                }
                .buttonStyle(.plain)
                .disabled(!daemon.daemonOnline)
            }
        }
    }

    private var modePicker: some View {
        HStack(spacing: 5) {
            ForEach([VentMode.auto, .autoTemp, .manualRPM]) { mode in
                let selected = daemon.controlMode == mode
                Button {
                    if !selected { daemon.setControlMode(mode) }
                } label: {
                    Text(LocalizedStringKey(mode.title))
                        .font(.subheadline.weight(.medium))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .padding(.horizontal, 4)
                        .settingsSelection(selected)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Mode"))
    }

    private var activeModeView: some View {
        Group {
            switch daemon.controlMode {
            case .auto:
                AutoModeView()
                    .environmentObject(daemon)
            case .manualRPM:
                ManualRPMModeView()
                    .environmentObject(daemon)
            case .autoTemp:
                AutoTempModeView(temperatureUnit: temperatureUnit)
                    .environmentObject(daemon)
            }
        }
    }

    private var offlineView: some View {
        VStack(spacing: 7) {
            Image(systemName: "fanblades.slash")
                .font(.system(size: 30))
                .foregroundColor(.secondary)
                .symbolVariant(.slash)
            Text("Vent needs setup")
                .font(.headline)
            Text("Open settings to install or update the helper.")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            Button("Open Settings") {
                showsSettings = true
            }
            .buttonStyle(.borderedProminent)
            .tint(.accentColor)
        }
        .frame(maxWidth: .infinity, minHeight: 120)
    }

    private enum SettingsSection: CaseIterable, Identifiable {
        case general, profiles, menuBar, updates

        var id: Self { self }

        var title: LocalizedStringKey {
            switch self {
            case .general: return "General"
            case .profiles: return "Profiles"
            case .menuBar: return "Menu bar"
            case .updates: return "Updates"
            }
        }

        var icon: String {
            switch self {
            case .general: return "gearshape"
            case .profiles: return "slider.horizontal.3"
            case .menuBar: return "menubar.rectangle"
            case .updates: return "arrow.down.circle"
            }
        }
    }

    private var settingsView: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Settings")
                .font(.headline)
                .frame(maxWidth: .infinity)

            GeometryReader { geometry in
                let gap: CGFloat = 6
                let width = (geometry.size.width - gap * 3) / 4
                HStack(spacing: gap) {
                    ForEach(SettingsSection.allCases) { section in
                        Button {
                            profileToEdit = nil
                            settingsSection = section
                        } label: {
                            VStack(spacing: 4) {
                                Image(systemName: section.icon)
                                    .font(.system(size: 15, weight: .medium))
                                Text(section.title)
                                    .font(.caption2.weight(.medium))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.65)
                            }
                            .padding(.horizontal, 3)
                            .frame(width: width, height: 44)
                            .settingsSelection(settingsSection == section)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text(section.title))
                        .accessibilityAddTraits(settingsSection == section ? .isSelected : [])
                        .help(Text(section.title))
                    }
                }
            }
            .frame(height: 44)
            .accessibilityElement(children: .contain)

            GeometryReader { viewport in
                ScrollView {
                    Group {
                        switch settingsSection {
                        case .general: generalSettings
                        case .profiles: profileSettings
                        case .menuBar: menuBarSettings
                        case .updates: updatesSettingsView
                        }
                    }
                    // The scroll view already reserves width for a legacy scrollbar.
                    .padding(.trailing, settingsNeedsScroll && NSScroller.preferredScrollerStyle == .overlay ? 12 : 0)
                    .padding(.leading, settingsLeadingInset)
                    .padding(.bottom, 4)
                    .onGeometryChange(for: Bool.self) { geometry in
                        ceil(geometry.size.height) > viewport.size.height
                    } action: { needsScroll in
                        settingsNeedsScroll = needsScroll
                    }
                }
                .id(settingsSection)
                .id(profileToEdit?.id)
                .scrollIndicators(settingsNeedsScroll ? .automatic : .never)
            }
        }
        .toggleStyle(SettingsToggleStyle())
        .onChange(of: updateChecksAutomatically) { newValue in
            if newValue {
                daemon.checkForUpdates(manual: false)
            } else {
                daemon.updateCheckMessage = nil
            }
        }
    }

    private var settingsLeadingInset: CGFloat {
        guard settingsNeedsScroll else { return 0 }
        if NSScroller.preferredScrollerStyle == .overlay { return 12 }
        return NSScroller.scrollerWidth(for: .regular, scrollerStyle: .legacy)
    }

    private var generalSettings: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 6) {
                Text(String(localized: "Temperature Unit"))
                    .font(.caption)
                    .foregroundColor(.secondary)
                HStack(spacing: 6) {
                    ForEach(TemperatureUnit.allCases) { unit in
                        Button {
                            temperatureUnitRaw = unit.rawValue
                        } label: {
                            Text(unit.title).settingsSelection(temperatureUnit == unit)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(temperatureUnit == unit ? .isSelected : [])
                    }
                }
            }
            .settingsCard()

            VStack(alignment: .leading, spacing: 6) {
                Toggle(String(localized: "Launch at Login"), isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { newValue in
                        do {
                            if newValue {
                                try SMAppService.mainApp.register()
                            } else {
                                try SMAppService.mainApp.unregister()
                            }
                            launchAtLoginError = nil
                        } catch {
                            launchAtLogin = !newValue
                            launchAtLoginError = error.localizedDescription
                        }
                    }
                if let launchAtLoginError {
                    Text(launchAtLoginError)
                        .font(.caption)
                        .foregroundColor(.red)
                }
                Divider()
                Toggle(String(localized: "Notify when fans are loud"), isOn: $loudFanNotificationEnabled)
                    .onChange(of: loudFanNotificationEnabled) { newValue in
                        daemon.loudFanNotificationsChanged(enabled: newValue)
                    }
                Text(String(localized: "Useful for hearing impaired"))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .settingsCard()

            VStack(alignment: .leading, spacing: 7) {
                Text(String(localized: "Helper"))
                    .font(.caption)
                    .foregroundColor(.secondary)
                helperVersionView
                Button {
                    daemon.installOrUpdateDaemon()
                } label: {
                    Text(daemon.isInstalling ? String(localized: "Installing...") : installButtonTitle)
                        .settingsSelection(true)
                }
                .buttonStyle(.plain)
                .disabled(daemon.isInstalling || daemon.isUninstalling)
                if daemon.daemonOnline, daemon.helperVersion != nil {
                    Button {
                        daemon.confirmAndUninstallDaemon()
                    } label: {
                        Text(daemon.isUninstalling ? String(localized: "Removing...") : String(localized: "Uninstall Helper"))
                            .settingsSelection(false, tint: .red)
                    }
                    .buttonStyle(.plain)
                    .disabled(daemon.isInstalling || daemon.isUninstalling)
                }
            }
            .settingsCard()
        }
    }

    private func editProfile(_ profile: VentProfile) {
        profileToEdit = profile
        settingsSection = .profiles
        showsSettings = true
    }

    @ViewBuilder private var profileSettings: some View {
        if let profileToEdit {
            ProfileEditor(profile: profileToEdit, temperatureUnit: temperatureUnit) {
                self.profileToEdit = nil
            }
            .id(profileToEdit.id)
        } else {
            profileList
        }
    }

    private var profileList: some View {
        VStack(alignment: .leading, spacing: 7) {
            ForEach(daemon.profiles) { profile in
                HStack {
                    Button {
                        editProfile(profile)
                    } label: {
                        HStack {
                            Text(profile.name)
                            Spacer(minLength: 4)
                            if daemon.selectedProfileID == profile.id {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(.blue)
                                    .accessibilityHidden(true)
                            }
                            Image(systemName: "pencil")
                                .foregroundStyle(.secondary)
                                .accessibilityHidden(true)
                        }
                        .frame(minHeight: 28)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(daemon.selectedProfileID == profile.id ? .isSelected : [])
                    .help(Text("Edit Profile"))
                    Button(role: .destructive) {
                        withAnimation { daemon.deleteProfile(profile) }
                    } label: {
                        Image(systemName: "trash")
                            .foregroundStyle(.red)
                            .frame(width: 28, height: 28)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("Delete"))
                    .help(Text("Delete"))
                }
                .padding(.vertical, 2)
            }
        }
        .settingsCard()
    }

    private var menuBarSettings: some View {
        VStack(alignment: .leading, spacing: 7) {
            ForEach(MenuBarMetric.allCases) { metric in
                Toggle(metric.title, isOn: Binding(
                    get: { metric.isEnabled(in: menuBarMask) },
                    set: { enabled in
                        if enabled { menuBarMask |= metric.rawValue }
                        else { menuBarMask &= ~metric.rawValue }
                    }
                ))
            }
            if !daemon.sensorTemperatures.isEmpty {
                Picker("Temperature", selection: $menuBarSensor) {
                    Text("Temperature").tag("")
                    ForEach(daemon.sensorTemperatures, id: \.key) { sensor in
                        Text(verbatim: sensor.key).tag(sensor.key)
                    }
                }
                .disabled(!MenuBarMetric.temperature.isEnabled(in: menuBarMask))
            }
        }
        .settingsCard()
    }

    private var helperVersionView: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(String(format: String(localized: "App version: %@"), daemon.bundledVersion))
            Text(String(format: String(localized: "Helper version: %@"), daemon.helperVersion ?? "not installed"))
            if daemon.helperNeedsUpdate && daemon.daemonOnline {
                Text(String(localized: "Update available"))
                    .foregroundColor(.orange)
            }
        }
        .font(.caption)
        .foregroundColor(.secondary)
    }

    private var updatesSettingsView: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text("Update channel").accessibilityHidden(true)
                Spacer()
                Picker("Update channel", selection: $updateChannelRaw) {
                    Text("Stable").tag(UpdateChannel.stable.rawValue)
                    Text("Beta").tag(UpdateChannel.beta.rawValue)
                }
                .labelsHidden()
            }
            .disabled(daemon.isDownloadingUpdate || daemon.isInstallingUpdate)
            .onChange(of: updateChannelRaw) { _ in daemon.updateChannelChanged() }
            Text(String(localized: "Beta includes early releases. Switch to Stable to receive only stable updates; this does not downgrade the app."))
                .font(.caption)
                .foregroundColor(.secondary)
            Toggle(String(localized: "Automatically check for updates"), isOn: $updateChecksAutomatically)
            Toggle(String(localized: "Update helper with app"), isOn: $updateDaemonWithGUI)
                .help("When updating the app, also install the bundled helper daemon at the same time.")
            if let updateCheckMessage = daemon.updateCheckMessage {
                Text(updateCheckMessage)
                    .font(.caption)
                    .foregroundColor(daemon.appUpdateAvailable ? .orange : .secondary)
            }
            HStack(spacing: 8) {
                Button(daemon.isCheckingForUpdates ? String(localized: "Checking for updates...") : String(localized: "Check for Updates")) {
                    daemon.checkForUpdates(manual: true)
                }
                .disabled(daemon.isCheckingForUpdates)

                if daemon.appUpdateAvailable {
                    if daemon.isDownloadingUpdate {
                        ProgressView(value: daemon.updateDownloadProgress, total: 1.0)
                            .progressViewStyle(.linear)
                            .frame(maxWidth: 100)
                    } else if daemon.isInstallingUpdate {
                        Text(String(localized: "Installing..."))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    } else {
                        Button(String(localized: "Install and Restart")) {
                            confirmsUpdate = true
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.accentColor)
                    }
                }
            }
        }
        .settingsCard()
    }

    private var footerView: some View {
        HStack(spacing: 8) {
            Button {
                profileToEdit = nil
                showsSettings.toggle()
            } label: {
                Image(systemName: showsSettings ? "xmark" : "gearshape")
                    .font(.system(size: 14, weight: .semibold))
                    .frame(width: 36, height: 32)
                    .contentShape(Capsule())
                    .glassControl()
            }
            .buttonStyle(.plain)
            .help(showsSettings ? "Close settings" : "Settings")
            .accessibilityLabel(showsSettings ? Text("Close settings") : Text("Settings"))
            Spacer()
            Button {
                daemon.quit()
            } label: {
                Text("Quit Vent")
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 12)
                    .frame(height: 32)
                    .contentShape(Capsule())
                    .glassControl()
            }
            .buttonStyle(.plain)
        }
    }

    private var rpmSummaryTitle: String {
        switch daemon.controlMode {
        case .auto: return "Fan RPM"
        case .manualRPM: return "Target RPM"
        case .autoTemp: return "Auto RPM"
        }
    }

    private var rpmSummaryText: String {
        guard let rpm = rpmSummaryValue else { return "…" }
        return "\(rpm)"
    }

    private var rpmSummaryValue: Int? {
        switch daemon.controlMode {
        case .auto: return daemon.actualRPM
        case .autoTemp: return daemon.autoTemperatureRPM
        case .manualRPM: return daemon.targetRPM
        }
    }

    private var installButtonTitle: String {
        if !daemon.daemonOnline {
            return "Install Helper"
        }
        guard daemon.helperVersion != nil else {
            return "Install Helper"
        }
        return daemon.helperNeedsUpdate ? "Update Helper" : "Reinstall Helper"
    }

    private func temperatureText(_ celsius: Double?) -> String {
        guard let celsius else { return "… \(temperatureUnit.symbol)" }
        return "\(Int(temperatureUnit.convert(celsius).rounded())) \(temperatureUnit.symbol)"
    }
}

struct AutoModeView: View {
    @EnvironmentObject var daemon: VentDaemonManager

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("macOS is controlling fan speed", systemImage: "checkmark.circle.fill")
                .foregroundColor(.green)
            Text("Vent is not overriding RPM in this mode.")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .modeCard()
    }
}

private struct ProfileEditor: View {
    @EnvironmentObject private var daemon: VentDaemonManager
    @State private var draft: VentProfile
    @State private var commonRPM: Int?
    @State private var individualRPMs: [Int: Int] = [:]
    let temperatureUnit: TemperatureUnit
    let close: () -> Void

    init(profile: VentProfile, temperatureUnit: TemperatureUnit, close: @escaping () -> Void) {
        _draft = State(initialValue: profile)
        _commonRPM = State(initialValue: profile.separateFans ? nil : profile.fanRPMs.first)
        self.temperatureUnit = temperatureUnit
        self.close = close
    }

    private var name: String { draft.name.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var canSetRPM: Bool {
        draft.separateFans ? !daemon.fans.isEmpty && daemon.fans.allSatisfy(\.hasValidRange) : daemon.hasValidCommonRange
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Edit Profile").font(.headline)
            TextField("Profile name", text: $draft.name)
            Picker("Mode", selection: $draft.mode) {
                ForEach([VentMode.auto, .autoTemp, .manualRPM]) { mode in
                    Text(LocalizedStringKey(mode.title)).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            switch draft.mode {
            case .auto: EmptyView()
            case .autoTemp: temperatureControl
            case .manualRPM: rpmControls
            }
            HStack {
                Button("Cancel", role: .cancel, action: close)
                Spacer()
                Button("Save", action: save)
                    .buttonStyle(.borderedProminent)
                    .disabled(name.isEmpty || (draft.mode == .manualRPM && !canSetRPM))
            }
        }
        .settingsCard()
    }

    @ViewBuilder private var temperatureControl: some View {
        if let config = daemon.config, config.maxTargetTemperature > config.minTargetTemperature {
            let range = config.minTargetTemperature...config.maxTargetTemperature
            let temperature = Binding(
                get: { min(max(draft.targetTemperature, range.lowerBound), range.upperBound) },
                set: { draft.targetTemperature = $0 }
            )
            HStack {
                Text("Target temperature")
                Spacer()
                Text("\(Int(temperatureUnit.convert(temperature.wrappedValue).rounded())) \(temperatureUnit.symbol)")
                    .monospacedDigit()
            }
            Slider(value: temperature, in: range, step: 1) { Text("Target temperature") }
                .labelsHidden()
        } else {
            Text("Waiting for helper config...").foregroundStyle(.secondary)
        }
    }

    @ViewBuilder private var rpmControls: some View {
        Toggle("Separate fans", isOn: $draft.separateFans)
        if canSetRPM {
            if draft.separateFans {
                ForEach(daemon.fans) { fan in
                    rpmSlider("Fan #\(fan.index)", range: fan.minRPM...fan.maxRPM,
                        get: { rpm(for: fan) }, set: { individualRPMs[fan.index] = $0 })
                }
            } else {
                rpmSlider("All fans", range: daemon.commonMinRPM...daemon.commonMaxRPM,
                    get: { allFansRPM }, set: { commonRPM = $0 })
            }
        } else {
            Text("RPM range unavailable").foregroundStyle(.secondary)
        }
    }

    private func rpmSlider(_ title: LocalizedStringKey, range: ClosedRange<Int>,
                           get: @escaping () -> Int, set: @escaping (Int) -> Void) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                Spacer()
                Text("\(get()) RPM").monospacedDigit()
            }
            Slider(value: Binding(get: { Double(get()) }, set: { set(Int($0)) }),
                   in: Double(range.lowerBound)...Double(range.upperBound), step: 50) { Text(title) }
                .labelsHidden()
        }
    }

    private var allFansRPM: Int {
        min(max(commonRPM ?? daemon.commonRPM, daemon.commonMinRPM), daemon.commonMaxRPM)
    }

    private func rpm(for fan: FanState) -> Int {
        let saved = draft.fanRPMs.indices.contains(fan.index) ? draft.fanRPMs[fan.index] : fan.rpm
        return min(max(individualRPMs[fan.index] ?? saved, fan.minRPM), fan.maxRPM)
    }

    private func save() {
        var updated = draft
        updated.name = name
        if updated.mode == .autoTemp, let config = daemon.config {
            updated.targetTemperature = min(max(draft.targetTemperature, config.minTargetTemperature), config.maxTargetTemperature)
        } else if updated.mode == .manualRPM {
            guard canSetRPM else { return }
            updated.fanRPMs = updated.separateFans ? daemon.fans.map(rpm(for:)) : [allFansRPM]
        }
        daemon.updateProfile(updated)
        close()
    }
}

struct AutoTempModeView: View {
    @EnvironmentObject var daemon: VentDaemonManager
    let temperatureUnit: TemperatureUnit

    @State private var targetTemperature = 0.0
    @State private var isEditingTemperature = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Target temperature")
                        .font(.subheadline.weight(.semibold))
                    Text("Fans adjust automatically")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
                Text(formattedTemperature(targetTemperature))
                    .font(.title3.monospacedDigit().weight(.semibold))
                    .contentTransition(.numericText())
                    .animation(.interactiveSpring(response: 0.3, dampingFraction: 0.8), value: targetTemperature)
            }

            if let config = daemon.config {
                let range = config.minTargetTemperature...config.maxTargetTemperature
                let ticks = temperatureUnit.sliderTicks(in: range)
                let labelInterval = temperatureUnit == .celsius ? 10 : 20
                let labels = ticks.reduce(into: [Double: String]()) { labels, tick in
                    let displayed = Int(temperatureUnit.convert(tick).rounded())
                    if displayed.isMultiple(of: labelInterval) || tick == ticks.first || tick == ticks.last {
                        labels[tick] = String(displayed)
                    }
                }
                NativeSlider(
                    value: $targetTemperature,
                    range: range,
                    step: 1,
                    ticks: ticks,
                    labels: labels
                ) { editing in
                    isEditingTemperature = editing
                    if !editing {
                        daemon.setTargetTemperature(targetTemperature)
                    }
                }
            } else {
                Text("Waiting for helper config...")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            HStack {
                Text("Cooler")
                Spacer()
                Text("Quieter")
            }
            .font(.caption2)
            .foregroundColor(.secondary)
        }
        .modeCard()
        .onAppear { targetTemperature = daemon.targetTemperature }
        .onChange(of: daemon.targetTemperature) { newValue in
            guard !isEditingTemperature else { return }
            targetTemperature = newValue
        }
    }

    private func formattedTemperature(_ celsius: Double) -> String {
        "\(Int(temperatureUnit.convert(celsius).rounded())) \(temperatureUnit.symbol)"
    }
}

struct ManualRPMModeView: View {
    @EnvironmentObject var daemon: VentDaemonManager

    var body: some View {
        VStack(spacing: 7) {
            Toggle("Separate fans", isOn: $daemon.separateFans)
                .toggleStyle(.switch)

            if daemon.separateFans {
                if daemon.fans.count <= 2 {
                    VStack(spacing: 7) {
                        separateFanSliders
                    }
                } else {
                    ScrollView {
                        VStack(spacing: 7) {
                            separateFanSliders
                        }
                    }
                    .frame(maxHeight: 260)
                }
            } else {
                CommonFanSliderView()
                    .environmentObject(daemon)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: daemon.separateFans)
    }

    private var separateFanSliders: some View {
        ForEach(daemon.fans) { fan in
            FanSliderView(
                fan: fan,
                onRpmChange: { rpm in
                    daemon.setFan(index: fan.index, rpm: rpm)
                }
            )
        }
    }
}

struct CommonFanSliderView: View {
    @EnvironmentObject var daemon: VentDaemonManager
    @State private var sliderValue: Double = 0
    @State private var isEditingFanSlider = false

    var body: some View {
        FanSliderShell(
            title: "All fans",
            rpm: Int(sliderValue),
            currentRPM: daemon.fans.first?.currentRPM,
            minRPM: daemon.commonMinRPM,
            maxRPM: daemon.commonMaxRPM,
            isDisabled: !daemon.hasValidCommonRange,
            sliderValue: $sliderValue,
            isEditing: $isEditingFanSlider,
            onRpmChange: { daemon.setAllFans(rpm: $0) }
        )
        .onAppear { sliderValue = Double(daemon.commonRPM) }
        .onChange(of: daemon.commonRPM) { newValue in
            guard !isEditingFanSlider else { return }
            sliderValue = Double(newValue)
        }
    }
}

struct FanSliderView: View {
    let fan: FanState
    let onRpmChange: (Int) -> Void

    @State private var sliderValue: Double = 0
    @State private var isEditingFanSlider = false

    var body: some View {
        FanSliderShell(
            title: "Fan #\(fan.index)",
            rpm: Int(sliderValue),
            currentRPM: fan.currentRPM,
            minRPM: fan.minRPM,
            maxRPM: fan.maxRPM,
            isDisabled: !fan.hasValidRange,
            sliderValue: $sliderValue,
            isEditing: $isEditingFanSlider,
            onRpmChange: onRpmChange
        )
        .onAppear { sliderValue = Double(fan.rpm) }
        .onChange(of: fan.rpm) { newValue in
            guard !isEditingFanSlider else { return }
            sliderValue = Double(newValue)
        }
    }
}

struct FanSliderShell: View {
    let title: String
    let rpm: Int
    let currentRPM: Int?
    let minRPM: Int
    let maxRPM: Int
    let isDisabled: Bool
    @Binding var sliderValue: Double
    @Binding var isEditing: Bool
    let onRpmChange: (Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                VStack(alignment: .leading, spacing: 0) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                    if let currentRPM {
                        Text("Current \(currentRPM) RPM")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                            .contentTransition(.numericText())
                            .animation(.interactiveSpring(response: 0.3, dampingFraction: 0.8), value: currentRPM)
                    }
                }
                Spacer()
                Text("\(rpm) RPM")
                    .font(.subheadline.monospacedDigit().weight(.semibold))
                    .contentTransition(.numericText())
                    .animation(.interactiveSpring(response: 0.3, dampingFraction: 0.8), value: rpm)
            }

            if maxRPM > minRPM {
                let range = Double(minRPM)...Double(maxRPM)
                let labels = Set(SliderScale.multiples(of: 1000, in: range) + [range.lowerBound, range.upperBound])
                NativeSlider(
                    value: $sliderValue,
                    range: range,
                    step: 50,
                    ticks: SliderScale.multiples(of: 500, in: range),
                    labels: Dictionary(uniqueKeysWithValues: labels.map { ($0, String(Int($0))) }),
                    isEnabled: !isDisabled
                ) { editing in
                    isEditing = editing
                    if !editing {
                        onRpmChange(Int(sliderValue))
                    }
                }

            } else {
                Text("RPM range unavailable")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .modeCard()
    }
}

public enum TemperatureUnit: String, CaseIterable, Identifiable {
    case celsius
    case fahrenheit

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .celsius: return "°C"
        case .fahrenheit: return "°F"
        }
    }

    public var symbol: String { title }

    func sliderTicks(in range: ClosedRange<Double>) -> [Double] {
        if self == .celsius { return SliderScale.multiples(of: 5, in: range) }
        // Keep only round °F values the helper can represent in whole °C.
        return SliderScale.multiples(of: 1, in: range).filter {
            convert($0).rounded().truncatingRemainder(dividingBy: 5) == 0
        }
    }

    public func convert(_ celsius: Double) -> Double {
        switch self {
        case .celsius:
            return celsius
        case .fahrenheit:
            return celsius * 9 / 5 + 32
        }
    }
}

private extension View {
    func glassControl() -> some View {
        Group {
            if #available(macOS 26, *) {
                glassEffect(.regular.interactive(), in: .capsule)
            } else {
                background(.regularMaterial, in: Capsule())
            }
        }
        .glassRim(Capsule())
    }

    func glassRim(_ shape: some InsettableShape) -> some View {
        overlay {
            shape.strokeBorder(LinearGradient(
                colors: [.white.opacity(0.55), .white.opacity(0.06), .white.opacity(0.22)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            ), lineWidth: 0.7)
            .allowsHitTesting(false)
        }
    }

    func modeCard() -> some View {
        padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background {
                if #available(macOS 26, *) {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(.white.opacity(0.1))
                        .glassEffect(.regular, in: .rect(cornerRadius: 12))
                } else {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.white.opacity(0.08))
                }
            }
    }

    func settingsCard() -> some View {
        let shape = RoundedRectangle(cornerRadius: 15, style: .continuous)
        return padding(11)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.primary.opacity(0.055), in: shape)
            .overlay {
                shape.strokeBorder(.white.opacity(0.2), lineWidth: 0.6)
                    .allowsHitTesting(false)
            }
    }

    func settingsSelection(_ selected: Bool, tint: Color? = nil) -> some View {
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        return frame(maxWidth: .infinity, minHeight: 30)
            .foregroundStyle(tint ?? (selected ? Color.blue : Color.primary))
            .background(selected ? Color.blue.opacity(0.18) : Color.primary.opacity(0.06), in: shape)
            .overlay {
                shape.strokeBorder(.white.opacity(selected ? 0.35 : 0.15), lineWidth: 0.6)
                    .allowsHitTesting(false)
            }
            .contentShape(Rectangle())
    }
}

private struct SettingsToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(spacing: 8) {
                configuration.label
                Spacer(minLength: 8)
                Capsule()
                    .fill(configuration.isOn ? Color.blue : Color.secondary.opacity(0.35))
                    .frame(width: 31, height: 18)
                    .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                        Circle()
                            .fill(.white)
                            .padding(2)
                    }
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 26)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) { configuration.label }
                .toggleStyle(.switch)
        }
    }
}
