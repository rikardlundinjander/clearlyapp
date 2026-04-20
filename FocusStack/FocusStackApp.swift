import SwiftUI
import SwiftData
import UserNotifications

@main
struct FocusStackApp: App {
    @State private var hapticsService = HapticsService()
    @State private var audioService = AudioService()

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            ParentAccount.self,
            ChildProfile.self,
            TaskItem.self,
            Streak.self,
            Reward.self,
            Routine.self,
            TaskCompletion.self
        ])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            // Schema changed — wipe the store and start fresh
            let storeURL = config.url
            try? FileManager.default.removeItem(at: storeURL)
            try? FileManager.default.removeItem(at: storeURL.appendingPathExtension("shm"))
            try? FileManager.default.removeItem(at: storeURL.appendingPathExtension("wal"))
            do {
                return try ModelContainer(for: schema, configurations: [config])
            } catch {
                fatalError("Could not create ModelContainer even after reset: \(error)")
            }
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(hapticsService)
                .environment(audioService)
                .onAppear {
                    UNUserNotificationCenter.current().requestAuthorization(
                        options: [.alert, .sound, .badge]
                    ) { _, _ in }
                }
        }
        .modelContainer(sharedModelContainer)
    }
}
