import SwiftUI

/// The level that belongs to a JetSpotter Rating. Every rating point is 1 XP.
struct PlayerLevel: Equatable {
    static let highest = 25

    /// Starts at 1.
    private(set) var number = 1
    /// What was earned since this level began.
    private(set) var xp: Int
    /// What this level takes. The first one takes 10, and every next one twice as much.
    private(set) var neededXP = 10

    init(rating: Int) {
        xp = max(rating, 0)
        while xp >= neededXP, !isHighest {
            xp -= neededXP
            neededXP *= 2
            number += 1
        }
    }

    /// The rating still goes up after this, but the level doesn't.
    var isHighest: Bool { number == Self.highest }

    /// From 0 to 1.
    var progress: Double { isHighest ? 1 : Double(xp) / Double(neededXP) }

    /// Such as "Level 3".
    static func title(of number: Int) -> String { "Level %@".translated(with: "\(number)") }
}

/// The easter egg behind "(MAX)" at the highest level: a Boeing 737 MAX.
enum MaxPhoto {
    static let label = "(MAX)"
    /// Its credit is only in Image Credit after it was found.
    static let foundKey = "hasFoundMaxPhoto"

    static var photo: ZoomablePhoto {
        let credited = CreditedPhoto.maxLevel
        return ZoomablePhoto(name: credited.id, label: credited.title, source: credited.source)
    }
}

struct LevelBar: View {
    let level: PlayerLevel
    /// How much of the bar is filled, from 0 to 1. Separate from the level, so it can be animated.
    let filled: Double
    @AppStorage(MaxPhoto.foundKey) private var hasFoundMaxPhoto = false
    @Environment(AppNavigation.self) private var navigation: AppNavigation?

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                HStack(spacing: 5) {
                    Text(PlayerLevel.title(of: level.number))
                    if level.isHighest { maxButton }
                }
                .font(.headline)
                Spacer()
                if !level.isHighest {
                    Text("\(level.xp.text) / \(level.neededXP.text) XP".leftToRight)
                        .font(.subheadline)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.5)

            GeometryReader { bar in
                Capsule()
                    .fill(Color.accentColor)
                    .frame(width: bar.size.width * filled)
            }
            .frame(height: 10)
            .background(Color(.tertiarySystemFill))
            .clipShape(.capsule)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: level.isHighest ? .contain : .combine)
    }

    /// Looks like the rest of the text. It opens the photo even if "Allow Image Zoom" is off.
    private var maxButton: some View {
        Button {
            Haptics.play(.press)
            hasFoundMaxPhoto = true
            navigation?.showInFullScreen(MaxPhoto.photo)
        } label: {
            Text(MaxPhoto.label)
                .foregroundStyle(Color.primary)
                // Easier to tap, without taking up more room.
                .padding(10)
                .contentShape(.rect)
                .padding(-10)
        }
        // Otherwise a tap anywhere in the row presses it.
        .buttonStyle(.borderless)
    }
}

#Preview {
    List {
        LevelBar(level: PlayerLevel(rating: 45), filled: PlayerLevel(rating: 45).progress)
        LevelBar(level: PlayerLevel(rating: 200_000_000), filled: 1)
    }
}
