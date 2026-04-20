import Foundation

actor StatisticsService {
    private let storageKey = "focusstack.task_events"

    func record(event: TaskEvent) {
        var events = load()
        events.append(event)
        save(events)
    }

    func loadEvents() -> [TaskEvent] {
        load()
    }

    private func load() -> [TaskEvent] {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let events = try? JSONDecoder().decode([TaskEvent].self, from: data)
        else { return [] }
        return events
    }

    private func save(_ events: [TaskEvent]) {
        guard let data = try? JSONEncoder().encode(events) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }
}
