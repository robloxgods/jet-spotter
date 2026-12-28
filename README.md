<p align="center">
  <img src="JetSpotter/Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="128" alt="JetSpotter app icon">
</p>

<h1 align="center">JetSpotter</h1>

<p align="center">A plane spotting guessing game for iPhone, iPad and Mac.</p>

You get a photo of a plane, zoomed in very far. Can you tell what it is? Every wrong guess zooms out a bit, and you have 5 guesses to get it right.

## Game modes

### Daily Challenge

One jet airliner and one turboprop every day, the same for everyone. Guess the manufacturer, variant and airline. New ones start at midnight UTC.

### Unlimited

Play as many rounds as you like, with 429 photos of jet airliners and 75 of turboprops.

| Jet airliners | What you guess |
| --- | --- |
| Easy | Manufacturer and variant (Boeing, Airbus and McDonnell Douglas only) |
| Medium | Manufacturer and variant |
| Hard | Manufacturer, variant and airline |
| Expert | Manufacturer, variant, sub-variant and airline |
| Airlines | Airline |

| Turboprops | What you guess |
| --- | --- |
| Beginner | Manufacturer and variant |
| Intermediate | Manufacturer, variant and airline |
| Advanced | Manufacturer, variant, sub-variant and airline |

### Minigames

- **Airport Guess:** Name the airport from a photo or a satellite image. Every wrong guess shows how far away the right airport is, with an arrow pointing toward it. There are 82 airports in 36 countries.
- **Impostor Spot:** Two of the three planes are the same type. Tap the one that isn't!
- **Quizzes:** Multiple choice questions about planes, airlines and airports. There are 500 Casual and 500 Thorough ones.
- **Soundboard:** 24 buttons with cockpit sounds, from "Whoop Whoop Pull Up" to the autopilot.
- **Today in Aviation:** Something that happened on this day in aviation history, for every day of the year.

## Other features

- A JetSpotter Rating, statistics and daily streaks
- A Save Key to bring your progress back later or move it to another device
- Home Screen and Lock Screen widgets, and desktop widgets on a Mac
- Notifications for new Daily Challenges, a warning before they end, and what happened today in aviation
- Light and dark themes, three app icons, and five text sizes on iPhone and iPad
- Search in the menus while you guess
- Layouts for iPhone and iPad, in portrait and landscape, and for windows of any size on a Mac

## Requirements

- iOS or iPadOS 18 or later, or macOS 15 or later
- An internet connection for the Daily Challenge

## Building the app

JetSpotter is written in Swift 6 and SwiftUI, and doesn't need any other packages.

1. Clone the repository. It is a big download because of all the photos.

   ```bash
   git clone https://github.com/robloxgods/jet-spotter.git
   ```

2. Open `JetSpotter.xcodeproj` in Xcode. The app is made with Xcode 27.
3. To run it on your own device, choose your team under **Signing & Capabilities** for both the JetSpotter and JetSpotterWidgets targets. You may also have to change the bundle identifiers.
4. Pick a device or simulator and press Run.

| Folder | What's inside |
| --- | --- |
| `JetSpotter` | The app, with its images, sounds and the lists of aircraft and airports |
| `JetSpotterWidgets` | The widgets |
| `AircraftPhotos` | The aircraft photos |

## Photo credits

The aircraft photos are from [Wikimedia Commons](https://commons.wikimedia.org). The airport images are from Wikimedia Commons and from mapping agencies such as the USGS, IGN France and GSI Japan.

They belong to the people and organizations that made them and are used under their own licenses, or are in the public domain. Every author, license and source is listed in the app under **Settings > Image Credit**, and in these files:

- [Jet airliners](JetSpotter/aircraft.json)
- [Turboprops](JetSpotter/turboprops.json)
- [Airports](JetSpotter/airports.json)
- [Menu photos](JetSpotter/menu_photos.json)

If you want to use an image yourself, please follow its license.

## Disclaimer

JetSpotter is made for fun and may contain mistakes, so don't rely on it for flying, navigation or safety. Airline, manufacturer and airport names, logos and liveries belong to their owners. JetSpotter is not connected to, sponsored by or approved by any of them.

## Found a problem?

[Open an issue](https://github.com/robloxgods/jet-spotter/issues) here, or use **Report Issue** in the app's settings.
