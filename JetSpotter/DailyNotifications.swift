import UIKit
import UserNotifications

/// Tells the player about new daily challenges, the ones that are almost over, and what happened on this day
/// in aviation history.
///
/// The device shows them by itself, so nothing is sent from the internet. iOS only keeps 64 of them, and
/// what a warning says depends on that day's challenges. So they are planned again whenever something changes.
enum DailyNotifications {
    /// "Enable Notifications" turns off the others as well.
    static let enabledKey = "enablesNotifications"
    static let newChallengesKey = "notifiesAboutNewChallenges"
    static let warningsKey = "warnsBeforeChallengesEnd"
    static let historyKey = "notifiesAboutHistory"

    /// How many of the ones that are different every day are planned. If the app isn't opened, they end after that.
    private static let mostPlans = 62
    private static let warningTime: TimeInterval = 60 * 60
    /// On the device's own clock.
    private static let historyHour = 9
    private static let historyID = "history."

    struct Plan: Equatable {
        let id: String
        /// Without one, iOS shows the name of the app.
        var title: String?
        let text: String
        /// In UTC for the challenges, like their days. Without a time zone, it is the one the device is in.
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
                let content = UNMutableNotificationContent()
                if let title = plan.title { content.title = title }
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
        let warns = isOn(warningsKey, in: defaults), hasHistory = isOn(historyKey, in: defaults)
        let days = warns && hasHistory ? mostPlans / 2 : mostPlans
        if warns {
            let today = DailyChallenge.day(at: now)
            for day in today..<today + days {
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
        if hasHistory { plans += historyPlans(at: now, days: days) }
        return plans
    }

    private static func historyPlans(at now: Date, days: Int) -> [Plan] {
        // The device can use another kind of calendar, but the events are by this one.
        let calendar = Calendar(identifier: .gregorian)
        return (0..<days).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now)),
                  let time = calendar.date(bySettingHour: historyHour, minute: 0, second: 0, of: day), time > now
            else { return nil }
            let event = HistoryEvent.on(day)
            return Plan(
                id: "\(historyID)\(calendar.component(.year, from: day))-\(event.month)-\(event.day)",
                title: "✈️ Today in Aviation: %@".translated(with: event.dayText),
                text: event.notificationText,
                // Written in the device's own calendar, because naming one here would also fix the time zone.
                time: Calendar.current.dateComponents([.era, .year, .month, .day, .hour, .minute], from: time),
                repeats: false
            )
        }
    }

    /// The page that opens after tapping a notification.
    static func place(for id: String) -> AppPlace { id.hasPrefix(historyID) ? .todayInAviation : .daily }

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

    /// Tapping one opens the page it is about.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        if response.actionIdentifier == UNNotificationDefaultActionIdentifier {
            WidgetRequest.shared.place = DailyNotifications.place(for: response.notification.request.identifier)
        }
        completionHandler()
    }
}
