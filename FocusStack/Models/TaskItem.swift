import Foundation
import SwiftData

@Model
final class TaskItem {
    var id: UUID
    var title: String
    var subtasks: [Subtask]
    var timerDuration: TimeInterval? // nil = no timer
    var xpValue: Int
    var completedAt: Date?
    var isPaused: Bool
    var sortOrder: Int

    init(
        title: String,
        subtasks: [Subtask] = [],
        timerDuration: TimeInterval? = nil,
        xpValue: Int = 10,
        sortOrder: Int = 0
    ) {
        self.id = UUID()
        self.title = title
        self.subtasks = subtasks
        self.timerDuration = timerDuration
        self.xpValue = xpValue
        self.sortOrder = sortOrder
        self.completedAt = nil
        self.isPaused = false
    }

    var isCompleted: Bool { completedAt != nil }
}

struct Subtask: Codable, Identifiable {
    var id: UUID = UUID()
    var title: String
    var isCompleted: Bool = false
}
