import SwiftUI
import SwiftData

struct RoutineCreationSheet: View {
    var preselectedChild: ChildProfile? = nil

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appLanguage) private var lang
    private var s: Str { Str(lang: lang) }

    @Query(sort: \Routine.sortOrder, order: .reverse) private var allRoutines: [Routine]

    @State private var name = ""
    @State private var cadence: RoutineCadence = .daily
    @State private var hasTimeWindow = false
    @State private var startTime = Calendar.current.date(bySettingHour: 7, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var endTime   = Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var fixedOrder = false
    @State private var colorHex = ""

    /// Called after the routine is inserted so callers can auto-select it
    var onCreate: ((Routine) -> Void)? = nil

    var body: some View {
        NavigationStack {
            List {
                Section {
                    TextField(s.routineNamePlaceholder, text: $name)
                        .font(.system(size: 17))
                        .padding(.vertical, 2)
                }

                Section(s.schedule) {
                    Picker(s.cadence, selection: $cadence) {
                        ForEach(RoutineCadence.allCases, id: \.self) {
                            Text($0.rawValue).tag($0)
                        }
                    }

                    if cadence != .oneTime {
                        Toggle(s.setTimeWindow, isOn: $hasTimeWindow.animation())

                        if hasTimeWindow {
                            DatePicker(s.from,  selection: $startTime, displayedComponents: .hourAndMinute)
                            DatePicker(s.until, selection: $endTime,   displayedComponents: .hourAndMinute)
                        }
                    }
                }

                Section {
                    RoutineColorPicker(selectedHex: $colorHex)
                } header: {
                    Text(s.cardColor)
                } footer: {
                    Text(s.cardColorFooter)
                }

                Section {
                    Toggle(s.fixedOrder, isOn: $fixedOrder)
                } header: {
                    Text(s.taskOrder)
                } footer: {
                    Text(fixedOrder
                         ? s.fixedOrderOnFooter
                         : s.fixedOrderOffFooter)
                }
            }
            .navigationTitle(s.newRoutineTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(s.cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(s.create) { create() }
                        .fontWeight(.semibold)
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(AppTheme.background)
    }

    private func create() {
        let r = Routine(
            name: name.trimmingCharacters(in: .whitespaces),
            cadence: cadence,
            fixedOrder: fixedOrder,
            sortOrder: (allRoutines.first?.sortOrder ?? -1) + 1,
            colorHex: colorHex
        )
        r.hasTimeWindow = cadence != .oneTime && hasTimeWindow
        r.startTime = r.hasTimeWindow ? startTime : nil
        r.endTime   = r.hasTimeWindow ? endTime   : nil
        r.child = preselectedChild
        modelContext.insert(r)
        onCreate?(r)
        dismiss()
    }
}
