import SwiftUI
import SwiftData

// MARK: - Time span

enum ActivityTimeSpan: String, CaseIterable, Identifiable {
    case today  = "today"
    case week   = "week"
    case month  = "month"
    case all    = "all"

    var id: String { rawValue }

    var startDate: Date? {
        let cal = Calendar.current
        switch self {
        case .today: return cal.startOfDay(for: Date())
        case .week:  return cal.date(byAdding: .day, value: -7,  to: Date())
        case .month: return cal.date(byAdding: .day, value: -30, to: Date())
        case .all:   return nil
        }
    }
}

// MARK: - ActivityView

struct ActivityView: View {
    @Query(sort: \TaskCompletion.completedAt, order: .reverse) private var completions: [TaskCompletion]
    @Query(sort: \ChildProfile.sortOrder) private var children: [ChildProfile]

    @Environment(\.appLanguage) private var lang
    private var s: Str { Str(lang: lang) }

    /// Persisted filter state
    @AppStorage("activityFilterChildID") private var filterChildIDStr = ""
    @AppStorage("activityFilterSpan")    private var filterSpanStr    = ActivityTimeSpan.all.rawValue


    private var filterChildID: UUID? { UUID(uuidString: filterChildIDStr) }
    private var filterSpan: ActivityTimeSpan { ActivityTimeSpan(rawValue: filterSpanStr) ?? .all }

    private var filtered: [TaskCompletion] {
        completions.filter { entry in
            // Child filter
            if let id = filterChildID, entry.childID != id { return false }
            // Time span filter
            if let start = filterSpan.startDate, entry.completedAt < start { return false }
            return true
        }
    }

    private var grouped: [(Date, [TaskCompletion])] {
        let cal = Calendar.current
        var dict: [Date: [TaskCompletion]] = [:]
        for c in filtered {
            let day = cal.startOfDay(for: c.completedAt)
            dict[day, default: []].append(c)
        }
        return dict.keys.sorted(by: >).map { ($0, dict[$0]!) }
    }

    var body: some View {
        VStack(spacing: 0) {
            filterBar

            if grouped.isEmpty {
                Spacer()
                Text(s.noActivity)
                    .font(.system(size: 16, design: .rounded))
                    .foregroundStyle(.secondary)
                Spacer()
            } else {
                List {
                    ForEach(grouped, id: \.0) { (day, entries) in
                        Section {
                            ForEach(entries) { entry in
                                completionRow(entry)
                            }
                        } header: {
                            Text(dayLabel(day))
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
            }
        }
        .background(AppTheme.background)
        .navigationTitle(s.activityTitle)
        .navigationBarTitleDisplayMode(.large)
    }

    // MARK: - Filter bar

    private var filterBar: some View {
        VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    // Child chips
                    if children.count > 1 {
                        childChip(label: s.allUsers, id: nil)
                        ForEach(children) { child in
                            childChip(label: child.name.isEmpty ? s.userFallback : child.name,
                                      id: child.id)
                        }
                        Divider().frame(height: 20).padding(.horizontal, 2)
                    }

                    // Time span chips
                    ForEach(ActivityTimeSpan.allCases) { span in
                        spanChip(span)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            Divider()
        }
    }

    @ViewBuilder
    private func childChip(label: String, id: UUID?) -> some View {
        let selected = filterChildID == id
        Button {
            filterChildIDStr = id?.uuidString ?? ""
        } label: {
            Text(label)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(selected ? .white : AppTheme.ink)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(selected ? AppTheme.ink : Color(.secondarySystemGroupedBackground),
                            in: Capsule())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func spanChip(_ span: ActivityTimeSpan) -> some View {
        let selected = filterSpan == span
        Button {
            filterSpanStr = span.rawValue
        } label: {
            Text(spanLabel(span))
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(selected ? .white : AppTheme.ink)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(selected ? AppTheme.ink : Color(.secondarySystemGroupedBackground),
                            in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private func spanLabel(_ span: ActivityTimeSpan) -> String {
        switch span {
        case .today: return s.todayLabel
        case .week:  return s.sevenDays()
        case .month: return s.thirtyDays()
        case .all:   return s.allTimeSpan
        }
    }

    // MARK: - Row

    @ViewBuilder
    private func completionRow(_ entry: TaskCompletion) -> some View {
        HStack(spacing: 12) {
            if let child = children.first(where: { $0.id == entry.childID }) {
                AvatarView(name: child.name, size: 36,
                           colorHex: child.colorHex, imageData: child.avatarImageData)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.taskTitleSnapshot.isEmpty ? s.taskFallback : entry.taskTitleSnapshot)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.primary)
                Text(entry.completedAt, style: .time)
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text("+\(entry.xpAwarded) XP")
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(AppTheme.inkSecondary)
        }
        .padding(.vertical, 4)
    }

    // MARK: - Helpers

    private func dayLabel(_ date: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(date)     { return s.todayLabel }
        if cal.isDateInYesterday(date) { return s.yesterdayLabel }
        let fmt = DateFormatter()
        fmt.dateStyle = .medium
        fmt.timeStyle = .none
        return fmt.string(from: date)
    }
}
