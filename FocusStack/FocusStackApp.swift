import SwiftUI
import SwiftData

@main
struct FocusStackApp: App {
    @State private var hapticsService = HapticsService()
    @State private var audioService = AudioService()

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([TaskItem.self, Streak.self, Reward.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(hapticsService)
                .environment(audioService)
        }
        .modelContainer(sharedModelContainer)
    }
}
