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
            NoConnectionMessage(
                details: "Restoring data requires an internet connection. Check your connection and try again.".translated
            ) {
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
            PopupText(title: "Restore Data".translated, details: "Enter your previous Save Key.".translated)
            keyField
            HStack(spacing: 10) {
                PopupButton("Cancel".translated, .white, action: close)
                PopupButton("Continue".translated, .blue, action: checkKey)
                    .disabled(key.isEmpty)
            }
        case .confirm(let data):
            PopupText(
                title: "Are you sure you want to overwrite the current data?".translated,
                details: "This action cannot be undone.".translated
            )
            if SaveKey.isOlder(key) {
                Label("You are trying to use a Save Key from an older version of the app.".translated, systemImage: "exclamationmark.triangle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }
            VStack(spacing: 8) {
                Text("JetSpotter Rating".translated)
                    .font(.subheadline.weight(.semibold))
                rating("Current save".translated, Statistics.shared.score)
                rating("New save".translated, data.statistics.score)
            }
            .padding(14)
            .background(Color(.tertiarySystemFill), in: .rect(cornerRadius: 14))
            HStack(spacing: 10) {
                PopupButton("Cancel".translated, .white, action: close)
                PopupButton("Confirm".translated, .red) {
                    guard hasConnection() else { return }
                    data.restore()
                    step = .done(data)
                }
            }
        case .done(let data):
            PopupText(title: "Success".translated, details: "Your data has been restored.".translated)
            PopupButton("OK".translated, .white) {
                close()
                finish(data)
            }
        }
    }

    private var keyField: some View {
        VStack(alignment: .leading, spacing: 6) {
            PopupCodeField(prompt: "Save Key".translated, code: $key, isTyping: $isTyping)
                .onChange(of: key) { isInvalid = false }
            if isInvalid {
                Text("This Save Key is not valid. Check it and try again.".translated)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func rating(_ title: String, _ value: Int) -> some View {
        HStack(spacing: 12) {
            Text(title)
                .layoutPriority(1)
            Spacer(minLength: 0)
            // Very long numbers get smaller instead of being cut off.
            Text(value, format: .number)
                .fontWeight(.semibold)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                // Otherwise they get smaller in every popup, even if there is room.
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(.subheadline)
        .accessibilityElement(children: .combine)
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
                title: "Success".translated,
                details: "All data has been erased and the app has been reverted to its default setting".translated
            )
            PopupButton("OK".translated, .white) {
                close()
                finish()
            }
        } else {
            PopupText(
                title: "Are you sure?".translated,
                details: "This will erase all data and reset the app to its default state. This action cannot be undone".translated
            )
            HStack(spacing: 10) {
                PopupButton("Cancel".translated, .white, action: close)
                PopupButton("Confirm".translated, .red) {
                    SaveData.eraseAll()
                    isDone = true
                }
            }
        }
    }
}
