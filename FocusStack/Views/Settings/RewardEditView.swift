import SwiftUI
import SwiftData

struct RewardEditView: View {
    @Bindable var reward: Reward

    @Query(sort: \TaskItem.sortOrder) private var tasks: [TaskItem]
    @Query(sort: \Routine.sortOrder)  private var routines: [Routine]
    @Environment(\.modelContext)      private var modelContext
    @Environment(\.dismiss)           private var dismiss
    @Environment(\.appLanguage) private var lang
    private var s: Str { Str(lang: lang) }

    @State private var targetType: TargetType = .task

    private enum TargetType: String, CaseIterable {
        case task    = "Task"
        case routine = "Routine"
    }

    private var footerText: String {
        let name: String
        switch targetType {
        case .task:    name = reward.targetTask?.title ?? s.taskFallback
        case .routine: name = reward.targetRoutine?.name.isEmpty == false ? reward.targetRoutine!.name : s.unnamedRoutine
        }
        return s.streakGoalFooter(name)
    }

    var body: some View {
        List {
            // MARK: Name
            Section(s.namePlaceholder) {
                TextField(s.rewardNamePlaceholder, text: $reward.title)
                    .font(.system(size: 17))
                    .padding(.vertical, 2)
            }

            // MARK: Target
            Section(s.linkedTo) {
                Picker("", selection: $targetType) {
                    ForEach(TargetType.allCases, id: \.self) {
                        Text($0.rawValue).tag($0)
                    }
                }
                .pickerStyle(.segmented)
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                .onChange(of: targetType) { _, newValue in
                    // Clear the other target when switching type
                    if newValue == .task    { reward.targetRoutine = nil }
                    if newValue == .routine { reward.targetTask    = nil }
                }

                switch targetType {
                case .task:
                    if tasks.isEmpty {
                        Text(s.noTasksAvailable).foregroundStyle(.secondary)
                    } else {
                        ForEach(tasks) { task in
                            selectRow(
                                label: task.title,
                                selected: reward.targetTask?.id == task.id
                            ) { reward.targetTask = task; reward.targetRoutine = nil }
                        }
                    }
                case .routine:
                    if routines.isEmpty {
                        Text(s.noRoutinesAvailable).foregroundStyle(.secondary)
                    } else {
                        ForEach(routines) { routine in
                            selectRow(
                                label: routine.name.isEmpty ? s.unnamedRoutine : routine.name,
                                selected: reward.targetRoutine?.id == routine.id
                            ) { reward.targetRoutine = routine; reward.targetTask = nil }
                        }
                    }
                }
            }

            // MARK: Streak goal
            Section {
                Stepper(
                    s.daysInARow(reward.requiredStreak),
                    value: $reward.requiredStreak,
                    in: 1...30
                )
            } header: {
                Text(s.streakGoal)
            } footer: {
                Text(footerText)
            }

            // MARK: Delete
            Section {
                Button(role: .destructive) {
                    modelContext.delete(reward)
                    dismiss()
                } label: {
                    Label(s.deleteReward, systemImage: "trash")
                }
            }
        }
        .navigationTitle(reward.title.isEmpty ? s.rewardFallback : reward.title)
        .navigationBarTitleDisplayMode(.inline)
        .scrollContentBackground(.hidden)
        .background(AppTheme.background)
        .onAppear {
            targetType = reward.targetTask != nil ? .task : .routine
        }
    }

    private func selectRow(label: String, selected: Bool, action: @escaping () -> Void) -> some View {
        HStack {
            Text(label).foregroundStyle(selected ? .primary : .secondary)
            Spacer()
            if selected {
                Image(systemName: "checkmark")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.blue)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { action() }
    }
}
