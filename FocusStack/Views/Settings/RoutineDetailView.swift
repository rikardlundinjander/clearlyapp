import SwiftUI
import SwiftData

struct RoutineDetailView: View {
    @Bindable var routine: Routine
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss)      private var dismiss
    @Environment(\.appLanguage) private var lang
    private var s: Str { Str(lang: lang) }

    @Query(sort: \TaskItem.sortOrder) private var allTasks: [TaskItem]

    @State private var showAddTask = false
    @State private var editingTask: TaskItem? = nil

    private var routineTasks: [TaskItem] {
        allTasks.filter { $0.routine?.id == routine.id }
    }

    var body: some View {
        List {

            // MARK: Active toggle — top of form, always visible
            Section {
                Toggle(s.activeToggle, isOn: $routine.isActive)
            } header: {
                Text("")
            } footer: {
                Text(routine.isActive
                     ? s.routineActiveFooter
                     : s.routineInactiveFooter)
            }

            // MARK: Details
            Section(s.details) {
                TextField(s.routineNamePlaceholder, text: $routine.name)
                    .font(.system(size: 17))
                    .padding(.vertical, 2)
            }

            // MARK: Schedule
            Section(s.schedule) {
                Picker(s.cadence, selection: $routine.cadence) {
                    ForEach(RoutineCadence.allCases, id: \.self) {
                        Text($0.rawValue).tag($0)
                    }
                }

                if routine.cadence != .oneTime {
                    Toggle(s.setTimeWindow, isOn: $routine.hasTimeWindow.animation())

                    if routine.hasTimeWindow {
                        DatePicker(
                            s.from,
                            selection: Binding(
                                get: { routine.startTime ?? defaultTime(hour: 7) },
                                set: { routine.startTime = $0 }
                            ),
                            displayedComponents: .hourAndMinute
                        )
                        DatePicker(
                            s.until,
                            selection: Binding(
                                get: { routine.endTime ?? defaultTime(hour: 9) },
                                set: { routine.endTime = $0 }
                            ),
                            displayedComponents: .hourAndMinute
                        )
                    }
                }
            }

            // MARK: Color
            Section {
                RoutineColorPicker(selectedHex: $routine.colorHex)
            } header: {
                Text(s.cardColor)
            } footer: {
                Text(s.cardColorFooter)
            }

            // MARK: Task order
            Section {
                Toggle(s.fixedOrder, isOn: $routine.fixedOrder)
            } header: {
                Text(s.taskOrder)
            } footer: {
                Text(routine.fixedOrder
                     ? s.fixedOrderOnFooter
                     : s.fixedOrderOffFooter)
            }

            // MARK: Tasks
            Section {
                ForEach(routineTasks) { task in
                    Button { editingTask = task } label: {
                        RoutineTaskRow(task: task)
                    }
                    .buttonStyle(.plain)
                }
                .onDelete { offsets in
                    for i in offsets { routineTasks[i].routine = nil }
                }
                .onMove(perform: moveTasks)

                Button {
                    showAddTask = true
                } label: {
                    Label(s.addTaskToRoutine, systemImage: "plus.circle.fill")
                        .foregroundStyle(.primary)
                }
            } header: {
                HStack { Text(s.tasks); Spacer(); EditButton().font(.footnote) }
            } footer: {
                if routineTasks.isEmpty {
                    Text(s.noTasksYet)
                }
            }

            // MARK: Delete
            Section {
                Button(role: .destructive) {
                    modelContext.delete(routine)
                    dismiss()
                } label: {
                    Label(s.deleteRoutine, systemImage: "trash")
                }
            }
        }
        .navigationTitle(routine.name.isEmpty ? s.unnamed : routine.name)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showAddTask) {
            TaskCreationSheet(preselectedRoutine: routine)
        }
        .sheet(item: $editingTask) { task in
            TaskEditSheet(task: task)
        }
    }

    private func moveTasks(from source: IndexSet, to destination: Int) {
        var tasks = routineTasks
        tasks.move(fromOffsets: source, toOffset: destination)
        for (index, task) in tasks.enumerated() {
            task.sortOrder = index
        }
    }

    private func defaultTime(hour: Int) -> Date {
        Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: Date()) ?? Date()
    }
}

// MARK: Routine color picker

struct RoutineColorPicker: View {
    @Binding var selectedHex: String

    // 5 Figma card colors, one row
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 5)

    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(AppTheme.routinePalette, id: \.self) { hex in
                let isSelected  = selectedHex == hex
                let isWhite     = hex.lowercased() == "ffffff"
                let checkColor  = isWhite ? Color.black : Color.white
                let ringColor   = isSelected ? (isWhite ? Color.black.opacity(0.4) : Color(hex: hex)) : Color.clear

                ZStack {
                    Circle().fill(Color(hex: hex))
                    // Border for white swatch so it's always visible
                    if isWhite {
                        Circle().strokeBorder(Color.black.opacity(0.15), lineWidth: 1)
                    }
                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(checkColor)
                    }
                }
                .frame(width: 40, height: 40)
                .overlay(
                    Circle()
                        .strokeBorder(ringColor, lineWidth: 3)
                        .padding(-4)
                )
                .onTapGesture {
                    selectedHex = isSelected ? "" : hex
                }
            }
        }
        .padding(.vertical, 6)
    }
}

// MARK: Routine task row

private struct RoutineTaskRow: View {
    let task: TaskItem
    var body: some View {
        HStack(spacing: 12) {
            if !task.sticker.isEmpty {
                StickerView(stickerID: task.sticker, size: 32)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            } else if !task.emoji.isEmpty {
                Text(task.emoji)
                    .font(.title3)
                    .frame(width: 32, height: 32)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            }
            Text(task.title)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(.primary)
            Spacer()
        }
        .padding(.vertical, 2)
    }
}
