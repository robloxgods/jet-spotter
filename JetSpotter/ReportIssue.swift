import SwiftUI

enum Contact {
    static let email = "unknownyayuseryay@gmail.com"
    static let emailLink = URL(string: "mailto:\(email)?subject=JetSpotter%20issue")!
    static let repositoryLink = URL(string: "https://github.com/robloxgods/jet-spotter")!
    static let githubLink = URL(string: "https://github.com/robloxgods/jet-spotter/issues/new")!
}

/// The menu that opens from "Report Issue".
struct ReportIssueMenu: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var height: CGFloat = 280
    @State private var hasNoEmailApp = false

    var body: some View {
        VStack(spacing: 10) {
            Text("Report Issue")
                .font(.headline)
                .padding(.bottom, 6)
                .accessibilityAddTraits(.isHeader)

            option("Report via GitHub", color: .red) {
                openURL(Contact.githubLink)
                dismiss()
            }
            option("Report via Email", color: .red) {
                openURL(Contact.emailLink) { opened in
                    if opened { dismiss() } else { hasNoEmailApp = true }
                }
            }
            option("Cancel", color: .primary) { dismiss() }
        }
        .padding(.horizontal, 16)
        .padding(.top, 24)
        .padding(.bottom, 16)
        .frame(idealWidth: 380)
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        .presentationDetents([.height(height)])
        .presentationSizing(.fitted)
        .alert("No email app found", isPresented: $hasNoEmailApp) {
            Button("Copy Address") {
                Haptics.play(.press)
                UIPasteboard.general.string = Contact.email
            }
            Button("OK", role: .cancel) {}
        } message: {
            Text("You can send your report to \(Contact.email).")
        }
    }

    private func option(_ title: String, color: Color, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.play(.press)
            action()
        } label: {
            Text(title)
                .font(.body.weight(.semibold))
                .foregroundStyle(color)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 50)
                .background(Color(.tertiarySystemFill), in: .rect(cornerRadius: 14))
                .contentShape(.rect(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    ReportIssueMenu()
}
