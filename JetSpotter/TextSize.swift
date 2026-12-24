import SwiftUI

/// The size of the text in the app. The middle one is the size from the device's own settings,
/// and the others are smaller or larger than that.
enum TextSize: Int, CaseIterable, Identifiable {
    case smallest = 1, small, normal, large, largest

    static let storageKey = "textSize"

    var id: Self { self }

    private var steps: Int {
        switch self {
        case .smallest: -3
        case .small: -1
        case .normal: 0
        case .large: 1
        case .largest: 3
        }
    }

    func applied(to deviceSize: DynamicTypeSize) -> DynamicTypeSize {
        let sizes = DynamicTypeSize.allCases
        guard let index = sizes.firstIndex(of: deviceSize) else { return deviceSize }
        return sizes[min(max(index + steps, 0), sizes.count - 1)]
    }
}

extension EnvironmentValues {
    /// The size chosen in Settings. Nil until the app sets it.
    @Entry var appTextSize: DynamicTypeSize?
}

extension View {
    /// Popups and sheets start again from the device's text size, so each one needs this on its content.
    func keepsAppTextSize() -> some View {
        modifier(AppTextSizeModifier())
    }
}

private struct AppTextSizeModifier: ViewModifier {
    @Environment(\.appTextSize) private var appTextSize
    @Environment(\.dynamicTypeSize) private var currentSize

    func body(content: Content) -> some View {
        content.dynamicTypeSize(appTextSize ?? currentSize)
    }
}
