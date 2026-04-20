import Foundation
import SwiftData

@Model final class TaskItem {
    var id: UUID
    var title: String
    var category: String
    var emoji: String
    /// Filename (without extension) of the selected PDF sticker. Empty = no sticker selected.
    var sticker: String
    var subtasks: [Subtask]
    var timerDuration: TimeInterval?
    var xpValue: Int
    var sortOrder: Int

    /// Temporarily pushed to back of queue within a session.
    /// Reset each new day via ContentView.dailyReset().
    var isPaused: Bool

    /// If true, swipe-down (skip) is blocked and triggers a shake instead.
    var notSkippable: Bool

    /// Optional parent routine
    var routine: Routine?

    /// The child profile this task belongs to. Nullified when ChildProfile is deleted.
    var child: ChildProfile?

    init(
        title: String,
        category: String = "",
        emoji: String = "",
        sticker: String = "",
        subtasks: [Subtask] = [],
        timerDuration: TimeInterval? = nil,
        xpValue: Int = 10,
        sortOrder: Int = 0,
        notSkippable: Bool = false
    ) {
        self.id            = UUID()
        self.title         = title
        self.category      = category
        self.emoji         = emoji
        self.sticker       = sticker
        self.subtasks      = subtasks
        self.timerDuration = timerDuration
        self.xpValue       = xpValue
        self.sortOrder     = sortOrder
        self.isPaused      = false
        self.notSkippable  = notSkippable
    }
}

struct Subtask: Codable, Identifiable {
    var id: UUID = UUID()
    var title: String
    var isCompleted: Bool = false
}
