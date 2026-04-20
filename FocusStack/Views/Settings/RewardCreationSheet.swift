import SwiftUI
import SwiftData

struct RewardCreationSheet: View {
    var preselectedChild: ChildProfile? = nil

    @Environment(\.dismiss)       private var dismiss
    @Environment(\.modelContext)  private var modelContext
    @Environment(\.appLanguage) private var lang
    private var s: Str { Str(lang: lang) }

    @Query(sort: \TaskItem.sortOrder) private var tasks: [TaskItem]
    @Query(sort: \Routine.sortOrder)  private var routines: [Routine]

    @State private var title          = ""
    @State private var requiredStreak = 5
    @State private var targetType     = TargetType.task
    @State private var selectedTask: TaskItem?   = nil
    @State private var selectedRoutine: Routine? = nil

    private enum TargetType: String, CaseIterable {
        case task    = "Task"
        case routine = "Routine"
    }

    private var isValid: Bool {
        !title.trimmingCharacters(in: .whitespaces).isEmpty &&
        (targetType == .task ? selectedTask != nil : selectedRoutine != nil)
    }

    private var footerText: String {
        let name: String
        switch targetType {
        case .task:    name = selectedTask?.title ?? s.taskFallback
        case .routine: name = selectedRoutine.flatMap { $0.name.isEmpty ? nil : $0.name } ?? s.unnamedRoutine
        }
        return s.streakGoalFooter(name)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(s.namePlaceholder) {
                    TextField(s.rewardNamePlaceholder, text: $title)
                }

                Section(s.linkedTo) {
                    Picker("", selection: $targetType) {
                        ForEach(TargetType.allCases, id: \.self) {
                            Text($0.rawValue).tag($0)
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))

                    switch targetType {
                    case .task:
                        if tasks.isEmpty {
                            Text(s.noTasksAvailable).foregroundStyle(.secondary)
                        } else {
                            ForEach(tasks) { task in
                                selectRow(label: task.title, selected: selectedTask?.id == task.id) {
                                    selectedTask = task
                                }
                            }
                        }
                    case .routine:
                        if routines.isEmpty {
                            Text(s.noRoutinesAvailable).foregroundStyle(.secondary)
                        } else {
                            ForEach(routines) { routine in
                                selectRow(
                                    label: routine.name.isEmpty ? s.unnamedRoutine : routine.name,
                                    selected: selectedRoutine?.id == routine.id
                                ) { selectedRoutine = routine }
                            }
                        }
                    }
                }

                Section {
                    Stepper(
                        s.daysInARow(requiredStreak),
                        value: $requiredStreak,
                        in: 1...30
                    )
                } header: {
                    Text(s.streakGoal)
                } footer: {
                    Text(footerText)
                }
            }
            .navigationTitle(s.newReward)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(s.cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(s.save) { save() }
                        .fontWeight(.semibold)
                        .disabled(!isValid)
                }
            }
        }
        .presentationBackground(AppTheme.background)
    }

    private func selectRow(label: String, selected: Bool, action: @escaping () -> Void) -> some View {
        HStack(spacing: 12) {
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

    private func save() {
        let r = Reward(
            title:          title.trimmingCharacters(in: .whitespaces),
            requiredStreak: requiredStreak,
            targetTask:     targetType == .task    ? selectedTask    : nil,
            targetRoutine:  targetType == .routine ? selectedRoutine : nil
        )
        r.child = preselectedChild
        modelContext.insert(r)
        dismiss()
    }
}
