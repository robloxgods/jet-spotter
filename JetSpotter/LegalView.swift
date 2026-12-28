import SwiftUI

struct LegalView: View {
    let document: LegalDocument

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Last updated: %@".translated(with: document.updatedText))
                    if Localizer.shared.language != .english {
                        Text("This is a translation. If it differs from the English version, the English version applies.".translated)
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)

                ForEach(document.sections, id: \.title) { section in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(section.title.translated)
                            .font(.headline)
                            .accessibilityAddTraits(.isHeader)
                        Text(section.text.translated)
                            .foregroundStyle(.secondary)
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Contact".translated)
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    Text("Questions about this page? Send an email or open an issue on GitHub.".translated)
                        .foregroundStyle(.secondary)
                    Link(Contact.email, destination: Contact.emailLink)
                    Link("JetSpotter on GitHub".translated, destination: Contact.githubLink)
                }
            }
            .frame(maxWidth: 680, alignment: .leading)
            .padding(20)
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemBackground))
        .navigationTitle(document.page.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct LegalDocument {
    /// In English.
    struct Section {
        let title: String
        let text: String
    }

    let page: SettingsPage
    /// The day of the last change, in UTC.
    let updated: DateComponents
    let sections: [Section]

    var updatedText: String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        guard let date = calendar.date(from: updated) else { return "" }
        let style = Date.FormatStyle(
            date: .long, time: .omitted, locale: Localizer.shared.locale, calendar: calendar, timeZone: .gmt
        )
        return date.formatted(style)
    }

    private static let latestUpdate = DateComponents(year: 2026, month: 12, day: 28)

    static let terms = LegalDocument(page: .terms, updated: latestUpdate, sections: [
        Section(
            title: "Using JetSpotter",
            text: MacVersion.isRunning
                ? "JetSpotter is a plane spotting guessing game for iPhone, iPad and Mac. By using the app, you agree to these terms. If you do not agree with them, please do not use the app."
                : "JetSpotter is a plane spotting guessing game for iPhone and iPad. By using the app, you agree to these terms. If you do not agree with them, please do not use the app."
        ),
        Section(
            title: "What you can do",
            text: "You can use the app for free for your own personal enjoyment. Please do not use it for anything illegal, or present it as your own work."
        ),
        Section(
            title: "Aircraft and airport information",
            text: "The app is made for fun. We try to get every aircraft, airport and quiz answer right, but there may be mistakes. Distances and directions between airports are approximate, planes that look alike in Impostor Spot are our own choice, and the images may not show how an aircraft or airport looks today. Do not rely on the app for flying, navigation, safety, travel or any other professional use."
        ),
        Section(
            title: "Today in Aviation",
            text: "The events in Today in Aviation are written in our own words and are only for fun. We try to get them right, but dates and details may have mistakes. The photos show the same type of aircraft or airline, or only something related, such as another aircraft from the same maker or an airport nearby. They are not from the events themselves."
        ),
        Section(
            title: "Photos and satellite images",
            text: "The photos and satellite images, some of which were taken from planes, belong to the people and organizations that made them and are used under their own licenses, or are in the public domain. Each author, license and source is listed in Settings under Image Credit, along with any changes we made. If you want to use an image yourself, follow its license. These terms do not limit any rights that license gives you."
        ),
        Section(
            title: "Names and logos",
            text: "Airline, manufacturer and airport names, logos and liveries belong to their owners. They are only used to identify the aircraft and airports. JetSpotter is not connected to, sponsored by or approved by any airline, manufacturer or airport."
        ),
        Section(
            title: "Soundboard sounds",
            text: "The Soundboard plays cockpit sounds, such as warnings and autopilot sounds, and is only for fun. The sounds belong to their owners, and may differ from those of a real aircraft. JetSpotter is not connected to Airbus, Boeing or McDonnell Douglas. Do not use the Soundboard for flying or training, and do not play it where someone could mistake it for a real warning. Please do not play the sounds out loud at an airport or aboard any aircraft."
        ),
        Section(
            title: "JetSpotter Rating",
            text: "Your JetSpotter Rating, including the points from Minigames such as Impostor Spot, your statistics and your streaks are only for fun. They have no value and cannot be exchanged for anything."
        ),
        Section(
            title: "Messages on the Home page",
            text: "The short messages at the bottom of the Home page are jokes. Please do not take them as facts, promises or advice."
        ),
        Section(
            title: "Links to other websites",
            text: "The app links to websites such as Wikimedia Commons, Creative Commons, GitHub, X, Discord and the mapping agencies that the satellite images come from. We do not control them, and their own terms apply when you visit them."
        ),
        Section(
            title: "No guarantees",
            text: "The app is provided as it is. We cannot promise that it will always work, be free of mistakes or stay available. Features may change or be removed."
        ),
        Section(
            title: "Internet connection",
            text: "No data is collected. The Daily Challenges only require an internet connection for validation purposes, and do not send your guesses, results or anything else you played. Everything else in the app works without one."
        ),
        Section(
            title: "Save Keys and your data",
            text: "Your progress is only on your device. A Save Key is a copy of it from one moment, and you are responsible for keeping it safe. We cannot recover lost data or lost keys. Restoring a key or erasing all data replaces what is on your device and cannot be undone. A key may not work in an older version of the app."
        ),
        Section(
            title: "Responsibility",
            text: "As far as the law allows, we are not responsible for any loss or damage that comes from using the app. Nothing in these terms takes away rights that the law gives you."
        ),
        Section(
            title: "Languages",
            text: "The app and its widgets are available in several languages. The translations, including the names of airports, manufacturers and airlines, may have mistakes or differ from the official names. If a translation of these terms or the Privacy Policy differs from the English version, the English version applies."
        ),
        Section(
            title: "Changes to these terms",
            text: "These terms may be updated along with the app. The date at the top shows the latest version. If you keep using the app after an update, the new terms apply."
        ),
    ])

    static let privacy = LegalDocument(page: .privacy, updated: latestUpdate, sections: [
        Section(
            title: "In short",
            text: "No data is collected. There are no accounts, no ads, no analytics and no tracking. The Daily Challenges only require an internet connection for validation purposes, and do not send what you played."
        ),
        Section(
            title: "What is saved on your device",
            text: "The app saves your theme, text size and app icon, your choices under Options and Notifications in Settings such as your language, a random User ID, the last page you opened, your current round in each aircraft, airport, Impostor Spot and quiz mode, including your guesses and which photos you saw recently, your statistics and JetSpotter Rating, that you saw the Soundboard disclaimer, and that you accepted the Terms of Service and this Privacy Policy. This stays on your device and is not sent to us. It may be part of your own device backups. You can delete all of it in Settings with Erase all Data, or by deleting the app."
        ),
        Section(
            title: "Widgets",
            text: MacVersion.isRunning
                ? "The app saves on your device whether you finished today's Daily Challenges and which language you chose, so its widgets can use it. This is not sent to us. It is kept on your Mac in a folder that the app shares with its widgets, which may stay after you delete the app. Anyone who can see your desktop can see your widgets."
                : "The app saves on your device whether you finished today's Daily Challenges and which language you chose, so its widgets can use it. This is not sent to us. It is kept in your device's keychain, which may keep it after you delete the app. Anyone who can see your Home Screen can see your widgets."
        ),
        Section(
            title: "Notifications",
            text: "If you allow notifications, your device shows them by itself when new Daily Challenges start, 1 hour before they end if you have not finished them, and at 9 AM for Today in Aviation. The app plans them on your device, so they do not come from the internet and nothing is sent to us. Anyone who can see your Lock Screen may see them. You can turn them off at any time under Notifications in Settings, or in your device's settings."
        ),
        Section(
            title: "Save Key",
            text: "The Save Key in Statistics contains your statistics, your settings, the last page you opened and what you are currently guessing in each aircraft, airport and quiz mode. It does not contain your User ID or your name. The app makes and reads it on your device, and it is not sent to us. Anyone you give it to can restore your data on their own device, so only share it if you want that."
        ),
        Section(
            title: "Copying",
            text: "When you copy your Save Key, User ID or our email address, it goes to your device's clipboard. If you use the same Apple Account on several devices, Apple may share the clipboard between them. The app only reads the clipboard when you choose to paste."
        ),
        Section(
            title: "Internet use",
            text: "The Daily Challenges only require an internet connection for validation purposes. The app only asks your device whether it has one, and does not send your guesses, results or anything else you played. The Unlimited modes, the Minigames and Restore Data work without the internet, since all images and sounds are part of the app. The app does not send us any information, and it only leaves to a website or your email app when you tap a link or a report option. When you share a result, your device passes its text to the app you choose."
        ),
        Section(
            title: "Language",
            text: "The app looks at the language of your device so that it can use the same one. You can choose another one in Settings. All translations are part of the app, so nothing is sent anywhere to translate it. The widgets use the language you chose too."
        ),
        Section(
            title: "Searching",
            text: "What you type into a search box is only used on your device. It is not saved or sent to us."
        ),
        Section(
            title: "Sounds",
            text: MacVersion.isRunning
                ? "The Soundboard only plays sounds. The app never uses your microphone, and does not save or send us which sounds you play. The aircraft you choose for Whoop Whoop Pull Up is only saved on your device, and is not in your Save Key."
                : "The Soundboard only plays sounds. The app never uses your microphone, and does not save or send us which sounds you play. The aircraft you choose for Whoop Whoop Pull Up is only saved on your device, and is not in your Save Key. Mute soundboard on Silent is on unless you turn it off. While it is on, your device mutes the sounds in Silent Mode by itself. The app cannot see whether Silent Mode is on."
        ),
        Section(
            title: "Location and device information",
            text: MacVersion.isRunning
                ? "The app never asks for or uses your location. The distances in the Airport modes are between the airport you guessed and the correct one. The App Info page shows your Mac model and macOS version, which are not sent to us."
                : "The app never asks for or uses your location. The distances in the Airport modes are between the airport you guessed and the correct one. The App Info page shows your device model and iOS version, which are not sent to us."
        ),
        Section(
            title: "If you report an issue",
            text: "If you report by email, we receive your email address and whatever you write. We only use them to answer you and fix the issue. If you report on GitHub, your report and your GitHub username are public. Please do not include private information in your report."
        ),
        Section(
            title: "Other websites",
            text: "Links open websites such as Wikimedia Commons, Creative Commons, GitHub, X, Discord and the mapping agencies that the satellite images come from. They have their own privacy policies, and may collect information when you visit them."
        ),
        Section(
            title: "Apple",
            text: "If you chose to share app analytics with developers in your device's settings, Apple may give us crash reports and usage numbers for the app. They do not tell us who you are."
        ),
        Section(
            title: "Children",
            text: "The app does not collect data from anyone, including children. Children should ask a parent or guardian before sending a report."
        ),
        Section(
            title: "Changes to this policy",
            text: "This policy may be updated along with the app. The date at the top shows the latest version."
        ),
    ])
}

#Preview {
    NavigationStack { LegalView(document: .terms) }
}
