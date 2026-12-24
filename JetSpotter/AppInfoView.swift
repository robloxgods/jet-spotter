import SwiftUI

struct AppInfoView: View {
    @Environment(\.openURL) private var openURL

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    var body: some View {
        List {
            Section("Application Information") {
                row("Application Version", version)
                row("Device Information", DeviceInfo.summary)
            }

            Section("Developer Updates") {
                Button {
                    Haptics.play(.press)
                    openURL(Contact.repositoryLink)
                } label: {
                    HStack {
                        Label("GitHub", systemImage: "chevron.left.forwardslash.chevron.right")
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .accessibilityHidden(true)
                    }
                }
                .tint(.primary)
                .listItemTint(.primary)
                .accessibilityAddTraits(.isLink)
            }
        }
        .navigationTitle(SettingsPage.appInfo.rawValue)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ title: String, _ value: String) -> some View {
        LabeledContent(title) {
            // Long device names get a little smaller to stay on one line.
            Text(value)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        }
    }
}

#Preview {
    NavigationStack { AppInfoView() }
}
