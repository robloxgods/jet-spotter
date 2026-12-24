import SwiftUI

/// Every photo in the app, with who took it and its license.
struct ImageCreditView: View {
    @State private var shownPhoto: CreditedPhoto?
    @State private var search = ""
    @AppStorage(MaxPhoto.foundKey) private var hasFoundMaxPhoto = false

    private var sections: [(title: String, photos: [CreditedPhoto])] {
        [
            ("Banners and Menus".translated, CreditedPhoto.menus),
            ("Jet Airliners".translated, CreditedPhoto.jets),
            ("Turboprop Airliners".translated, CreditedPhoto.turboprops),
            ("Airports: %@".translated(with: AirportMode.image.title), CreditedPhoto.airports(for: .image)),
            ("Airports: %@".translated(with: AirportMode.satellite.title), CreditedPhoto.airports(for: .satellite)),
            ("\(PlayerLevel.title(of: PlayerLevel.highest)) \(MaxPhoto.label)", hasFoundMaxPhoto ? [.maxLevel] : []),
        ]
        .map { ($0, search.isEmpty ? $1 : $1.filter { $0.matches(search: search) }) }
        .filter { !$0.photos.isEmpty }
    }

    var body: some View {
        let sections = sections
        List {
            Section {
                SearchBox(prompt: "Search Image Credit".translated, search: $search)
                    .listRowInsets(EdgeInsets(top: 2, leading: 8, bottom: 2, trailing: 8))
            }
            Section {
                Text("Thank you to all the photographers! Some photos were resized or cropped to fit the app.".translated)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            ForEach(sections, id: \.title) { section($0.title, $0.photos) }
            if sections.isEmpty { NoSearchResults() }
        }
        .scrollDismissesKeyboard(.immediately)
        .navigationTitle(SettingsPage.imageCredit.title)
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
                    Button("View Image".translated, systemImage: "photo") {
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
    /// What is in the photo, in English.
    private enum Name {
        case aircraft(String, manufacturer: String, airline: String)
        case airport(String)
    }

    /// The photo's name in the asset catalog.
    let id: String
    let source: Aircraft.Source
    private let name: Name

    /// In the language of the app.
    var title: String {
        switch name {
        case .aircraft(let name, let manufacturer, let airline):
            [Aircraft.title(of: name, by: manufacturer), airline.airlineName].joinedName
        case .airport(let name): name.placeName
        }
    }

    private var englishTitle: String {
        switch name {
        case .aircraft(let name, _, let airline): "\(name) \(airline)"
        case .airport(let name): name
        }
    }

    func matches(search: String) -> Bool {
        "\(title) \(englishTitle) \(source.author)".matches(search: search)
    }

    static let jets = Aircraft.jets.map { CreditedPhoto($0) }
    static let turboprops = Aircraft.turboprops.map { CreditedPhoto($0) }

    static func airports(for mode: AirportMode) -> [CreditedPhoto] {
        Airport.all.compactMap { airport in
            airport.source(for: mode).map {
                CreditedPhoto(id: airport.photoName(for: mode), source: $0, name: .airport(airport.location))
            }
        }
    }

    static let menus = menuPhotos.filter { $0.id != maxLevel.id }

    /// See MaxPhoto.
    static let maxLevel: CreditedPhoto = {
        guard let photo = menuPhotos.first(where: { $0.id == "MaxLevel" }) else {
            fatalError("The photo for the highest level is missing in menu_photos.json")
        }
        return photo
    }()

    private static let menuPhotos: [CreditedPhoto] = {
        struct Entry: Decodable {
            let image: String
            /// Such as "Boeing 747-8, Korean Air", or the name of an airport.
            let aircraft: String
            let source: Aircraft.Source
        }
        guard let url = Bundle.main.url(forResource: "menu_photos", withExtension: "json"),
              let entries = try? JSONDecoder().decode([Entry].self, from: Data(contentsOf: url))
        else { fatalError("menu_photos.json is missing or could not be read") }
        let manufacturers = Set((Aircraft.jets + Aircraft.turboprops).map(\.manufacturer))
        return entries.map { entry in
            let parts = entry.aircraft.components(separatedBy: ", ")
            let name: Name = if let manufacturer = manufacturers.first(where: { parts[0].hasPrefix("\($0) ") }) {
                .aircraft(parts[0], manufacturer: manufacturer, airline: parts.dropFirst().joined(separator: ", "))
            } else {
                .airport(entry.aircraft)
            }
            return CreditedPhoto(id: entry.image, source: entry.source, name: name)
        }
    }()
}

extension CreditedPhoto {
    init(_ aircraft: Aircraft) {
        id = aircraft.photoName
        source = aircraft.source
        name = .aircraft(aircraft.image.name, manufacturer: aircraft.manufacturer, airline: aircraft.airline)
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
            .navigationTitle("Image".translated)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done".translated) {
                        Haptics.play(.press)
                        dismiss()
                    }
                }
            }
        }
    }
}

/// The camera button after a round, which shows who took the photo.
struct PhotoCreditButton: View {
    let source: Aircraft.Source
    @State private var isShowingCredit = false

    var body: some View {
        Button {
            Haptics.play(.press)
            isShowingCredit = true
        } label: {
            Image(systemName: "camera")
                .font(.subheadline)
                .frame(width: 44, height: 44)
                .background(Color(.tertiarySystemFill), in: .circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Photo credit".translated)
        .popover(isPresented: $isShowingCredit) {
            PhotoCredit(source: source)
                .frame(width: 250, alignment: .leading)
                .padding(16)
                .keepsAppTextSize()
                .presentationCompactAdaptation(.popover)
        }
    }
}

/// Who took a photo, its license and where it is from.
struct PhotoCredit: View {
    let source: Aircraft.Source

    private var licenseText: String { "License: %@".translated(with: source.license.translated) }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Photo by %@".translated(with: source.author))
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
            if let license = URL(string: source.licenseUrl), !source.licenseUrl.isEmpty {
                Link(licenseText, destination: license)
            } else {
                Text(licenseText)
            }
            if let page = URL(string: source.url) {
                Link("View on %@".translated(with: source.website), destination: page)
            }
            if let changes = source.changes {
                Text("Changes: %@".translated(with: changes.translated))
                    .foregroundStyle(.secondary)
            }
        }
        .font(.subheadline)
    }
}

#Preview {
    NavigationStack { ImageCreditView() }
}
