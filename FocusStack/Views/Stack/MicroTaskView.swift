import SwiftUI

struct MicroTaskView: View {
    let task: TaskItem

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(task.subtasks) { subtask in
                SubtaskRow(subtask: subtask) { completed in
                    if let index = task.subtasks.firstIndex(where: { $0.id == subtask.id }) {
                        task.subtasks[index].isCompleted = completed
                    }
                }
            }
        }
        .padding(.vertical, 8)
    }
}

private struct SubtaskRow: View {
    let subtask: Subtask
    let onToggle: (Bool) -> Void

    var body: some View {
        Button {
            onToggle(!subtask.isCompleted)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: subtask.isCompleted ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(subtask.isCompleted ? .green : .secondary)
                    .font(.system(size: 18))

                Text(subtask.title)
                    .font(.system(size: 15))
                    .foregroundStyle(subtask.isCompleted ? .secondary : .primary)
                    .strikethrough(subtask.isCompleted)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
        }
        .buttonStyle(.plain)
    }
}
