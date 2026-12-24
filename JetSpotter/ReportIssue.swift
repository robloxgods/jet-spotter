import SwiftUI

enum Contact {
    static let email = "unknownyayuseryay@gmail.com"
    static let emailLink = URL(string: "mailto:\(email)?subject=JetSpotter%20issue")!
    static let repositoryLink = URL(string: "https://github.com/robloxgods/jet-spotter")!
    static let githubLink = URL(string: "https://github.com/robloxgods/jet-spotter/issues/new")!
}

/// Asks how to report an issue.
struct ReportIssuePopup: View {
    let close: () -> Void
    @Environment(\.openURL) private var openURL
    @State private var hasNoEmailApp = false

    var body: some View {
        if hasNoEmailApp {
            PopupText(title: "No email app found", details: "You can send your report to \(Contact.email).")
            HStack(spacing: 10) {
                PopupButton("OK", .white, action: close)
                PopupButton("Copy Address", .blue) {
                    UIPasteboard.general.string = Contact.email
                    close()
                }
            }
        } else {
            PopupText(title: "Report Issue")
            VStack(spacing: 10) {
                PopupButton("Report via GitHub", .red) {
                    openURL(Contact.githubLink)
                    close()
                }
                PopupButton("Report via Email", .red) {
                    openURL(Contact.emailLink) { opened in
                        if opened { close() } else { hasNoEmailApp = true }
                    }
                }
                PopupButton("Cancel", .white, action: close)
            }
        }
    }
}
