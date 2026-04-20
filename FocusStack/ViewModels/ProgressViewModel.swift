import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class ProgressViewModel {
    var streak: Streak?

    var currentStreak: Int { streak?.currentStreak ?? 0 }
    var shieldsAvailable: Int { streak?.shieldsAvailable ?? 0 }
    var level: Int { streak?.level ?? 1 }
    var progressToNextLevel: Double { streak?.progressToNextLevel ?? 0 }

    func addXP(_ amount: Int) {
        guard let streak else { return }
        streak.totalXP += amount
        streak.level = (streak.totalXP / Streak.xpPerLevel) + 1
    }

    func recordCompletion() {
        guard let streak else { return }
        let today = Calendar.current.startOfDay(for: Date())

        if let last = streak.lastCompletedDate {
            let lastDay = Calendar.current.startOfDay(for: last)
            let diff = Calendar.current.dateComponents([.day], from: lastDay, to: today).day ?? 0
            if diff == 1 {
                streak.currentStreak += 1
            } else if diff > 1 {
                if streak.shieldsAvailable > 0 {
                    streak.shieldsAvailable -= 1
                } else {
                    streak.currentStreak = 1
                }
            }
        } else {
            streak.currentStreak = 1
        }

        streak.longestStreak = max(streak.longestStreak, streak.currentStreak)
        streak.lastCompletedDate = Date()

        // Award a shield every 7-day streak
        if streak.currentStreak % 7 == 0 {
            streak.shieldsAvailable += 1
        }
    }
}
