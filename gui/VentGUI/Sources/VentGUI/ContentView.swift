import SwiftUI
import ServiceManagement

struct ContentView: View {
    @EnvironmentObject var daemon: VentDaemonManager
    var onPanelHeightChange: ((CGFloat) -> Void)?
    @Environment(\.colorScheme) private var systemScheme
    @AppStorage(VentLanguage.key) private var language = VentLanguage.en
    @AppStorage(VentTheme.key) private var theme = VentTheme.system
    private var isLight: Bool { (theme.scheme ?? systemScheme) == .light }
    private var warningColor: Color {
        isLight ? Color(red: 0.47, green: 0.20, blue: 0.01) : Color(red: 1, green: 0.76, blue: 0.40)
    }

    private var destructiveColor: Color {
        if theme.accent == nil { return .red }
        return isLight ? Color(red: 0.68, green: 0.04, blue: 0.10) : Color(red: 1, green: 0.53, blue: 0.55)
    }

    @State private var showsThemes = false
    private var isVoid: Bool { theme == .bornInVoid }
    @AppStorage("temperatureUnit") private var temperatureUnitRaw = TemperatureUnit.celsius.rawValue
    @AppStorage(VentDaemonManager.updateChecksEnabledKey) private var updateChecksAutomatically = true
    @AppStorage(UpdateChannel.preferenceKey) private var updateChannelRaw = UpdateChannel.stable.rawValue
    @AppStorage("launchAtLogin") private var launchAtLogin = false
    @AppStorage("updateDaemonWithGUI") private var updateDaemonWithGUI = true
    @AppStorage("loudFanNotificationEnabled") private var loudFanNotificationEnabled = false
    @AppStorage(MenuBarMetric.sensorKey) private var menuBarSensor = ""
    @AppStorage(MenuBarMetric.preferenceKey) private var menuBarMask = MenuBarMetric.icon.rawValue
    @State private var confirmsUpdate = false
    @State private var showsLegacyHelp = false
    @State private var launchAtLoginError: String?
    @State private var showsSettings = false
    @State private var settingsSection = SettingsSection.general
    @State private var showsProfileNameInput = false
    @State private var newProfileName = ""
    @State private var profileToEdit: VentProfile?

    private var temperatureUnit: TemperatureUnit {
        TemperatureUnit(rawValue: temperatureUnitRaw) ?? .celsius
    }

    var body: some View {
        GeometryReader { panel in
            panelContent(height: panel.size.height)
                .environment(\.colorScheme, theme.scheme ?? systemScheme)
                .environment(\.ventTheme, theme)
                .environment(\.locale, Locale(identifier: language.rawValue))
                .onChange(of: language) { _ in
                    if !daemon.isDownloadingUpdate { daemon.updateCheckMessage = nil }
                }
                .accentColor(theme.accent)
        }
    }

    private func panelContent(height: CGFloat) -> some View {
        VStack(spacing: 7) {
            panelHeader
            fittedScrollView(panelHeight: height)

            Divider()
            footerView
        }
        .padding(.horizontal, 12)
        .padding(.top, 12)
        .padding(.bottom, 5)
        .background {
            let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
            if theme.illustrated {
                shape.fill(theme.background)
            } else if isVoid {
                shape.fill(theme.surface)
                    .overlay(shape.fill(theme.background).opacity(0.42))
            } else {
                shape.fill(.ultraThinMaterial)
                    .background(Color(nsColor: .windowBackgroundColor).opacity(0.58), in: shape)
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(theme.accent?.opacity(theme.illustrated ? 0.16 : 0.42) ?? Color.white.opacity(0.22), lineWidth: 0.7)
        )
        .compositingGroup()
        .accessibilityHidden(showsThemes)
        .disabled(showsThemes)
        .overlay {
            if showsThemes {
                ThemeChooser(selection: $theme, isPresented: $showsThemes)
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

    private var settingsVisible: Bool {
        showsSettings && (daemon.hasCompletedOnboarding || daemon.daemonOnline)
    }

    private func fittedScrollView(panelHeight: CGFloat) -> some View {
        GeometryReader { viewport in
            let chromeHeight = panelHeight - viewport.size.height
            ScrollView {
                VStack(spacing: 7) {
                    if settingsVisible {
                        settingsView
                    } else if !daemon.hasCompletedOnboarding && !daemon.daemonOnline {
                        OnboardingView()
                    } else {
                        mainView
                    }
                }
                .frame(maxWidth: .infinity)
                .onGeometryChange(for: CGFloat.self) { content in
                    ceil(content.size.height + chromeHeight)
                } action: { height in
                    // Finish the SwiftUI layout before changing the hosting window.
                    DispatchQueue.main.async { onPanelHeightChange?(height) }
                }
            }
            .id(settingsVisible ? settingsSection : nil)
            .id(profileToEdit?.id)
        }
    }

    @ViewBuilder
    private var mainView: some View {
        if daemon.daemonOnline {
            if daemon.helperNeedsUpdate && !daemon.isInstalling && !daemon.isUninstalling {
                Button {
                    settingsSection = .general
                    showsSettings = true
                } label: {
                    HStack(spacing: 4) {
                        Label("Update Helper", systemImage: "arrow.down.circle.fill")
                        Image(systemName: "chevron.right")
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(warningColor)
                }
                .buttonStyle(.plain)
            }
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
                    .font(.caption.weight(.medium))
                    .modifier(PanelCaption())
                Text(temperatureText(daemon.averageTemperature))
                    .font(.system(size: theme.illustrated ? 26 : 31, weight: .semibold, design: .rounded))
                    .foregroundColor(isVoid ? theme.accent : nil)
                    .contentTransition(.numericText())
                    .animation(.interactiveSpring(response: 0.3, dampingFraction: 0.8), value: daemon.averageTemperature)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 1) {
                Text(LocalizedStringKey(rpmSummaryTitle))
                    .font(.caption.weight(.medium))
                    .modifier(PanelCaption())
                Text(rpmSummaryText)
                    .font(theme.illustrated
                          ? .system(size: 26, weight: .semibold, design: .rounded).monospacedDigit()
                          : .title3.monospacedDigit().weight(.semibold))
                    .foregroundColor(isVoid ? theme.highlight : nil)
                    .contentTransition(.numericText())
                    .animation(.interactiveSpring(response: 0.3, dampingFraction: 0.8), value: rpmSummaryText)
            }
        }
        .padding(.horizontal, theme.illustrated ? 11 : 8)
        .padding(.vertical, theme.illustrated ? 9 : 7)
        .background {
            if theme.accent != nil {
                ThemeBanner(theme: theme)
            } else if #available(macOS 26, *) {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(.white.opacity(0.1))
                    .glassEffect(.regular, in: .rect(cornerRadius: 14))
            } else {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(.white.opacity(0.08))
            }
        }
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
                    Text(String(format: VentLanguage.text("Fans at %d%% — may be loud"), Int(level * 100)))
                        .font(.caption2)
                }
                .foregroundColor(warningColor)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 3)
                .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: fansNoiseLevel != nil)
    }

    private var profilePickerView: some View {
        ProfileRows(spacing: 6) {
            ForEach(daemon.profiles) { profile in
                let isSelected = daemon.selectedProfileID == profile.id
                Button {
                    daemon.applyProfile(profile)
                } label: {
                    // Reserve the bold width so selecting a profile never wraps the next button.
                    Text(profile.name)
                        .fontWeight(.semibold)
                        .hidden()
                        .overlay {
                            Text(profile.name).fontWeight(isSelected ? .semibold : .regular)
                                .foregroundColor(theme.accent == nil ? nil : (isSelected ? theme.selectedInk : (isLight ? Color.black : Color.white)))
                        }
                        .font(.caption)
                        .lineLimit(1)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(theme.accent == nil
                                    ? (isSelected ? theme.highlight.opacity(0.22) : Color.primary.opacity(0.06))
                                    : (isSelected ? theme.highlight : theme.surface))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .stroke(isSelected ? theme.highlight : Color.primary.opacity(0.12), lineWidth: isSelected ? 1.2 : 0.7)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(profile.name))
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .help(profile.name)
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
            .background(theme.accent == nil ? Color.clear : theme.surface, in: RoundedRectangle(cornerRadius: 8))
            .disabled(!daemon.daemonOnline)
            .accessibilityLabel(Text("Save Profile"))
        }
    }

    private var modePicker: some View {
        Picker("Mode", selection: Binding(
            get: { daemon.controlMode },
            set: { daemon.setControlMode($0) }
        )) {
            ForEach([VentMode.auto, .autoTemp, .manualRPM]) { mode in
                Text(LocalizedStringKey(mode.title)).tag(mode)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .modifier(ModePickerStyle())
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
                .modifier(PanelCaption())
                .symbolVariant(.slash)
            Text("Vent needs setup")
                .font(.headline)
            Text("Open settings to install or update the helper.")
                .font(.caption)
                .modifier(PanelCaption())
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
                            .background(theme.accent == nil ? Color.clear : theme.surface,
                                        in: RoundedRectangle(cornerRadius: 7))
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

            switch settingsSection {
            case .general: generalSettings
            case .profiles: profileSettings
            case .menuBar: menuBarSettings
            case .updates: updatesSettingsView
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

    private var generalSettings: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Appearance")
                    Spacer()
                    Button { showsThemes = true } label: {
                        ThemeSample(theme: theme, compact: true, selected: false)
                            .frame(width: 158, height: 26)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("Appearance"))
                    .accessibilityValue(Text(theme.title))
                }
                Divider()
                HStack {
                    Text("Language")
                    Spacer()
                    Picker("Language", selection: $language) {
                        ForEach(VentLanguage.allCases, id: \.self) { value in
                            Text(verbatim: value.name).tag(value)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .frame(width: 158)
                }
                Divider()
                Text(VentLanguage.text("Temperature Unit"))
                    .font(.caption)
                    .modifier(PanelCaption())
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
                Toggle(VentLanguage.text("Launch at Login"), isOn: $launchAtLogin)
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
                Toggle(VentLanguage.text("Notify when fans are loud"), isOn: $loudFanNotificationEnabled)
                    .onChange(of: loudFanNotificationEnabled) { newValue in
                        daemon.loudFanNotificationsChanged(enabled: newValue)
                    }
                Text(VentLanguage.text("Useful for hearing impaired"))
                    .font(.caption)
                    .modifier(PanelCaption())
            }
            .settingsCard()

            VStack(alignment: .leading, spacing: 7) {
                Text(VentLanguage.text("Helper"))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                helperVersionView
                Button {
                    daemon.installOrUpdateDaemon()
                } label: {
                    Text(daemon.isInstalling ? VentLanguage.text("Installing...") : installButtonTitle)
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity, minHeight: 30)
                        .foregroundStyle(theme.illustrated ? theme.highlight : (isVoid ? Color.black : Color.white))
                        .background(theme.illustrated ? theme.highlight.opacity(0.12) : theme.accent ?? Color(red: 0.02, green: 0.32, blue: 0.72),
                                    in: RoundedRectangle(cornerRadius: 7))
                }
                .buttonStyle(.plain)
                .disabled(daemon.isInstalling || daemon.isUninstalling)
                if daemon.daemonOnline, daemon.helperVersion != nil {
                    Button {
                        daemon.confirmAndUninstallDaemon()
                    } label: {
                        Text(daemon.isUninstalling ? VentLanguage.text("Removing...") : VentLanguage.text("Uninstall Helper"))
                            .fontWeight(.medium)
                            .settingsSelection(false, tint: isLight
                                ? Color(red: 0.68, green: 0.04, blue: 0.10)
                                : Color(red: 1, green: 0.56, blue: 0.58))
                    }
                    .buttonStyle(.plain)
                    .disabled(daemon.isInstalling || daemon.isUninstalling)
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                if isLight && !theme.illustrated {
                    RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.86))
                } else {
                    ModeCardBackground(settings: true)
                }
            }

            if daemon.legacyHelperLoaded {
                HStack(spacing: 8) {
                    Text("Fan Control (fanctld) is also running")
                        .font(.callout.weight(.medium))
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    Button("Disable…") { showsLegacyHelp = true }
                        .fixedSize()
                        .disabled(daemon.isInstalling || daemon.isUninstalling)
                }
                .settingsCard()
                .alert("Disable Fan Control?", isPresented: $showsLegacyHelp) {
                    Button("Disable Fan Control", role: .destructive) { daemon.disableLegacyHelper() }
                    Button("Cancel", role: .cancel) {}
                } message: {
                    Text("This stops the separate fanctld service and prevents it from starting again. Vent (ventd) stays installed and running. macOS will ask for administrator approval.")
                }
            }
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
                                    .foregroundStyle(Color.accentColor)
                                    .accessibilityHidden(true)
                            }
                            Image(systemName: "pencil")
                                .modifier(PanelCaption())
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
        VStack(alignment: .leading, spacing: 3) {
            Text(String(format: VentLanguage.text("App version: %@"), daemon.bundledVersion))
            Text(String(format: VentLanguage.text("Helper version: %@"), daemon.helperVersion ?? VentLanguage.text("not installed")))
            if daemon.helperNeedsUpdate && daemon.daemonOnline {
                Text(VentLanguage.text("Update available"))
                    .fontWeight(.semibold)
                    .foregroundColor(warningColor)
            }
        }
        .font(.callout.monospacedDigit())
        .foregroundColor(.primary)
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
            Text(VentLanguage.text("Beta offers the newest stable or beta version. Switching to Stable never downgrades Vent."))
                .font(.caption)
                .modifier(PanelCaption())
            Toggle(VentLanguage.text("Automatically check for updates"), isOn: $updateChecksAutomatically)
            Toggle(VentLanguage.text("Update helper with app"), isOn: $updateDaemonWithGUI)
                .help("When updating the app, also install the bundled helper daemon at the same time.")
            Divider()
            VStack(spacing: 8) {
                if daemon.isCheckingForUpdates {
                    Text("Checking for updates...")
                } else if daemon.isDownloadingUpdate {
                    ProgressView(value: daemon.updateDownloadProgress, total: 1) {
                        Text(daemon.updateCheckMessage ?? "")
                            .monospacedDigit()
                    }
                    .progressViewStyle(.linear)
                } else if daemon.isInstallingUpdate {
                    Text("Installing...")
                } else {
                    if let message = daemon.updateCheckMessage {
                        Text(message)
                            .multilineTextAlignment(.center)
                            .modifier(PanelCaption())
                    }
                    if daemon.appUpdateAvailable {
                        Button { confirmsUpdate = true } label: {
                            Text("Install and Restart").settingsSelection(true)
                        }
                        .buttonStyle(.plain)
                    }
                    Button { daemon.checkForUpdates(manual: true) } label: {
                        Text("Check for Updates").settingsSelection(!daemon.appUpdateAvailable)
                    }
                    .buttonStyle(.plain)
                }
            }
            .font(.caption)
            .frame(maxWidth: .infinity)
        }
        .settingsCard()
    }

    private var panelHeader: some View {
        (settingsVisible ? Text("Settings") : Text(verbatim: "Vent"))
            .font(.system(.headline, design: theme.design))
            .foregroundColor(theme.accent)
            .shadow(color: isVoid ? .black : .clear, radius: 3)
            .frame(maxWidth: .infinity)
            .background {
                if isVoid {
                    VoidStars()
                }
            }
    }

    private var footerView: some View {
        HStack {
            Button {
                profileToEdit = nil
                showsSettings.toggle()
            } label: {
                Image(systemName: settingsVisible ? "xmark" : "gearshape")
                    .font(.system(size: 12, weight: .semibold))
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .foregroundColor(theme.accent)
            .background(theme.accent == nil ? Color.clear : theme.surface, in: Circle())
            .help(settingsVisible ? "Close settings" : "Settings")
            .accessibilityLabel(settingsVisible ? Text("Close settings") : Text("Settings"))
            Spacer()
            if daemon.appUpdateAvailable, let version = daemon.latestReleaseVersion,
               !settingsVisible, profileToEdit == nil, daemon.hasCompletedOnboarding || daemon.daemonOnline {
                Button {
                    settingsSection = .updates
                    showsSettings = true
                } label: {
                    Label(version, systemImage: "arrow.down.circle.fill")
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                }
                .buttonStyle(.plain)
                .foregroundColor(theme.accent ?? .accentColor)
                .accessibilityLabel(Text(String(format: VentLanguage.text("Version %@ is available"), version)))
                Spacer()
            }
            Button(VentLanguage.text("Quit Vent")) {
                daemon.quit()
            }
            .buttonStyle(.plain)
            .font(.caption.weight(.semibold))
            .foregroundColor(destructiveColor)
            .padding(.horizontal, theme.accent == nil ? 0 : 8)
            .frame(minHeight: 24)
            .background(theme.accent == nil ? Color.clear : theme.surface, in: Capsule())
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
            return VentLanguage.text("Install Helper")
        }
        guard daemon.helperVersion != nil else {
            return VentLanguage.text("Install Helper")
        }
        return daemon.helperNeedsUpdate ? VentLanguage.text("Update Helper") : VentLanguage.text("Reinstall Helper")
    }

    private func temperatureText(_ celsius: Double?) -> String {
        guard let celsius else { return "… \(temperatureUnit.symbol)" }
        return "\(Int(temperatureUnit.convert(celsius).rounded())) \(temperatureUnit.symbol)"
    }
}

private struct ProfileRows: Layout {
    let spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        rows(width: proposal.width ?? .infinity, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let layout = rows(width: bounds.width, subviews: subviews)
        for (subview, frame) in zip(subviews, layout.frames) {
            subview.place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                          anchor: .topLeading, proposal: ProposedViewSize(frame.size))
        }
    }

    private func rows(width: CGFloat, subviews: Subviews) -> (size: CGSize, frames: [CGRect]) {
        var cursor = CGPoint.zero
        var rowHeight: CGFloat = 0
        var usedWidth: CGFloat = 0
        var frames: [CGRect] = []
        for subview in subviews {
            let ideal = subview.sizeThatFits(.unspecified)
            let size = CGSize(width: min(ideal.width, width), height: ideal.height)
            if cursor.x > 0 && cursor.x + size.width > width {
                cursor.x = 0
                cursor.y += rowHeight + spacing
                rowHeight = 0
            }
            let frame = CGRect(origin: cursor, size: size)
            frames.append(frame)
            usedWidth = max(usedWidth, frame.maxX)
            rowHeight = max(rowHeight, size.height)
            cursor.x += size.width + spacing
        }
        return (CGSize(width: usedWidth, height: cursor.y + rowHeight), frames)
    }
}

struct AutoModeView: View {
    @Environment(\.ventTheme) private var theme
    @EnvironmentObject var daemon: VentDaemonManager

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("macOS is controlling fan speed", systemImage: "checkmark.circle.fill")
                .foregroundColor(theme.illustrated ? theme.accent : .green)
            Text("Vent is not overriding RPM in this mode.")
                .font(.caption)
                .modifier(PanelCaption())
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
            NativeSlider.temperature(temperature, range: range, unit: temperatureUnit)
        } else {
            Text("Waiting for helper config...").modifier(PanelCaption())
        }
    }

    @ViewBuilder private var rpmControls: some View {
        Toggle("Separate fans", isOn: $draft.separateFans)
        if canSetRPM {
            if draft.separateFans {
                ForEach(daemon.fans) { fan in
                    rpmSlider(String(format: VentLanguage.text("Fan #%d"), fan.index), range: fan.minRPM...fan.maxRPM,
                        get: { rpm(for: fan) }, set: { individualRPMs[fan.index] = $0 })
                }
            } else {
                rpmSlider(VentLanguage.text("All fans"), range: daemon.commonMinRPM...daemon.commonMaxRPM,
                    get: { allFansRPM }, set: { commonRPM = $0 })
            }
        } else {
            Text("RPM range unavailable").modifier(PanelCaption())
        }
    }

    private func rpmSlider(_ title: String, range: ClosedRange<Int>,
                           get: @escaping () -> Int, set: @escaping (Int) -> Void) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                Spacer()
                Text("\(get()) RPM").monospacedDigit()
            }
            NativeSlider.rpm(Binding(get: { Double(get()) }, set: { set(Int($0)) }),
                             range: range, title: Text(title))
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
    @Environment(\.ventTheme) private var theme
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
                        .modifier(PanelCaption())
                }
                Spacer()
                Text(formattedTemperature(targetTemperature))
                    .foregroundColor(theme.accent)
                    .font(.title3.monospacedDigit().weight(.semibold))
                    .contentTransition(.numericText())
                    .animation(.interactiveSpring(response: 0.3, dampingFraction: 0.8), value: targetTemperature)
            }

            if let config = daemon.config {
                let range = config.minTargetTemperature...config.maxTargetTemperature
                NativeSlider.temperature($targetTemperature, range: range, unit: temperatureUnit) { editing in
                    isEditingTemperature = editing
                    if !editing {
                        daemon.setTargetTemperature(targetTemperature)
                    }
                }
            } else {
                Text("Waiting for helper config...")
                    .font(.caption)
                    .modifier(PanelCaption())
            }

            HStack {
                Text("Cooler")
                Spacer()
                Text("Quieter")
            }
            .font(.caption)
            .modifier(PanelCaption())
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
                separateFanSliders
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
            title: VentLanguage.text("All fans"),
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
            title: String(format: VentLanguage.text("Fan #%d"), fan.index),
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
                            .modifier(PanelCaption())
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
                NativeSlider.rpm($sliderValue, range: minRPM...maxRPM, title: Text(title),
                                 isEnabled: !isDisabled) { editing in
                    isEditing = editing
                    if !editing {
                        onRpmChange(Int(sliderValue))
                    }
                }

            } else {
                Text("RPM range unavailable")
                    .font(.caption)
                    .modifier(PanelCaption())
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

private struct ModePickerStyle: ViewModifier {
    @Environment(\.ventTheme) private var theme

    func body(content: Content) -> some View {
        if theme.illustrated {
            content.controlSize(.large)
        } else {
            content.modeCard()
        }
    }
}

private struct PanelCaption: ViewModifier {
    @Environment(\.ventTheme) private var theme

    func body(content: Content) -> some View {
        content.foregroundColor(theme.accent == nil ? .secondary : theme.caption)
    }
}

private extension View {
    func modeCard() -> some View {
        padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background { ModeCardBackground() }
    }

    func settingsCard() -> some View {
        padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background { ModeCardBackground(settings: true) }
    }

    func settingsSelection(_ selected: Bool, tint: Color? = nil) -> some View {
        frame(maxWidth: .infinity, minHeight: 30)
            .foregroundStyle(tint ?? (selected ? Color.accentColor : Color.primary))
            .background(
                selected ? Color.accentColor.opacity(0.18) : Color.primary.opacity(0.06),
                in: RoundedRectangle(cornerRadius: 7)
            )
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
                    .fill(configuration.isOn ? Color.accentColor : Color.secondary.opacity(0.35))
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
