import SwiftUI
import SwiftData

/// Detail sheet for a single TaskCompletion.
/// Lets the parent restore the task to "not completed" by deleting the completion record.
struct CompletionDetailSheet: View {
    let entry: TaskCompletion
    let child: ChildProfile?

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss)      private var dismiss

    @State private var showConfirm = false

    private var title: String {
        entry.taskTitleSnapshot.isEmpty ? "Uppgift" : entry.taskTitleSnapshot
    }

    var body: some View {
        NavigationStack {
            List {
                // MARK: Info
                Section {
                    if let child {
                        LabeledContent("Användare") {
                            HStack(spacing: 8) {
                                AvatarView(name: child.name, size: 24,
                                           colorHex: child.colorHex,
                                           imageData: child.avatarImageData)
                                Text(child.name).foregroundStyle(.primary)
                            }
                        }
                    }
                    LabeledContent("Uppgift", value: title)
                    LabeledContent("Avklarad") {
                        Text(entry.completedAt, style: .date)
                            .foregroundStyle(.primary)
                        + Text("  ")
                        + Text(entry.completedAt, style: .time)
                            .foregroundStyle(.secondary)
                    }
                    LabeledContent("XP intjänat", value: "+\(entry.xpAwarded) XP")
                }

                // MARK: Actions
                Section {
                    Button(role: .destructive) {
                        showConfirm = true
                    } label: {
                        Label("Återställ till ej avklarad", systemImage: "arrow.uturn.backward")
                    }
                } footer: {
                    Text("Tar bort den här avklaringen. XP justeras inte automatiskt.")
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Stäng") { dismiss() }
                }
            }
            .confirmationDialog(
                "Återställ uppgiften?",
                isPresented: $showConfirm,
                titleVisibility: .visible
            ) {
                Button("Återställ till ej avklarad", role: .destructive) {
                    modelContext.delete(entry)
                    dismiss()
                }
                Button("Avbryt", role: .cancel) {}
            } message: {
                Text("'\(title)' markeras som ej avklarad. XP justeras inte.")
            }
        }
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
        .presentationBackground(AppTheme.background)
    }
}
