import SwiftUI

/// The search box in the guess dropdowns and at the top of lists such as Settings, without a background.
struct SearchBox: View {
    let prompt: String
    @Binding var search: String
    @FocusState private var isSearching: Bool

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            TextField(prompt, text: $search)
                .focused($isSearching)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .submitLabel(.done)
            if !search.isEmpty {
                Button {
                    search = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                        .frame(width: 32, height: 36)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search".translated)
            }
        }
        .padding(.leading, 10)
        .padding(.trailing, search.isEmpty ? 10 : 2)
        .frame(minHeight: 40)
        .contentShape(.rect)
        .onTapGesture { isSearching = true }
    }
}

/// The row of a list that is shown instead of everything the search didn't find.
struct NoSearchResults: View {
    var body: some View {
        Text("No results".translated)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity)
            .listRowBackground(Color.clear)
    }
}
