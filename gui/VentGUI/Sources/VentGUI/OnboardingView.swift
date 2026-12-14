import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var daemon: VentDaemonManager
    @AppStorage("loudFanNotificationEnabled") private var loudFanNotificationEnabled = false
    @State private var currentStep = 0

    private let steps: [OnboardingStep] = [
        OnboardingStep(
            icon: "fanblades",
            title: VentLanguage.text("Welcome to Vent"),
            description: VentLanguage.text("Vent controls your Mac's fans based on\ntemperature — quieter when cool,\nstronger when hot.")
        ),
        OnboardingStep(
            icon: "gearshape.2",
            title: VentLanguage.text("Privileged Helper"),
            description: VentLanguage.text("Vent needs a helper daemon with\nadmin access to control the fans.\nYou'll be asked for your password.")
        ),
        OnboardingStep(
            icon: "arrow.triangle.2.circlepath",
            title: VentLanguage.text("Independent Updates"),
            description: VentLanguage.text("The helper can be updated separately\nfrom the app — just click\n\"Update Helper\" in Settings anytime.")
        ),
        OnboardingStep(
            icon: "bell.badge",
            title: VentLanguage.text("Loud Fan Alerts"),
            description: VentLanguage.text("Get a notification when fans are\nrunning at high speed.")
        ),
    ]

    private var isInstallStep: Bool {
        currentStep == steps.count - 1
    }

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            Image(systemName: steps[currentStep].icon)
                .font(.system(size: 40))
                .foregroundColor(.accentColor)
                .symbolRenderingMode(.hierarchical)
                .frame(height: 50)

            Spacer().frame(height: 20)

            Text(steps[currentStep].title)
                .font(.title2.weight(.semibold))

            Spacer().frame(height: 8)

            Text(steps[currentStep].description)
                .font(.callout)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            if isInstallStep {
                Spacer().frame(height: 12)
                Toggle(VentLanguage.text("Notify when fans are loud"), isOn: $loudFanNotificationEnabled)
                    .toggleStyle(.switch)
                    .font(.callout)
                Text(VentLanguage.text("Useful for hearing impaired"))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            HStack(spacing: 4) {
                ForEach(0..<steps.count, id: \.self) { index in
                    Circle()
                        .fill(currentStep == index ? Color.accentColor : Color.primary.opacity(0.2))
                        .frame(width: 7, height: 7)
                }
            }

            Spacer().frame(height: 16)

            VStack(spacing: 8) {
                if isInstallStep {
                    if daemon.isInstalling {
                        ProgressView(VentLanguage.text("Installing..."))
                            .progressViewStyle(.linear)
                    } else {
                        Button(VentLanguage.text("Install Helper")) {
                            daemon.installOrUpdateDaemon()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.accentColor)
                        .keyboardShortcut(.defaultAction)

                        Button(VentLanguage.text("Skip for now — I'll do it later")) {
                            completeOnboarding()
                        }
                        .buttonStyle(.plain)
                        .font(.caption)
                        .foregroundColor(.secondary)
                    }
                } else {
                    Button(VentLanguage.text("Next")) {
                        currentStep += 1
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.accentColor)
                    .keyboardShortcut(.defaultAction)

                    Button(VentLanguage.text("Skip")) {
                        completeOnboarding()
                    }
                    .buttonStyle(.plain)
                    .font(.caption)
                    .foregroundColor(.secondary)
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 32)
        .frame(width: 280, height: 380)
    }

    private func completeOnboarding() {
        daemon.hasCompletedOnboarding = true
    }
}

private struct OnboardingStep {
    let icon: String
    let title: String
    let description: String
}
