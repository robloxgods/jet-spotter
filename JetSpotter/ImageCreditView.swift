import SwiftUI

/// Every photo in the app, with who took it and its license.
struct ImageCreditView: View {
    @State private var shownPhoto: CreditedPhoto?

    var body: some View {
        List {
            Section {
                Text("Thank you to all the photographers! Some photos were resized or cropped to fit the app.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            section("Banners and Menus", CreditedPhoto.menus)
            section("Jet Airliners", CreditedPhoto.jets)
            section("Turboprop Airliners", CreditedPhoto.turboprops)
        }
        .navigationTitle(SettingsPage.imageCredit.rawValue)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $shownPhoto) { CreditedPhotoView(photo: $0).keepsAppTextSize() }
    }

    private func section(_ title: String, _ photos: [CreditedPhoto]) -> some View {
        Section("\(title) (\(photos.count))") {
            ForEach(photos) { photo in
                VStack(alignment: .leading, spacing: 8) {
                    Text(photo.title)
                        .font(.headline)
                    PhotoCredit(source: photo.source)
                    Button("View Image", systemImage: "photo") {
                        Haptics.play(.press)
                        shownPhoto = photo
                    }
                        .font(.subheadline.weight(.semibold))
                        .buttonStyle(.bordered)
                        .padding(.top, 2)
                }
                // Keeps the links and the button separately tappable inside the list.
                .buttonStyle(.borderless)
                .padding(.vertical, 4)
                .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
            }
        }
    }
}

struct CreditedPhoto: Identifiable {
    /// The photo's name in the asset catalog.
    let id: String
    let title: String
    let source: Aircraft.Source

    static let jets = Aircraft.jets.map { CreditedPhoto($0) }
    static let turboprops = Aircraft.turboprops.map { CreditedPhoto($0) }

    static let menus: [CreditedPhoto] = {
        struct Entry: Decodable {
            let image: String
            let aircraft: String
            let source: Aircraft.Source
        }
        guard let url = Bundle.main.url(forResource: "menu_photos", withExtension: "json"),
              let entries = try? JSONDecoder().decode([Entry].self, from: Data(contentsOf: url))
        else { fatalError("menu_photos.json is missing or could not be read") }
        return entries.map { CreditedPhoto(id: $0.image, title: $0.aircraft, source: $0.source) }
    }()
}

extension CreditedPhoto {
    init(_ aircraft: Aircraft) {
        id = aircraft.photoName
        title = [aircraft.image.name, aircraft.airline].filter { !$0.isEmpty }.joined(separator: ", ")
        source = aircraft.source
    }
}

private struct CreditedPhotoView: View {
    let photo: CreditedPhoto
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Image(photo.id)
                        .resizable()
                        .scaledToFit()
                        .clipShape(.rect(cornerRadius: 16))
                        .accessibilityLabel(photo.title)
                    Text(photo.title)
                        .font(.headline)
                    PhotoCredit(source: photo.source)
                }
                .padding(16)
            }
            .navigationTitle("Image")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        Haptics.play(.press)
                        dismiss()
                    }
                }
            }
        }
    }
}

/// Who took a photo, its license and where it is from.
struct PhotoCredit: View {
    let source: Aircraft.Source

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Photo by \(source.author)")
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
            if let license = URL(string: source.licenseUrl), !source.licenseUrl.isEmpty {
                Link("License: \(source.license)", destination: license)
            } else {
                Text("License: \(source.license)")
            }
            if let page = URL(string: source.url) {
                Link("View on \(source.website)", destination: page)
            }
            if let changes = source.changes {
                Text("Changes: \(changes)")
                    .foregroundStyle(.secondary)
            }
        }
        .font(.subheadline)
    }
}

#Preview {
    NavigationStack { ImageCreditView() }
}
