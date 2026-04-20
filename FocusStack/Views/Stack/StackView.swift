import SwiftUI
import SwiftData

struct StackView: View {
    @Query(filter: #Predicate<TaskItem> { !$0.isPaused }, sort: \TaskItem.sortOrder)
    private var tasks: [TaskItem]

    @Environment(HapticsService.self) private var haptics
    @Environment(AudioService.self) private var audio
    @State private var stackViewModel = StackViewModel()

    var body: some View {
        ZStack {
            Color(.systemBackground).ignoresSafeArea()

            if tasks.isEmpty {
                emptyState
            } else {
                cardStack
            }
        }
    }

    private var cardStack: some View {
        ZStack {
            ForEach(tasks.prefix(3).reversed()) { task in
                CardView(
                    task: task,
                    isActive: task.id == tasks.first?.id,
                    onComplete: {
                        haptics.playDone()
                        audio.playDone()
                        stackViewModel.completeTask(task)
                    },
                    onPause: {
                        stackViewModel.pauseTask(task)
                    }
                )
            }
        }
        .padding(.horizontal, 24)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Text("Stack clear")
                .font(.system(size: 17, weight: .medium, design: .monospaced))
                .foregroundStyle(.secondary)
        }
    }
}
