import SwiftUI

/// Asks for a Save Key, and then whether to replace the current data with it. Needs a connection.
struct RestorePopup: View {
    private enum Step {
        case enterKey
        case confirm(SaveData)
        case done(SaveData)
    }

    let close: () -> Void
    /// Called when the player closes the success message.
    let finish: (SaveData) -> Void
    @State private var step = Step.enterKey
    @State private var key = ""
    @State private var isInvalid = false
    @State private var isOffline = Connection.shared.isOffline == true
    @FocusState private var isTyping: Bool

    var body: some View {
        if isOffline {
            NoConnectionMessage(action: "Restoring data") {
                // Keeps a key that was already entered.
                if key.isEmpty { close() } else { isOffline = false }
            }
        } else {
            steps
        }
    }

    @ViewBuilder
    private var steps: some View {
        switch step {
        case .enterKey:
            PopupText(title: "Restore Data", details: "Enter your previous Save Key.")
            keyField
            HStack(spacing: 10) {
                PopupButton("Cancel", .white, action: close)
                PopupButton("Continue", .blue, action: checkKey)
                    .disabled(key.isEmpty)
            }
        case .confirm(let data):
            PopupText(
                title: "Are you sure you want to overwrite the current data?",
                details: "This action cannot be undone."
            )
            VStack(spacing: 8) {
                Text("JetSpotter Rating")
                    .font(.subheadline.weight(.semibold))
                rating("Current save", Statistics.shared.score)
                rating("New save", data.statistics.score)
            }
            .padding(14)
            .background(Color(.tertiarySystemFill), in: .rect(cornerRadius: 14))
            HStack(spacing: 10) {
                PopupButton("Cancel", .white, action: close)
                PopupButton("Confirm", .red) {
                    guard hasConnection() else { return }
                    data.restore()
                    step = .done(data)
                }
            }
        case .done(let data):
            PopupText(title: "Success", details: "Your data has been restored.")
            PopupButton("OK", .white) {
                close()
                finish(data)
            }
        }
    }

    private var keyField: some View {
        VStack(alignment: .leading, spacing: 6) {
            TextField("Save Key", text: $key, axis: .vertical)
                .font(.subheadline.monospaced())
                .lineLimit(3...4)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .keyboardType(.asciiCapable)
                .submitLabel(.done)
                .focused($isTyping)
                .padding(12)
                .background(Color(.tertiarySystemFill), in: .rect(cornerRadius: 12))
                .onChange(of: key) { old, new in
                    isInvalid = false
                    // A field with several lines gets a new line from the done key.
                    guard new.contains(where: \.isWhitespace) else { return }
                    key = new.filter { !$0.isWhitespace }
                    if key == old { isTyping = false }
                }
            if isInvalid {
                Text("This Save Key is not valid. Check it and try again.")
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func rating(_ title: String, _ value: Int) -> some View {
        LabeledContent(title) {
            Text(value, format: .number)
                .fontWeight(.semibold)
                .monospacedDigit()
                .foregroundStyle(.primary)
        }
        .font(.subheadline)
    }

    private func hasConnection() -> Bool {
        isOffline = Connection.shared.isOffline == true
        return !isOffline
    }

    private func checkKey() {
        isTyping = false
        guard hasConnection() else { return }
        if let data = SaveKey.read(key) {
            step = .confirm(data)
        } else {
            isInvalid = true
        }
    }
}

struct ErasePopup: View {
    let close: () -> Void
    /// Called when the player closes the success message.
    let finish: () -> Void
    @State private var isDone = false

    var body: some View {
        if isDone {
            PopupText(
                title: "Success",
                details: "All data has been erased and the app has been reverted to its default setting"
            )
            PopupButton("OK", .white) {
                close()
                finish()
            }
        } else {
            PopupText(
                title: "Are you sure?",
                details: "This will erase all data and reset the app to its default state. This action cannot be undone"
            )
            HStack(spacing: 10) {
                PopupButton("Cancel", .white, action: close)
                PopupButton("Confirm", .red) {
                    SaveData.eraseAll()
                    isDone = true
                }
            }
        }
    }
}
