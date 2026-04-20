import Foundation
import Observation
import SwiftData
import UserNotifications

@MainActor
@Observable
final class RewardViewModel {

    // MARK: Mystery box
    var showMysteryBox: Bool = false
    private var completedTaskCount: Int = 0
    private let mysteryBoxThreshold = 5

    func onTaskCompleted() {
        completedTaskCount += 1
        if completedTaskCount % mysteryBoxThreshold == 0 {
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(2500))
                showMysteryBox = true
            }
        }
    }

    func dismissMysteryBox() {
        showMysteryBox = false
    }

    // MARK: Streak-based rewards

    /// Counts consecutive calendar days, going backwards from today, on which the
    /// reward's target task or routine had at least one TaskCompletion.
    /// Only completions after the reward's last reset point (redeemedAt ?? createdAt) count.
    func currentStreak(for reward: Reward, completions: [TaskCompletion]) -> Int {
        let calendar = Calendar.current

        // Collect the task IDs that count for this reward
        let relevantIDs: Set<UUID>
        if let task = reward.targetTask {
            relevantIDs = [task.id]
        } else if let routine = reward.targetRoutine {
            relevantIDs = Set(routine.tasks.map { $0.id })
        } else {
            return 0
        }
        guard !relevantIDs.isEmpty else { return 0 }

        // Only count completions that happened after the reward's last reset
        let startBound = reward.redeemedAt ?? reward.createdAt
        let relevantCompletions = completions.filter {
            relevantIDs.contains($0.taskID) && $0.completedAt >= startBound
        }

        // Build a set of start-of-day dates that had at least one completion
        let completedDays = Set(relevantCompletions.map {
            calendar.startOfDay(for: $0.completedAt)
        })

        // Walk backwards from today counting consecutive completed days
        var streak = 0
        var checkDate = calendar.startOfDay(for: Date())
        while completedDays.contains(checkDate) {
            streak += 1
            guard let prev = calendar.date(byAdding: .day, value: -1, to: checkDate) else { break }
            checkDate = prev
            if streak > 365 { break }
        }
        return streak
    }

    /// Called after every task completion. Checks all active rewards and unlocks
    /// any that have hit their streak goal. Call this after inserting the new
    /// TaskCompletion into the modelContext.
    func checkAndUnlock(
        rewards: [Reward],
        completions: [TaskCompletion],
        childName: String
    ) {
        for reward in rewards where reward.status == .active {
            let streak = currentStreak(for: reward, completions: completions)
            if streak >= reward.requiredStreak {
                reward.status     = .unlocked
                reward.unlockedAt = Date()
                sendUnlockNotification(reward: reward, childName: childName)
            }
        }
    }

    /// Parent approves an unlocked reward. Records the redemption date and
    /// resets the reward to active so the child can earn it again.
    func redeemAndReset(_ reward: Reward) {
        reward.redeemedAt = Date()
        reward.status     = .active
        reward.unlockedAt = nil
    }

    // MARK: Notification

    private func sendUnlockNotification(reward: Reward, childName: String) {
        let content        = UNMutableNotificationContent()
        content.title      = "Belöning upplåst! 🎉"
        content.body       = "\(childName) har klarat \"\(reward.title)\" — dags att godkänna!"
        content.sound      = .default
        let request = UNNotificationRequest(
            identifier: "reward-unlock-\(reward.id.uuidString)",
            content: content,
            trigger: nil        // deliver immediately
        )
        UNUserNotificationCenter.current().add(request)
    }
}
