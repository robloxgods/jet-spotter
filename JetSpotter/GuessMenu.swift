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
            Text(field.title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            if !options.isEmpty {
                Button {
                    Haptics.play(.press)
                    isOpen = true
                } label: {
                    MenuBox(text: field.title(of: selection), symbol: "chevron.down")
                }
                .buttonStyle(.plain)
                .accessibilityLabel(field.title)
                .accessibilityValue(field.title(of: selection))
                .popover(isPresented: $isOpen) {
                    OptionList(
                        options: options.map { MenuOption(id: $0, title: field.title(of: $0), isFirst: $0 == GuessField.none) },
                        selection: selection
                    ) { option in
                        if option != selection { selection = option }
                        isOpen = false
                    }
                    .keepsAppTextSize()
                    .presentationCompactAdaptation(.popover)
                }
            } else {
                MenuBox(text: GuessField.none.translated)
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
        .accessibilityLabel("Why %@ is grayed out".translated(with: field.title))
        .popover(isPresented: $isShowingInfo) {
            // Only sub-variants can be missing.
            Text("There are no sub-variants for %@.".translated(with: variant.leftToRight))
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

/// An option in the dropdown.
struct MenuOption: Identifiable {
    /// The English name.
    let id: String
    /// The name in the language of the app.
    let title: String
    /// Stays above the others.
    var isFirst = false
}

/// What is inside the dropdown: a search box and the options that match it.
struct OptionList: View {
    let options: [MenuOption]
    let selection: String
    let pick: (String) -> Void
    @State private var search = ""
    @ScaledMetric(relativeTo: .body) private var rowHeight: CGFloat = 44

    /// The English name can be searched for too, in every language.
    private var results: [MenuOption] {
        let found = options
            .filter { $0.title.matches(search: search) || $0.id.matches(search: search) }
            .sorted {
                if $0.isFirst != $1.isFirst { return $0.isFirst }
                let order = $0.title.compare($1.title, options: [.caseInsensitive, .numeric], locale: Localizer.shared.locale)
                return order == .orderedAscending
            }
        // The airport with exactly this code comes first, since the letters can be in other names too.
        let code = "(\(search.trimmingCharacters(in: .whitespaces).uppercased()))"
        return found.filter { $0.id.hasSuffix(code) } + found.filter { !$0.id.hasSuffix(code) }
    }

    /// Stays the same while searching, so the dropdown doesn't jump around.
    private var listHeight: CGFloat {
        min(CGFloat(options.count) * rowHeight, 320)
    }

    var body: some View {
        VStack(spacing: 0) {
            SearchBox(prompt: "Search".translated, search: $search)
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
                    ForEach(results) { option in
                        Button { pick(option.id) } label: { row(option) }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(option.id == selection ? .isSelected : [])
                    }
                }
            }
            .frame(minHeight: 44, idealHeight: listHeight, maxHeight: listHeight)
            .overlay {
                if results.isEmpty {
                    Text("No results".translated)
                        .foregroundStyle(.secondary)
                }
            }
            .onAppear { reader.scrollTo(selection, anchor: .center) }
            .onChange(of: search) {
                if search.isEmpty {
                    reader.scrollTo(selection, anchor: .center)
                } else if let first = results.first {
                    reader.scrollTo(first.id, anchor: .top)
                }
            }
        }
    }

    private func row(_ option: MenuOption) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark")
                .font(.subheadline.weight(.semibold))
                .opacity(option.id == selection ? 1 : 0)
                .accessibilityHidden(true)
            Text(option.title)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .frame(minHeight: rowHeight)
        .contentShape(.rect)
    }
}
