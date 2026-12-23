import SwiftUI

struct SettingsView: View {
    @Environment(AppNavigation.self) private var navigation
    @AppStorage(AppTheme.storageKey) private var theme: AppTheme = .system
    @AppStorage(AppNavigation.restartKey) private var restartsOnLastPage = false
    @State private var isShowingRestartInfo = false
    @State private var isReporting = false

    var body: some View {
        @Bindable var navigation = navigation
        NavigationStack(path: $navigation.settingsPath) {
            Form {
                Section("Appearance") {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Theme")
                        Picker("Theme", selection: $theme) {
                            ForEach(AppTheme.allCases) { theme in
                                Text(theme.rawValue).tag(theme)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                    .padding(.vertical, 4)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("App Icon")
                        AppIconPicker()
                    }
                    .padding(.vertical, 4)
                }

                Section("Options") {
                    restartSwitch
                }

                Section("Information") {
                    links(to: SettingsPage.information)
                }

                Section("Help and Legal") {
                    links(to: SettingsPage.helpAndLegal)
                    Button {
                        isReporting = true
                    } label: {
                        SettingsLabel(title: "Report Issue", icon: "flag.fill", color: .red)
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationDestination(for: AppPage.self, destination: \.view)
            .sheet(isPresented: $isReporting) {
                ReportIssueMenu()
            }
        }
    }

    private func links(to pages: [SettingsPage]) -> some View {
        ForEach(pages) { page in
            NavigationLink(value: AppPage.settings(page)) {
                SettingsLabel(title: page.rawValue, icon: page.icon, color: .primary)
            }
        }
    }

    private var restartSwitch: some View {
        HStack(spacing: 4) {
            Text("Restart on last page")
                .accessibilityHidden(true)
            Button {
                isShowingRestartInfo = true
            } label: {
                Image(systemName: "info.circle")
                    .foregroundStyle(.secondary)
                    .frame(width: 36, height: 36)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("About Restart on last page")
            .popover(isPresented: $isShowingRestartInfo) {
                Text("Opens the app to where you left off instead of on the home page when you re-open it after closing.")
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(width: 250, alignment: .leading)
                    .padding(16)
                    .presentationCompactAdaptation(.popover)
            }
            Spacer(minLength: 0)
            Toggle("Restart on last page", isOn: $restartsOnLastPage)
                .labelsHidden()
        }
    }
}

private struct SettingsLabel: View {
    let title: String
    let icon: String
    let color: Color

    var body: some View {
        Label {
            Text(title)
        } icon: {
            Image(systemName: icon)
        }
        .foregroundStyle(color)
        .tint(color)
        .listItemTint(color)
    }
}

#Preview {
    SettingsView()
        .environment(AppNavigation())
}
