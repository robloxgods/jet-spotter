import UIKit
import UserNotifications

/// Tells the player about new daily challenges, and about the ones that are almost over.
///
/// The device shows them by itself, so nothing is sent from the internet. iOS only keeps 64 of them, and
/// what a warning says depends on that day's challenges. So they are planned again whenever something changes.
enum DailyNotifications {
    /// "Enable Notifications" turns off the other two as well.
    static let enabledKey = "enablesNotifications"
    static let newChallengesKey = "notifiesAboutNewChallenges"
    static let warningsKey = "warnsBeforeChallengesEnd"

    /// How many days the warnings go on for if the app is never opened.
    private static let warningDays = 60
    private static let warningTime: TimeInterval = 60 * 60

    struct Plan: Equatable {
        let id: String
        let text: String
        /// In UTC, like the days of the challenges.
        let time: DateComponents
        let repeats: Bool
    }

    private static var latestUpdate: Task<Void, Never>?

    /// All of them are on until the player turns them off.
    static func isOn(_ key: String, in defaults: UserDefaults = .standard) -> Bool {
        defaults.object(forKey: key) as? Bool ?? true
    }

    /// Asks for permission if iOS hasn't done that yet. It only does so once.
    static func askForPermission() {
        guard isOn(enabledKey) else { return }
        Task {
            _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
            update()
        }
    }

    /// Whether the player turned them off outside of the app.
    static func areBlocked() async -> Bool {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
    }

    /// Call this after anything that `plans` depends on has changed.
    static func update() {
        let plans = plans(at: .now, unfinished: GuessingGame.unfinishedChallenges())
        // One after another, so two updates never mix.
        latestUpdate = Task { [latestUpdate] in
            await latestUpdate?.value
            let center = UNUserNotificationCenter.current()
            center.removeAllPendingNotificationRequests()
            for plan in plans {
                // Without a title, iOS shows the name of the app.
                let content = UNMutableNotificationContent()
                content.body = plan.text
                content.sound = .default
                let trigger = UNCalendarNotificationTrigger(dateMatching: plan.time, repeats: plan.repeats)
                try? await center.add(UNNotificationRequest(identifier: plan.id, content: content, trigger: trigger))
            }
        }
    }

    /// The unfinished challenges are the ones of today. On the days after that, none are finished yet.
    static func plans(
        at now: Date,
        unfinished: [DailyChallenge.Kind],
        defaults: UserDefaults = .standard
    ) -> [Plan] {
        guard isOn(enabledKey, in: defaults) else { return [] }
        var plans: [Plan] = []
        if isOn(newChallengesKey, in: defaults) {
            plans.append(Plan(
                id: "newChallenges",
                text: "✈️ A new Daily challenge has arrived!".translated,
                time: DateComponents(timeZone: .gmt, hour: 0, minute: 0),
                repeats: true
            ))
        }
        if isOn(warningsKey, in: defaults) {
            let today = DailyChallenge.day(at: now)
            for day in today..<today + warningDays {
                let time = DailyChallenge.end(of: day) - warningTime
                guard time > now, let text = warning(for: day == today ? unfinished : DailyChallenge.Kind.allCases) else { continue }
                var calendar = Calendar(identifier: .gregorian)
                calendar.timeZone = .gmt
                plans.append(Plan(
                    id: "warning.\(day)",
                    text: text,
                    time: calendar.dateComponents([.calendar, .timeZone, .year, .month, .day, .hour, .minute], from: time),
                    repeats: false
                ))
            }
        }
        return plans
    }

    /// Nil if there is nothing left to do.
    private static func warning(for unfinished: [DailyChallenge.Kind]) -> String? {
        switch (unfinished.contains(.jets), unfinished.contains(.turboprops)) {
        case (true, true): "⚠️ Make sure to complete your Daily challenges before they depart in 1 hour!".translated
        case (true, false): "⚠️ Make sure to complete your Jet Airliner Daily challenge before it departs in 1 hour!".translated
        case (false, true): "⚠️ Make sure to complete your Turboprop Daily challenge before it departs in 1 hour!".translated
        case (false, false): nil
        }
    }
}

extension AppDelegate: UNUserNotificationCenterDelegate {
    /// Without this, iOS doesn't show them while the app is open.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list, .sound])
    }

    /// Tapping any of them opens the Daily page.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        if response.actionIdentifier == UNNotificationDefaultActionIdentifier { WidgetRequest.shared.place = .daily }
        completionHandler()
    }
}
