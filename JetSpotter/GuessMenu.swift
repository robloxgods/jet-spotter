import SwiftUI

/// One of the boxes to pick a guess from. Tapping it opens a dropdown with a search box,
/// which the normal iOS menu can't have.
struct GuessMenu: View {
    let field: GuessField
    let options: [String]
    /// The chosen variant, for explaining why there are no sub-variants.
    let variant: String
    @Binding var selection: String
    @State private var isOpen = false
    @State private var isShowingInfo = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(field.rawValue)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            if !options.isEmpty {
                Button {
                    Haptics.play(.press)
                    isOpen = true
                } label: {
                    MenuBox(text: selection, symbol: "chevron.down")
                }
                .buttonStyle(.plain)
                .accessibilityLabel(field.rawValue)
                .accessibilityValue(selection)
                .popover(isPresented: $isOpen) {
                    OptionList(options: options, selection: selection) { option in
                        if option != selection { selection = option }
                        isOpen = false
                    }
                    .keepsAppTextSize()
                    .presentationCompactAdaptation(.popover)
                }
            } else {
                MenuBox(text: GuessField.none)
                    .opacity(0.45)
                    .accessibilityHidden(true)
                    .overlay(alignment: .trailing) { infoButton }
            }
        }
    }

    private var infoButton: some View {
        Button {
            Haptics.play(.press)
            isShowingInfo = true
        } label: {
            Image(systemName: "info.circle")
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Why \(field.rawValue) is grayed out")
        .popover(isPresented: $isShowingInfo) {
            Text("There are no \(field.rawValue.lowercased())s for \(variant).")
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
                .frame(width: 220, alignment: .leading)
                .padding(16)
                .keepsAppTextSize()
                .presentationCompactAdaptation(.popover)
        }
    }

}

/// The box itself, with what is picked.
struct MenuBox: View {
    let text: String
    var symbol: String?

    var body: some View {
        HStack(spacing: 6) {
            Text(text)
                .lineLimit(2)
                .minimumScaleFactor(0.5)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            if let symbol {
                Image(systemName: symbol)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 44)
        .background(Color(.secondarySystemFill), in: .rect(cornerRadius: 10))
        .contentShape(.rect)
    }
}

/// What is inside the dropdown: a search box and the options that match it.
struct OptionList: View {
    let options: [String]
    let selection: String
    let pick: (String) -> Void
    @State private var search = ""
    @ScaledMetric(relativeTo: .body) private var rowHeight: CGFloat = 44

    private var results: [String] {
        let found = options.filter { $0.matches(search: search) }
        // The airport with exactly this code comes first, since the letters can be in other names too.
        let code = "(\(search.trimmingCharacters(in: .whitespaces).uppercased()))"
        return found.filter { $0.hasSuffix(code) } + found.filter { !$0.hasSuffix(code) }
    }

    /// Stays the same while searching, so the dropdown doesn't jump around.
    private var listHeight: CGFloat {
        min(CGFloat(options.count) * rowHeight, 320)
    }

    var body: some View {
        VStack(spacing: 0) {
            SearchBox(prompt: "Search", search: $search)
                .background(Color(.tertiarySystemFill), in: .capsule)
                .padding(10)
            Divider()
            list
        }
        .frame(width: 280)
    }

    private var list: some View {
        ScrollViewReader { reader in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(results, id: \.self) { option in
                        Button { pick(option) } label: { row(option) }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(option == selection ? .isSelected : [])
                    }
                }
            }
            .frame(minHeight: 44, idealHeight: listHeight, maxHeight: listHeight)
            .overlay {
                if results.isEmpty {
                    Text("No results")
                        .foregroundStyle(.secondary)
                }
            }
            .onAppear { reader.scrollTo(selection, anchor: .center) }
            .onChange(of: search) {
                if search.isEmpty {
                    reader.scrollTo(selection, anchor: .center)
                } else if let first = results.first {
                    reader.scrollTo(first, anchor: .top)
                }
            }
        }
    }

    private func row(_ option: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark")
                .font(.subheadline.weight(.semibold))
                .opacity(option == selection ? 1 : 0)
                .accessibilityHidden(true)
            Text(option)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .frame(minHeight: rowHeight)
        .contentShape(.rect)
    }
}
