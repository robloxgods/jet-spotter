import SwiftUI

struct DailyView: View {
    @Environment(AppNavigation.self) private var navigation
    @State private var today = DailyChallenge.today
    @State private var isShowingNoConnection = false
    @State private var hasCheckedReopenedPage = false

    var body: some View {
        @Bindable var navigation = navigation
        NavigationStack(path: $navigation.dailyPath) {
            BannerPage(
                name: AppTab.daily.title,
                photo: "MenuDaily",
                details: AppTab.daily.details
            ) {
                VStack(spacing: 20) {
                    ForEach(DailyChallenge.Kind.allCases) { kind in
                        ChallengeButton(challenge: DailyChallenge(kind: kind, day: today), open: open)
                    }
                    Countdown(today: $today)
                }
                .frame(maxWidth: 640)
                .padding(.horizontal, 30)
                .padding(.bottom, 32)
            }
            .navigationDestination(for: AppPage.self, destination: \.view)
        }
        .noConnectionPopup(isPresented: $isShowingNoConnection)
        .onChange(of: Connection.shared.isOffline, initial: true) { checkReopenedPage() }
        .onChange(of: navigation.requestedChallenge, initial: true) { openRequestedChallenge() }
    }

    private func open(_ challenge: DailyChallenge) {
        if Connection.shared.isOffline == true {
            isShowingNoConnection = true
        } else {
            navigation.dailyPath = [.daily(challenge)]
        }
    }

    /// A widget asked for it.
    private func openRequestedChallenge() {
        guard let kind = navigation.requestedChallenge else { return }
        navigation.requestedChallenge = nil
        open(DailyChallenge(kind: kind, day: DailyChallenge.today))
    }

    /// "Restart on last page" and widgets open the challenge before iOS answers, so that is checked too.
    /// Losing the connection later doesn't close the challenge; its Guess button checks instead.
    private func checkReopenedPage() {
        guard !hasCheckedReopenedPage, let isOffline = Connection.shared.isOffline else { return }
        hasCheckedReopenedPage = true
        if isOffline, !navigation.dailyPath.isEmpty {
            navigation.dailyPath = []
            isShowingNoConnection = true
        }
    }
}

private struct ChallengeButton: View {
    let challenge: DailyChallenge
    let open: (DailyChallenge) -> Void

    var body: some View {
        Button {
            open(challenge)
        } label: {
            PhotoCard(photo: challenge.buttonAircraft(in: challenge.kind.aircraft).photoName, photoAspectRatio: 1.9) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(challenge.kind.title)
                        .font(.headline)
                    Text(challenge.kind.details)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    result
                        .font(.footnote.weight(.semibold))
                        .padding(.top, 3)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .buttonStyle(PressableCardStyle())
    }

    @ViewBuilder
    private var result: some View {
        switch GuessingGame.daily(challenge).outcome {
        case .playing:
            EmptyView()
        case .won:
            Label("Completed".translated, systemImage: "checkmark.circle.fill")
                .foregroundStyle(.green)
        case .lost:
            Label("Out of guesses".translated, systemImage: "xmark.circle.fill")
                .foregroundStyle(.red)
        }
    }
}

/// Counts down to the next challenges, and moves the page on to them when they start.
private struct Countdown: View {
    @Binding var today: Int

    var body: some View {
        // Starts on a whole second, so the last tick is exactly at midnight.
        TimelineView(.periodic(from: Date(timeIntervalSince1970: 0), by: 1)) { context in
            let current = DailyChallenge.day(at: context.date)
            let seconds = max(0, Int(DailyChallenge.end(of: current).timeIntervalSince(context.date).rounded(.up)))
            VStack(spacing: 10) {
                VStack(spacing: 2) {
                    Text("Time until next Daily Challenge".translated)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text(String(format: "%02d:%02d:%02d", seconds / 3600, seconds / 60 % 60, seconds % 60))
                        .font(.system(.largeTitle, design: .rounded, weight: .bold))
                        .monospacedDigit()
                }
                .accessibilityElement(children: .combine)

                Label("Refreshes at midnight UTC".translated, systemImage: "info.circle")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color(.tertiarySystemFill), in: .rect(cornerRadius: 10))
            }
            .frame(maxWidth: .infinity)
            .padding(16)
            .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 22))
            .onChange(of: current, initial: true) { today = current }
        }
    }
}

#Preview {
    DailyView()
        .environment(AppNavigation())
}
