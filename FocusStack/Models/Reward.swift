import Foundation
import SwiftData

enum RewardStatus: String, Codable, CaseIterable {
    case active    // streak in progress
    case unlocked  // streak met — waiting for parent to approve
    case redeemed  // parent approved
}

@Model
final class Reward {
    var id: UUID
    var title: String
    /// The child profile this reward belongs to.
    var child: ChildProfile?
    var requiredStreak: Int     // consecutive days needed
    var targetTask: TaskItem?
    var targetRoutine: Routine?
    var status: RewardStatus
    var unlockedAt: Date?
    var redeemedAt: Date?       // most recent approval date
    var createdAt: Date

    init(
        title: String,
        requiredStreak: Int,
        targetTask: TaskItem? = nil,
        targetRoutine: Routine? = nil
    ) {
        self.id             = UUID()
        self.title          = title
        self.requiredStreak = requiredStreak
        self.targetTask     = targetTask
        self.targetRoutine  = targetRoutine
        self.status         = .active
        self.unlockedAt     = nil
        self.redeemedAt     = nil
        self.createdAt      = Date()
    }

    /// Human-readable name of the target task or routine.
    var targetName: String {
        if let t = targetTask    { return t.title.isEmpty ? "Task" : t.title }
        if let r = targetRoutine { return r.name.isEmpty  ? "Routine" : r.name }
        return "–"
    }

    /// Emoji for the target.
    var targetEmoji: String {
        if let t = targetTask    { return t.emoji }
        if let r = targetRoutine { return r.emoji }
        return ""
    }
}
