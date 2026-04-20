import SwiftUI
import SwiftData

// MARK: Task creation sheet

struct TaskCreationSheet: View {
    var preselectedRoutine: Routine? = nil
    var preselectedChild: ChildProfile? = nil

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \TaskItem.sortOrder, order: .reverse) private var allTasks: [TaskItem]
    @Query(sort: \Routine.sortOrder) private var routines: [Routine]

    @State private var title = ""
    @State private var sticker = ""
    @State private var selectedRoutine: Routine? = nil
    @State private var showCreateRoutine = false
    @FocusState private var titleFocused: Bool

    @Environment(\.appLanguage) private var lang
    private var s: Str { Str(lang: lang) }

    var body: some View {
        NavigationStack {
            List {
                // MARK: Task name
                Section {
                    TextField(s.taskNamePlaceholder, text: $title)
                        .font(.system(size: 17))
                        .focused($titleFocused)
                        .padding(.vertical, 2)
                }

                // MARK: Sticker picker
                Section(s.sticker) {
                    StickerPicker(selectedID: $sticker)
                }

                // MARK: Routine picker
                Section(s.routine) {
                    routineRow(label: s.none_, selected: selectedRoutine == nil) {
                        selectedRoutine = nil
                    }

                    ForEach(routines) { routine in
                        routineRow(
                            label: routine.name.isEmpty ? "Unnamed" : routine.name,
                            selected: selectedRoutine?.id == routine.id
                        ) {
                            selectedRoutine = routine
                        }
                    }

                    Button {
                        showCreateRoutine = true
                    } label: {
                        Label(s.newRoutine, systemImage: "plus.circle")
                            .foregroundStyle(.secondary)
                            .font(.system(size: 16))
                    }
                }
            }
            .navigationTitle(s.newTask)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(s.cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(s.add) { addTask() }
                        .fontWeight(.semibold)
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .sheet(isPresented: $showCreateRoutine) {
                RoutineCreationSheet { newRoutine in
                    selectedRoutine = newRoutine
                }
            }
            .onAppear {
                selectedRoutine = preselectedRoutine
                titleFocused = true
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(AppTheme.background)
    }

    private func routineRow(label: String, selected: Bool, action: @escaping () -> Void) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(selected ? .primary : .secondary)
            Spacer()
            if selected {
                Image(systemName: "checkmark")
                    .foregroundStyle(.blue)
                    .font(.system(size: 14, weight: .semibold))
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { action() }
    }

    private func addTask() {
        let nextOrder = (allTasks.first?.sortOrder ?? -1) + 1
        let task = TaskItem(
            title: title.trimmingCharacters(in: .whitespaces),
            category: selectedRoutine?.name ?? "",
            sticker: sticker,
            xpValue: 10,
            sortOrder: nextOrder
        )
        task.routine = selectedRoutine
        task.child   = preselectedChild
        modelContext.insert(task)
        dismiss()
    }
}

// MARK: Task edit sheet

struct TaskEditSheet: View {
    @Bindable var task: TaskItem
    @Query(sort: \Routine.sortOrder) private var routines: [Routine]
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appLanguage) private var lang
    private var s: Str { Str(lang: lang) }

    @State private var showCreateRoutine = false

    var body: some View {
        NavigationStack {
            List {
                Section(s.tasks) {
                    TextField(s.titlePlaceholder, text: $task.title)
                        .font(.system(size: 17))
                        .padding(.vertical, 2)
                }

                Section(s.sticker) {
                    StickerPicker(selectedID: $task.sticker)
                }

                Section(s.routine) {
                    routineRow(label: s.none_, selected: task.routine == nil) {
                        task.routine = nil
                    }

                    ForEach(routines) { routine in
                        routineRow(
                            label: routine.name.isEmpty ? "Unnamed" : routine.name,
                            selected: task.routine?.id == routine.id
                        ) {
                            task.routine = routine
                        }
                    }

                    Button {
                        showCreateRoutine = true
                    } label: {
                        Label(s.newRoutine, systemImage: "plus.circle")
                            .foregroundStyle(.secondary)
                            .font(.system(size: 16))
                    }
                }

                Section("XP") {
                    Stepper("\(task.xpValue) XP", value: $task.xpValue, in: 5...100, step: 5)
                }
            }
            .navigationTitle(s.editTask)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(s.done) { dismiss() }
                }
            }
            .sheet(isPresented: $showCreateRoutine) {
                RoutineCreationSheet { newRoutine in
                    task.routine = newRoutine
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(AppTheme.background)
    }

    private func routineRow(label: String, selected: Bool, action: @escaping () -> Void) -> some View {
        HStack {
            Text(label).foregroundStyle(selected ? .primary : .secondary)
            Spacer()
            if selected {
                Image(systemName: "checkmark")
                    .foregroundStyle(.blue)
                    .font(.system(size: 14, weight: .semibold))
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { action() }
    }
}

// MARK: - Task detail view (nav-push destination)

/// Editable task detail used as a NavigationLink push destination.
/// No inner NavigationStack — navigation chrome is provided by the parent stack.
struct TaskDetailView: View {
    @Bindable var task: TaskItem
    @Query(sort: \Routine.sortOrder) private var routines: [Routine]
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss)      private var dismiss
    @Environment(\.appLanguage)  private var lang
    private var s: Str { Str(lang: lang) }

    @State private var showCreateRoutine = false

    var body: some View {
        List {
            // MARK: Name
            Section(s.tasks) {
                TextField(s.titlePlaceholder, text: $task.title)
                    .font(.system(size: 17))
                    .padding(.vertical, 2)
            }

            // MARK: Sticker
            Section(s.sticker) {
                StickerPicker(selectedID: $task.sticker)
            }

            // MARK: Routine
            Section(s.routine) {
                routineRow(label: s.none_, selected: task.routine == nil) {
                    task.routine = nil
                }
                ForEach(routines) { routine in
                    routineRow(
                        label: routine.name.isEmpty ? s.unnamed : routine.name,
                        selected: task.routine?.id == routine.id
                    ) {
                        task.routine = routine
                    }
                }
                Button {
                    showCreateRoutine = true
                } label: {
                    Label(s.newRoutine, systemImage: "plus.circle")
                        .foregroundStyle(.secondary)
                        .font(.system(size: 16))
                }
            }

            // MARK: XP
            Section("XP") {
                Stepper("\(task.xpValue) XP", value: $task.xpValue, in: 5...100, step: 5)
            }

            // MARK: Delete
            Section {
                Button(role: .destructive) {
                    modelContext.delete(task)
                    dismiss()
                } label: {
                    Label(s.deleteTask, systemImage: "trash")
                }
            }
        }
        .navigationTitle(task.title.isEmpty ? s.unnamed : task.title)
        .navigationBarTitleDisplayMode(.inline)
        .scrollContentBackground(.hidden)
        .background(AppTheme.background)
        .sheet(isPresented: $showCreateRoutine) {
            RoutineCreationSheet { newRoutine in
                task.routine = newRoutine
            }
        }
    }

    private func routineRow(label: String, selected: Bool, action: @escaping () -> Void) -> some View {
        HStack {
            Text(label).foregroundStyle(selected ? .primary : .secondary)
            Spacer()
            if selected {
                Image(systemName: "checkmark")
                    .foregroundStyle(.blue)
                    .font(.system(size: 14, weight: .semibold))
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { action() }
    }
}
