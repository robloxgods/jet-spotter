import SwiftUI

/// The icons to choose from. They are in the asset catalog, and the ones besides the default
/// are also listed in the "Alternate App Icon Sets" build setting.
enum AppIcon: String, CaseIterable, Identifiable {
    case concorde = "Concorde"
    case dc10 = "DC-10"
    case boeing747 = "747"

    var id: Self { self }

    /// The name iOS knows the icon by. Nil is the default one.
    var alternateName: String? {
        switch self {
        case .concorde: nil
        case .dc10: "AppIconDC10"
        case .boeing747: "AppIcon747"
        }
    }

    /// App icons can't be shown inside the app, so each has a small copy.
    var preview: ImageResource {
        switch self {
        case .concorde: .iconConcorde
        case .dc10: .iconDC10
        case .boeing747: .icon747
        }
    }

    /// iOS remembers the choice, so it isn't saved separately.
    static var current: AppIcon {
        #if targetEnvironment(macCatalyst)
        return saved
        #else
        let name = UIApplication.shared.alternateIconName
        return allCases.first { $0.alternateName == name } ?? .concorde
        #endif
    }
}

/// The icon in use, for everything that has to notice when it changes.
@Observable
final class AppIconChoice {
    static let shared = AppIconChoice()

    private(set) var icon = AppIcon.current

    /// Returns false if iOS didn't allow it.
    func set(_ new: AppIcon) async -> Bool {
        guard new != icon else { return true }
        icon = new
        #if targetEnvironment(macCatalyst)
        new.showInDock()
        return true
        #else
        do {
            try await UIApplication.shared.setAlternateIconName(new.alternateName)
            return true
        } catch {
            icon = .current
            return false
        }
        #endif
    }

    func change(to new: AppIcon) {
        Task { _ = await set(new) }
    }
}

struct AppIconPicker: View {
    @State private var isShowingError = false

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ForEach(AppIcon.allCases) { icon in
                Button {
                    select(icon)
                } label: {
                    choice(icon)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(icon.rawValue)
                .accessibilityAddTraits(icon == selection ? .isSelected : [])
            }
        }
        .padding(.vertical, 6)
        .popup(isPresented: $isShowingError) { close in
            PopupText(title: "Icon Not Changed".translated, details: "The app icon could not be changed. Please try again.".translated)
            PopupButton("OK".translated, .white, action: close)
        }
    }

    private func choice(_ icon: AppIcon) -> some View {
        VStack(spacing: 8) {
            Image(icon.preview)
                .resizable()
                .frame(width: 64, height: 64)
                .clipShape(.rect(cornerRadius: 14))
                .padding(4)
                .overlay {
                    RoundedRectangle(cornerRadius: 18)
                        .strokeBorder(icon == selection ? Color.blue : .clear, lineWidth: 3)
                }
            Text(icon.rawValue)
                .font(.footnote.weight(icon == selection ? .semibold : .regular))
                .foregroundStyle(icon == selection ? .primary : .secondary)
        }
        .frame(maxWidth: .infinity)
        .contentShape(.rect)
    }

    private var selection: AppIcon { AppIconChoice.shared.icon }

    private func select(_ icon: AppIcon) {
        guard icon != selection else { return }
        Haptics.play(.selection)
        Task {
            isShowingError = await !AppIconChoice.shared.set(icon)
        }
    }
}
