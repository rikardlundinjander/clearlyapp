import SwiftUI
import SwiftData

struct StatisticsView: View {
    @Query(sort: \TaskCompletion.completedAt, order: .reverse) private var completions: [TaskCompletion]
    @Query(sort: \ChildProfile.sortOrder) private var children: [ChildProfile]
    @AppStorage("activeChildID") private var activeChildID = ""

    private var activeChild: ChildProfile? {
        children.first { $0.id.uuidString == activeChildID } ?? children.first
    }

    private var childCompletions: [TaskCompletion] {
        guard let c = activeChild else { return completions }
        return completions.filter { $0.childID == c.id }
    }

    private var totalXP: Int { childCompletions.reduce(0) { $0 + $1.xpAwarded } }
    private var todayCount: Int {
        let start = Calendar.current.startOfDay(for: Date())
        return childCompletions.filter { $0.completedAt >= start }.count
    }

    var body: some View {
        List {
            Section("Overview") {
                LabeledContent("Tasks completed", value: "\(childCompletions.count)")
                LabeledContent("Completed today",  value: "\(todayCount)")
                LabeledContent("Total XP earned",  value: "\(totalXP)")
            }
        }
        .navigationTitle("Statistics")
        .navigationBarTitleDisplayMode(.inline)
        .scrollContentBackground(.hidden)
        .background(AppTheme.background)
    }
}
