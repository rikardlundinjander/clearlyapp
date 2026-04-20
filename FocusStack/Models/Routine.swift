import Foundation
import SwiftData

/// Cadence options for a routine
enum RoutineCadence: String, Codable, CaseIterable {
    case daily      = "Daily"
    case weekdays   = "Weekdays"
    case weekends   = "Weekends"
    case oneTime    = "One-time"
}

@Model
final class Routine {
    var id: UUID
    var name: String
    var emoji: String
    var cadence: RoutineCadence
    var fixedOrder: Bool        // tasks must be done in sequence
    var hasTimeWindow: Bool     // whether start/end times are set
    var startTime: Date?        // only time-of-day component is used
    var endTime: Date?
    var isActive: Bool          // for one-time routines: toggled off when done
    var sortOrder: Int
    /// Hex string from RoutineColorPalette, e.g. "FF6B6B". Empty = use default card color.
    var colorHex: String

    /// The child profile this routine belongs to. Nullified when ChildProfile is deleted.
    var child: ChildProfile?

    /// Inverse relationship — tasks that belong to this routine
    @Relationship(deleteRule: .nullify, inverse: \TaskItem.routine)
    var tasks: [TaskItem] = []

    init(
        name: String,
        emoji: String = "",
        cadence: RoutineCadence = .daily,
        fixedOrder: Bool = false,
        sortOrder: Int = 0,
        colorHex: String = ""
    ) {
        self.id = UUID()
        self.name = name
        self.emoji = emoji
        self.cadence = cadence
        self.fixedOrder = fixedOrder
        self.hasTimeWindow = false
        self.startTime = nil
        self.endTime = nil
        self.isActive = true
        self.sortOrder = sortOrder
        self.colorHex = colorHex
    }
}
