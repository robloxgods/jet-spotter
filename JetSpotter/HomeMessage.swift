import SwiftUI
import UIKit

/// The small message at the very bottom of Home.
struct HomeMessage: View {
    @State private var today = Date.now

    var body: some View {
        Text(Self.message(on: today).translated)
            .font(.footnote)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            // Sent at midnight and when the time zone changes, or once the app is open again after that.
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
                today = .now
            }
            .onAppear { today = .now }
    }

    /// Picked once, so it stays the same until the app is closed and opened again.
    private static let picked = pool.randomElement() ?? ""

    /// April 1 always has its own message, by the device's own date.
    static func message(on date: Date, timeZone: TimeZone = .current) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let day = calendar.dateComponents([.month, .day], from: date)
        return day.month == 4 && day.day == 1 ? aprilFools : picked
    }

    static let aprilFools = "poisson d’avril (April Fish) plane has been added! Go find it!"

    static let pool = [
        "Those DC-10’s aren’t gonna guess themselves!",
        "Eat, Sleep, JetSpotter, Repeat",
        "I bet you don’t know the plane in Turboprop daily",
        "Have you studied your Turboprops?",
        "Are the Tu-144’s Canards ears or mustaches?",
        "How do you even deal with Turboprops?",
        "How does one remember every Turboprop?",
        "Study, Planespot, Guess, Repeat",
        "The next daily will not be an MD-11",
        "YYZ is Toronto airport, by the way",
        "Why did the Concorde cross the road?",
        "Sorry, I got too lazy to write this...",
        "WHY did it HAVE to be another Regional Jet?",
        "Seriously, HOW do you know that was an A321?",
        "Wait, this livery doesn’t exist... Ah, forgot about the None option",
        "You can change the icon, or don’t.",
        "Does anyone even read these?",
        "There are over 500 images to guess! Get to the chopper!",
        "I bet you can’t guess the Satellite Airport in under 3 tries!",
        "Why did Korean Air have to change their livery??",
        "What kind of developer makes me guess Turboprops anyway?",
        "I swear that control tower looked like Incheon!!! Oh well...",
        "That is the 9th RJ in a row!",
        "Boeing fans can use “If it’s Airbus, I’m taking the bus” to get back at Airbus fans...",
        "Man, that got boring fast!",
        "What time is it, Mr. Boeing?",
        "Why did it HAVE to be ANOTHER Southwest 737",
        "Don’t forget to touch grass!",
        "The 747s you wish to guess are not as close as they appear",
        "Objects in the mirror are closer than they appear... wait, what?",
        "Stay hydrated!",
        "Come back tomorrow?",
        "The Tu-144 is ALWAYS watching!",
        "Help! I’m being held hostage in a MOTD factory!",
        "Nostradamus says that the 777X will NOT come out this year!",
        "[404_MOTD_NOT_FOUND]",
        "Sometimes, it’s really just a skill issue",
        "Did you go out planespotting today?",
        "I, the retired Concorde writing this, will be going on break. Yes, this is your MOTD",
        "OH MY GOD, THIS IS THE 1845TH AIRPORT GUESS!!! AND IT’S STILL SKY BLUE!!!!!",
        "Why can’t we just have ONE day where we only get Boeing and Airbus??",
        "What airline was this again?",
        "When is the next update coming?",
        "Why is the app size so big, they say. Why did you use 90% less data, their carrier says.",
        "See you at O’Hare!",
        "For the 1 MILLIONTH TIME, YOU ARE NOT SEEING BOEING ON TURBOPROP GUESS!",
        "You can tell the DC-10-40 from the DC-10-30 by the tail engine bulge! It’s not that hard",
        "The Concorde isn’t the only supersonic airliner!",
        "AIR CHINA and CHINA AIRLINES are NOT THE SAME",
        "Did you know that China Airlines is from Taiwan, not China?",
        "The odds Korean Air reverts their Livery change are the same odds of the Concorde un-retiring",
        "Seriously, stop asking me to add your photos, they are SO BAD!!! (no offense)",
        "Don’t lose your streak. Or do. I am not the one in charge of that.",
        "Concorde after Thanksgiving feast: Airbus Beluga",
        "Boeing Dreamliner and Dreamlifter are separate planes, by the way!",
        "What’s that funky smell?",
        "Your teacher does not approve",
        "There is no Lockheed Tristar, or is there? Dun Dun Dun! Yes. Yes there is.",
        "I really dislike guessing Turboprops",
        "Sorry, I vent about Turboprops too much",
        "Please wait: Loading Mega Cheat Menu Version 4.9.1",
    ]
}

#Preview {
    HomeMessage()
}
