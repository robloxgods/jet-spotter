import SwiftUI

struct TutorialView: View {
    @State private var search = ""

    var body: some View {
        let sections = TutorialSection.matching(search)
        List {
            Section {
                SearchBox(prompt: "Search Tutorial".translated, search: $search)
                    .listRowInsets(EdgeInsets(top: 2, leading: 8, bottom: 2, trailing: 8))
            }
            ForEach(sections) { section in
                Section(section.title) {
                    ForEach(section.rows, content: TutorialRowView.init)
                }
            }
            if sections.isEmpty { NoSearchResults() }
        }
        .scrollDismissesKeyboard(.immediately)
        .navigationTitle(SettingsPage.tutorial.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct TutorialRow: Identifiable {
    enum Icon {
        case symbol(String)
        case color(Color)
    }

    var icon: Icon?
    var title: String?
    let details: String

    var id: String { "\(title ?? "") \(details)" }

    static func step(_ symbol: String, _ title: String, _ details: String) -> TutorialRow {
        TutorialRow(icon: .symbol(symbol), title: title, details: details)
    }

    static func color(_ color: Color, _ title: String, _ details: String) -> TutorialRow {
        TutorialRow(icon: .color(color), title: title, details: details)
    }
}

private struct TutorialRowView: View {
    let row: TutorialRow

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            icon
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                if let title = row.title {
                    Text(title)
                        .font(.headline)
                }
                Text(row.details)
                    .font(.subheadline)
                    .foregroundStyle(row.title == nil ? .primary : .secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var icon: some View {
        switch row.icon {
        case .symbol(let name):
            Image(systemName: name)
                .font(.title3)
                .foregroundStyle(Color.accentColor)
                .frame(width: 32)
        case .color(let color):
            RoundedRectangle(cornerRadius: 6)
                .fill(color)
                .strokeBorder(Color(white: 0.5).opacity(0.5), lineWidth: 1)
                .frame(width: 32, height: 24)
        case nil:
            EmptyView()
        }
    }
}

private struct TutorialSection: Identifiable {
    let title: String
    let rows: [TutorialRow]

    var id: String { title }

    init(_ title: String, _ rows: [TutorialRow]) {
        self.title = title
        self.rows = rows
    }

    /// Only the sections and rows that match. The title of a section finds everything in it.
    static func matching(_ search: String) -> [TutorialSection] {
        all.compactMap { section in
            if section.title.matches(search: search) { return section }
            let rows = section.rows.filter { "\($0.title ?? "") \($0.details)".matches(search: search) }
            return rows.isEmpty ? nil : TutorialSection(section.title, rows)
        }
    }

    private static func modes(of category: UnlimitedCategory) -> TutorialSection {
        TutorialSection("%@ modes".translated(with: category.title), category.modes.map { mode in
            let details = switch mode {
            case .easy, .medium, .turbopropBeginner: "Guess the manufacturer and variant.".translated
            case .hard, .turbopropIntermediate: "Guess the manufacturer, variant and airline.".translated
            case .expert, .turbopropAdvanced: "Guess the manufacturer, variant, sub-variant and airline.".translated
            case .airlines: "Guess the airline.".translated
            }
            return TutorialRow(title: mode.title, details: details)
        })
    }

    private static var all: [TutorialSection] {
        [
            TutorialSection("How to play".translated, [
                .step("photo", "Look at the photo".translated, "It starts very zoomed in. Every wrong guess zooms it out a bit, and your last guess shows the whole photo.".translated),
                .step("list.bullet", "Pick your answer".translated, "Choose from the menus, or search in them. The variants follow the manufacturer you picked, and the sub-variants follow the variant.".translated),
                .step("checkmark.circle", "Press Guess".translated, "You have %@ guesses for each aircraft. The button shows how many are left.".translated(with: "\(GuessingGame.maxGuesses)")),
                .step("arrow.right.circle", "Go to the next one".translated, "When the round is over, press Next Aircraft. Press the camera button to see who took the photo.".translated),
            ]),
            TutorialSection("What the colors mean".translated, [
                .color(.gameGreen, "Green".translated, "This part is right.".translated),
                .color(.black, "Black".translated, "This part is wrong.".translated),
                .color(.gameYellow, "Yellow".translated, "Shown in the answer row when you run out of guesses. You guessed this part right earlier.".translated),
                .color(.gameRed, "Red".translated, "Shown in the answer row when you run out of guesses. You never guessed this part right.".translated),
            ]),
        ]
        + UnlimitedCategory.allCases.map(modes)
        + [
            TutorialSection("Minigames: %@".translated(with: "Airports".translated), [
                .step("photo.on.rectangle", "Two ways to guess".translated, "Image Guess shows a photo of an airport, and Satellite Image shows it from above. You see the whole picture right away.".translated),
                .step("magnifyingglass", "Pick an airport".translated, "Choose one from the menu, or search for its name or code, like JFK. You can guess as often as you want.".translated),
                .step("location.north.line", "Follow the hints".translated, "Every wrong guess shows how far away the right airport is, and an arrow points toward it. You can switch to miles in Settings.".translated),
                .step("star", "Earn points".translated, "The first try gives 100 points. Every wrong guess takes 5 away, but you always get at least 10.".translated),
                .step("forward.fill", "Skip it".translated, "Press the skip button to see the answer. You get no points, and your guesses on that airport are erased.".translated),
            ]),
            TutorialSection("What the distance colors mean".translated, [
                .color(Color(red: 0.10, green: 0.36, blue: 0.90), "Blue".translated, "Your guess is far away. The darker the blue, the further.".translated),
                .color(.white, "White".translated, "Your guess is about 5,000 km (3,100 mi) away.".translated),
                .color(Color(red: 0.86, green: 0.11, blue: 0.11), "Red".translated, "Your guess is close. The darker the red, the closer.".translated),
                .color(.gameGreen, "Green".translated, "You found the right airport.".translated),
            ]),
            TutorialSection("Minigames: %@".translated(with: ImpostorMode.gameTitle), [
                .step("airplane", "Look at the three planes".translated, "Two photos show the same type of plane, but the sub-variant can be different. The third one is the Impostor, a different type that looks similar. The short 747SP counts as its own type.".translated),
                .step("hand.tap", "Pick the Impostor".translated, "Tap its photo, or press Select on it if Allow Image Zoom is on. You only have one try. Look at the length, engines, wings, windows and tail.".translated),
                .step("checkmark.circle", "See the answer".translated, "The Impostor glows green with a checkmark. If you picked another plane, that one glows red with an X. You also see which types the planes are.".translated),
                .step("star", "Earn points".translated, "Finding the Impostor gives %@ points. A wrong answer gives 0, but never takes any away.".translated(with: "\(ImpostorGame.points)")),
                .step("square.stack", "Three modes".translated, "Play with Jet Airliners, Turboprops, or Mixed, which has both.".translated),
            ]),
            TutorialSection("Minigames: %@".translated(with: QuizMode.gameTitle), [
                .step("questionmark.circle", "Answer the question".translated, "Casual questions have 4 choices. Thorough ones have 5 and are much harder. You only have one try, and the right answer glows green.".translated),
                .step("star", "Earn points".translated, "A right answer gives %@ points in Casual and %@ in Thorough. A wrong answer gives 0, but never takes any away.".translated(with: "\(QuizMode.casual.points)", "\(QuizMode.thorough.points)")),
            ]),
            TutorialSection("Minigames: %@".translated(with: Soundboard.title), ([
                .step("speaker.wave.2", "Play a sound".translated, "Each of the %@ buttons plays a sound from the cockpit, such as warnings and autopilot sounds. This one is only for fun, so it gives no points.".translated(with: "\(SoundboardSound.allCases.count)")),
                .step("arrow.counterclockwise", "One at a time".translated, "Press another button to stop the sound and play a new one, or the same button to start it again from the beginning.".translated),
                .step("airplane", "Choose the aircraft".translated, "Tap the name %@ under its button to choose which aircraft that sound comes from.".translated(with: SoundboardSound.pullUp.title)),
                silentModeRow,
                .step("exclamationmark.triangle", "Disclaimer".translated, "Please do not play these sounds out loud at an airport or aboard any aircraft.".translated),
            ] as [TutorialRow?]).compactMap { $0 }),
            TutorialSection("Minigames: %@".translated(with: TodayInAviation.title), [
                .step("calendar", "Something new every day".translated, "Read about something that happened on this day in aviation history. It changes at midnight on your device. This one is only to read, so it gives no points.".translated),
                .step("photo", "The photo".translated, "If JetSpotter has a photo of the same type of plane, airline or airport, you see it with the event. It isn't from the event itself.".translated),
            ]),
            TutorialSection("Image zoom".translated, [
                .step("plus.magnifyingglass", "Turn it on".translated, "Turn on Allow Image Zoom under Options in Settings. It is off at first, since it may give you an advantage.".translated),
                .step("arrow.up.left.and.arrow.down.right", "Look closer".translated, "Tap a photo or its magnifying glass to open it in full screen. Pinch or double tap to zoom, drag to look around, and press the X to close it. While a puzzle is still zoomed in, you only see that part of the photo.".translated),
            ]),
            TutorialSection("Languages".translated, [
                .step("globe", "Change the language".translated, "Pick a language under Options in Settings. %@ uses the language of your device, or English if JetSpotter doesn't have it. Widgets use the language you pick too.".translated(with: AppLanguage.device.title)),
                .step("character.bubble", "Names".translated, "Airport names are translated, but aircraft names never are. Manufacturer and airline names stay in English unless you turn on their options in Settings. You can always search for the English names too.".translated),
            ]),
            TutorialSection("Your progress".translated, [
                .step("chart.bar", "Statistics".translated, "See your JetSpotter Rating, level, solved puzzles and daily streaks in Settings under Statistics.".translated),
                .step("arrow.up.circle", "Levels and XP".translated, "Every point of your JetSpotter Rating is also 1 XP. You start at Level 1 and need 10 XP to reach Level 2. After that, each level needs twice as much XP as the one before: 20, then 40, then 80, and so on. The highest is Level 25. The bar under your rating shows your XP in this level, and it starts from 0 again when you level up.".translated),
                .step("key", "Save Key".translated, "This code at the bottom of Statistics holds your statistics, settings and current puzzles, apart from the open Impostor Spot question. Tap it to copy it, and keep it somewhere safe. It changes as you play, so copy a new one now and then.".translated),
                .step("arrow.counterclockwise", "Restore Data".translated, "Enter a Save Key in Settings to bring back that save, also on another device. It replaces your current data, and guesses on open puzzles start over.".translated),
                .step("trash", "Erase all Data".translated, "This resets the whole app. Copy your Save Key first if you may want your progress back.".translated),
            ]),
            TutorialSection("Good to know".translated, [
                "If a variant has no sub-variants, that menu is grayed out.".translated,
                "Some aircraft have no airline. Pick None at the top of the airline menu for those.".translated,
                "Sub-variants that look almost the same are grouped together, like the 747 -100/-200/SR.".translated,
                "There are two Daily Challenges, a jet airliner and a turboprop. You guess the manufacturer, variant and airline. Everyone gets the same aircraft, and new ones start at midnight UTC. You need an internet connection to play them.".translated,
                "If you allow notifications, you hear about new Daily Challenges, and get a warning 1 hour before they end if you haven't finished them. You can turn each of these off under Notifications in Settings.".translated,
                "Today in Aviation also sends you its event at 9 AM. You can turn that off under Notifications in Settings too.".translated,
                "Every win adds to your JetSpotter Rating. In the aircraft modes, harder modes and more guesses left give more points, and losing never takes any away.".translated,
                "Your round is saved in every mode, so you can leave and come back to it.".translated,
                "You can search in Settings, in this Tutorial and in Image Credit.".translated,
            ].map { TutorialRow(details: $0) } + homeScreenRows),
        ]
    }

    /// Nil on a Mac, which has no Silent Mode.
    private static var silentModeRow: TutorialRow? {
        guard !MacVersion.isRunning else { return nil }
        return .step("bell.slash", "Silent Mode".translated, "The Soundboard is muted while your device is in Silent Mode. To change that, turn off Mute soundboard on Silent under Options in Settings.".translated)
    }

    /// A Mac shows widgets on the desktop, and has no Home Screen or Lock Screen for them.
    private static var homeScreenRows: [TutorialRow] {
        let texts = MacVersion.isRunning ? [
            "There are JetSpotter widgets for your desktop. The daily ones show the time until the next challenge and whether you completed it.".translated,
        ] : [
            "Hold the JetSpotter icon on your Home Screen to go straight to Daily or Unlimited.".translated,
            "There are JetSpotter widgets for your Home Screen, and two for your Lock Screen. The daily ones show the time until the next challenge and whether you completed it.".translated,
        ]
        return texts.map { TutorialRow(details: $0) }
    }
}

#Preview {
    NavigationStack { TutorialView() }
}
