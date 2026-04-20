import SwiftUI
import SwiftData

struct ContentView: View {
    @Query private var accounts:    [ParentAccount]
    @Query private var allStreaks:  [Streak]
    @Query(sort: \TaskItem.sortOrder) private var tasks: [TaskItem]
    @Query(sort: \ChildProfile.sortOrder) private var children: [ChildProfile]

    @Environment(\.modelContext) private var modelContext

    @AppStorage("lastResetDate")  private var lastResetDate  = ""
    @AppStorage("appLanguage")    private var storedLang      = "en"
    @AppStorage("activeChildID")  private var activeChildID   = ""
    @AppStorage("isChildMode")    private var isChildMode     = false

    /// Transient account passed from SignInView before it's persisted in @Query
    @State private var pendingAccount: ParentAccount? = nil

    private var appLang: AppLanguage  { AppLanguage(rawValue: storedLang) ?? .english }
    private var str: Str              { Str(lang: appLang) }
    private var account: ParentAccount? { accounts.first ?? pendingAccount }

    private var activeChild: ChildProfile? {
        children.first { $0.id.uuidString == activeChildID } ?? children.first
    }

    var body: some View {
        Group {
            if account == nil {
                // ── No account yet → Sign in
                SignInView { newAccount in
                    pendingAccount = newAccount
                }
            } else if children.isEmpty {
                // ── Account exists but no child → Setup flow
                SetupFlow(account: account!) {
                    pendingAccount = nil
                    dailyReset()
                    ensureStreakForActiveChild()
                }
            } else {
                // ── Fully set up → Main app
                mainTabs
                    .onAppear {
                        dailyReset()
                        ensureStreakForActiveChild()
                    }
            }
        }
        .tint(AppTheme.ink)
        .environment(\.appLanguage, appLang)
    }

    // MARK: - Main tabs

    private var mainTabs: some View {
        TabView {
            StackView()
                .tabItem { Label("Stack", systemImage: "square.stack.fill") }

            AppProgressView()
                .tabItem { Label(str.progress, systemImage: "chart.bar.fill") }
        }
    }

    // MARK: - Helpers

    private func ensureStreakForActiveChild() {
        guard let child = activeChild else { return }
        if child.streak == nil {
            let s = Streak()
            s.child   = child
            child.streak = s
            modelContext.insert(s)
        }
    }

    private func dailyReset() {
        let todayStr = ISO8601DateFormatter().string(from: Calendar.current.startOfDay(for: Date()))
        guard lastResetDate != todayStr else { return }
        lastResetDate = todayStr
        for task in tasks where task.isPaused {
            task.isPaused = false
        }
    }
}
