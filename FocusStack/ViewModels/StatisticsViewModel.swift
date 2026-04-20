import Foundation
import Observation

struct TaskEvent: Codable {
    let taskID: UUID
    let notificationAt: Date
    let startedAt: Date
    let completedAt: Date
}

@MainActor
@Observable
final class StatisticsViewModel {
    var events: [TaskEvent] = []

    var averageStartResistance: TimeInterval {
        guard !events.isEmpty else { return 0 }
        let total = events.reduce(0.0) { $0 + $1.startedAt.timeIntervalSince($1.notificationAt) }
        return total / Double(events.count)
    }

    // Returns hour (0-23) → completion count
    var hourlyHeatmap: [Int: Int] {
        var map = [Int: Int]()
        for event in events {
            let hour = Calendar.current.component(.hour, from: event.completedAt)
            map[hour, default: 0] += 1
        }
        return map
    }

    var mostProductiveHour: Int? {
        hourlyHeatmap.max(by: { $0.value < $1.value })?.key
    }
}
