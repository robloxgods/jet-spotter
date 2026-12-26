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
                link("GitHub Page".translated, to: Contact.repositoryLink) {
                    Image(systemName: "chevron.left.forwardslash.chevron.right")
                }
                link("X Profile".translated, to: Contact.xLink) {
                    // SF Symbols has no X logo, but this character looks like it.
                    Text(verbatim: "𝕏")
                        .font(.title.bold())
                        .accessibilityHidden(true)
                }
                link("Discord Server".translated, to: Contact.discordLink) {
                    Image(systemName: "bubble.left.and.bubble.right")
                }
            }
        }
        .navigationTitle(SettingsPage.appInfo.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func link(
        _ title: String,
        to destination: URL,
        @ViewBuilder icon: () -> some View
    ) -> some View {
        Button {
            Haptics.play(.press)
            openURL(destination)
        } label: {
            HStack {
                Label { Text(title) } icon: { icon() }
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
