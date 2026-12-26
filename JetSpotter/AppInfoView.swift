import SwiftUI

struct AppInfoView: View {
    @Environment(\.openURL) private var openURL

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    var body: some View {
        List {
            Section("Application Information".translated) {
                row("Application Version".translated, version)
                row("Device Information".translated, DeviceInfo.summary)
            }

            Section("Developer Updates".translated) {
                link("GitHub Page".translated, "chevron.left.forwardslash.chevron.right", to: Contact.repositoryLink)
                link("X Profile".translated, "at", to: Contact.xLink)
                link("Discord Server".translated, "bubble.left.and.bubble.right", to: Contact.discordLink)
            }
        }
        .navigationTitle(SettingsPage.appInfo.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func link(_ title: String, _ icon: String, to destination: URL) -> some View {
        Button {
            Haptics.play(.press)
            openURL(destination)
        } label: {
            HStack {
                Label(title, systemImage: icon)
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

    private func row(_ title: String, _ value: String) -> some View {
        LabeledContent(title) {
            // Gets a little smaller with large text to stay on one line.
            Text(value)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        }
    }
}

#Preview {
    NavigationStack { AppInfoView() }
}
