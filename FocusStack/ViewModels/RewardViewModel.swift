import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class RewardViewModel {
    var pendingReward: Reward?
    var showMysteryBox: Bool = false
    private var completedTaskCount: Int = 0
    private let mysteryBoxThreshold = 5

    func onTaskCompleted() {
        completedTaskCount += 1
        if completedTaskCount % mysteryBoxThreshold == 0 {
            let reward = Reward(type: .mysteryBox, name: "Mystery Box")
            pendingReward = reward
            showMysteryBox = true
        }
    }

    func revealReward() {
        pendingReward?.isRevealed = true
        showMysteryBox = false
    }
}
