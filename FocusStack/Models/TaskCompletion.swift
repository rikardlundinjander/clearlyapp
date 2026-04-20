import Foundation
import SwiftData

/// A single completion event — created each time a task is swiped done.
/// TaskItem is the permanent template; TaskCompletion is the ephemeral record.
@Model
final class TaskCompletion {
    var id: UUID
    var taskID: UUID          // which task template was completed
    var completedAt: Date     // timestamp
    var xpAwarded: Int

    /// Snapshot of the task title at the time of completion.
    /// Preserved even if the task is later deleted.
    var taskTitleSnapshot: String

    /// Copied from child.id at creation for fast filtering without a join.
    var childID: UUID?

    /// The child profile this completion belongs to. Nullified when ChildProfile is deleted.
    var child: ChildProfile?

    init(taskID: UUID, xpAwarded: Int, taskTitle: String = "", childID: UUID? = nil) {
        self.id                = UUID()
        self.taskID            = taskID
        self.completedAt       = Date()
        self.xpAwarded         = xpAwarded
        self.taskTitleSnapshot = taskTitle
        self.childID           = childID
    }
}
