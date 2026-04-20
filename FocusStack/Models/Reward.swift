import Foundation
import SwiftData

enum RewardType: String, Codable {
    case mysteryBox
    case theme
    case soundscape
}

@Model
final class Reward {
    var id: UUID
    var type: RewardType
    var name: String
    var unlockedAt: Date
    var isRevealed: Bool

    init(type: RewardType, name: String) {
        self.id = UUID()
        self.type = type
        self.name = name
        self.unlockedAt = Date()
        self.isRevealed = false
    }
}
