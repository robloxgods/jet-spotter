import StoreKit
import SwiftUI

/// The "Buy me a coffee" page in Settings.
struct TipView: View {
    private let jar = TipJar.shared
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    /// Two next to each other in landscape on an iPhone, so everything fits.
    private var columns: Int { verticalSizeClass == .compact ? 2 : 1 }

    var body: some View {
        VStack(spacing: 20) {
            // Only scrolls if the buttons don't fit. The message under them never does, so it can always be seen.
            ViewThatFits(in: .vertical) {
                buttons
                ScrollView { buttons }
            }
            Text("These are completely optional tips and don’t unlock anything. The app will always remain fully free to use".translated)
                .font(.subheadline)
                .foregroundStyle(.primary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .layoutPriority(1)
        }
        .frame(maxWidth: 640)
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color(.systemBackground))
        .navigationTitle(SettingsPage.coffee.title)
        .navigationBarTitleDisplayMode(.inline)
        .task(id: Connection.shared.isOffline) { await jar.loadPrices() }
        .popup(isPresented: isShowing(.thanks)) { close in
            PopupText(
                title: "Thank You".translated,
                details: "We strongly appreciate your support! Providing support helps us to release new updates and features.".translated
            )
            .onAppear { Haptics.play(.win) }
            PopupButton("OK".translated, .white, action: close)
        }
        .popup(isPresented: isShowing(.error)) { close in
            PopupText(
                title: "Error".translated,
                details: "Something went wrong and the transaction was not completed.".translated
            )
            .onAppear { Haptics.play(.nothingCorrect) }
            PopupButton("OK".translated, .white, action: close)
        }
        .noConnectionPopup(
            isPresented: isShowing(.noConnection),
            details: "Leaving a tip requires an internet connection. Check your connection and try again.".translated
        )
    }

    private var buttons: some View {
        // A lazy grid would tell ViewThatFits the wrong height.
        Grid(horizontalSpacing: 12, verticalSpacing: 12) {
            ForEach(Array(stride(from: 0, to: Tip.allCases.count, by: columns)), id: \.self) { first in
                GridRow {
                    ForEach(Tip.allCases[first..<first + columns]) { TipButton(tip: $0) }
                }
            }
        }
    }

    private func isShowing(_ message: TipJar.Message) -> Binding<Bool> {
        Binding { jar.message == message } set: { if !$0, jar.message == message { jar.message = nil } }
    }
}

/// A coffee cup and the size of the tip, with its price in a blue pill.
private struct TipButton: View {
    let tip: Tip
    private let jar = TipJar.shared
    @Environment(\.purchase) private var purchase

    private var isBuying: Bool { jar.buying == tip }

    var body: some View {
        Button {
            Haptics.play(.press)
            Task { await jar.buy(tip, using: purchase) }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "cup.and.saucer.fill")
                    .foregroundStyle(.secondary)
                Text(tip.name)
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(jar.price(of: tip))
                    .foregroundStyle(.white)
                    .fixedSize()
                    .opacity(isBuying ? 0 : 1)
                    .overlay { if isBuying { ProgressView().tint(.white) } }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(Color.accentColor, in: .capsule)
            }
            .font(.body.weight(.semibold))
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(minHeight: 60)
            .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 14))
            .contentShape(.rect(cornerRadius: 14))
        }
        .buttonStyle(PressableCardStyle())
        .allowsHitTesting(jar.buying == nil)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(tip.name), \(jar.price(of: tip))")
        .accessibilityAddTraits(.isButton)
    }
}

#Preview {
    NavigationStack { TipView() }
}
