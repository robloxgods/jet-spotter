import SwiftUI

/// The level that belongs to a JetSpotter Rating. Every rating point is 1 XP.
struct PlayerLevel: Equatable {
    /// Starts at 1.
    private(set) var number = 1
    /// What was earned since this level began.
    private(set) var xp: Int
    /// What this level takes. The first one takes 10, and every next one twice as much.
    private(set) var neededXP = 10

    init(rating: Int) {
        xp = max(rating, 0)
        while xp >= neededXP {
            xp -= neededXP
            neededXP *= 2
            number += 1
        }
    }

    /// From 0 to 1.
    var progress: Double { Double(xp) / Double(neededXP) }
}

struct LevelBar: View {
    let level: PlayerLevel
    /// How much of the bar is filled, from 0 to 1. Separate from the level, so it can be animated.
    let filled: Double

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text("Level %@".translated(with: "\(level.number)"))
                    .font(.headline)
                Spacer()
                Text("\(level.xp.text) / \(level.neededXP.text) XP".leftToRight)
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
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
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    List {
        LevelBar(level: PlayerLevel(rating: 45), filled: PlayerLevel(rating: 45).progress)
    }
}
