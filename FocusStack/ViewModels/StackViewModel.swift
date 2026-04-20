import Foundation
import Observation
import SwiftData
import CoreGraphics

@MainActor
@Observable
final class StackViewModel {
    var tasks: [TaskItem] = []
    var activeCardOffset: CGSize = .zero
    var isExpanded: Bool = false

    var activeTask: TaskItem? { tasks.first(where: { !$0.isCompleted && !$0.isPaused }) }

    func completeTask(_ task: TaskItem) {
        task.completedAt = Date()
    }

    func pauseTask(_ task: TaskItem) {
        task.isPaused = true
    }

    func resumeTask(_ task: TaskItem) {
        task.isPaused = false
    }
}
