import SwiftUI

enum Contact {
    static let email = "unknownyayuseryay@gmail.com"
    static let emailLink = URL(string: "mailto:\(email)?subject=JetSpotter%20issue")!
    static let repositoryLink = URL(string: "https://github.com/robloxgods/jet-spotter")!
    static let xLink = URL(string: "https://x.com/JetSpotterGame")!
    static let discordLink = URL(string: "https://discord.gg/nxdyXKJ3nN")!
    static let githubLink = URL(string: "https://github.com/robloxgods/jet-spotter/issues/new")!
}

/// Asks how to report an issue.
struct ReportIssuePopup: View {
    let close: () -> Void
    @Environment(\.openURL) private var openURL
    @State private var hasNoEmailApp = false

    var body: some View {
        if hasNoEmailApp {
            PopupText(title: "No email app found".translated, details: "You can send your report to %@.".translated(with: Contact.email))
            HStack(spacing: 10) {
                PopupButton("OK".translated, .white, action: close)
                PopupButton("Copy Address".translated, .blue) {
                    UIPasteboard.general.string = Contact.email
                    close()
                }
            }
        } else {
            PopupText(title: "Report Issue".translated)
            VStack(spacing: 10) {
                PopupButton("Report via GitHub".translated, .red) {
                    openURL(Contact.githubLink)
                    close()
                }
                PopupButton("Report via Email".translated, .red) {
                    openURL(Contact.emailLink) { opened in
                        if opened { close() } else { hasNoEmailApp = true }
                    }
                }
                PopupButton("Cancel".translated, .white, action: close)
            }
        }
    }
}
