import Foundation
import SwiftData

@Model
final class Streak {
    var id: UUID
    var currentStreak: Int
    var longestStreak: Int
    var shieldsAvailable: Int
    var lastCompletedDate: Date?
    var totalXP: Int
    var level: Int

    init() {
        self.id = UUID()
        self.currentStreak = 0
        self.longestStreak = 0
        self.shieldsAvailable = 0
        self.lastCompletedDate = nil
        self.totalXP = 0
        self.level = 1
    }

    static let xpPerLevel = 100

    var xpToNextLevel: Int {
        Self.xpPerLevel - (totalXP % Self.xpPerLevel)
    }

    var progressToNextLevel: Double {
        Double(totalXP % Self.xpPerLevel) / Double(Self.xpPerLevel)
    }
}
