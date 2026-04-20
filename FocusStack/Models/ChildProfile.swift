import Foundation
import SwiftData

@Model
final class ChildProfile {
    var id: UUID
    var name: String
    /// Hex color for avatar background, e.g. "43c43f". Empty = use default green.
    var colorHex: String
    var sortOrder: Int
    var createdAt: Date

    var parent: ParentAccount?

    /// Optional avatar photo — stored as external blob to keep the main store lean.
    @Attribute(.externalStorage)
    var avatarImageData: Data?

    @Relationship(deleteRule: .cascade)
    var routines: [Routine] = []

    @Relationship(deleteRule: .cascade)
    var tasks: [TaskItem] = []

    @Relationship(deleteRule: .cascade)
    var rewards: [Reward] = []

    @Relationship(deleteRule: .cascade)
    var completions: [TaskCompletion] = []

    @Relationship(deleteRule: .cascade, inverse: \Streak.child)
    var streak: Streak?

    init(name: String, colorHex: String = "43c43f", sortOrder: Int = 0) {
        self.id        = UUID()
        self.name      = name
        self.colorHex  = colorHex
        self.sortOrder = sortOrder
        self.createdAt = Date()
    }
}
