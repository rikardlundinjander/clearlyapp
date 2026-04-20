import SwiftUI

// MARK: - Language enum

enum AppLanguage: String, CaseIterable, Identifiable {
    case english = "en"
    case swedish = "sv"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .english: return "English"
        case .swedish: return "Svenska"
        }
    }
}

// MARK: - Environment key

private struct AppLanguageKey: EnvironmentKey {
    static let defaultValue: AppLanguage = .english
}

extension EnvironmentValues {
    var appLanguage: AppLanguage {
        get { self[AppLanguageKey.self] }
        set { self[AppLanguageKey.self] = newValue }
    }
}

// MARK: - String table

/// All localizable UI strings. Instantiate with the current language and access as properties.
/// Example: `let s = Str(lang: lang); Text(s.done)`
struct Str {
    let lang: AppLanguage

    // Helper — picks Swedish or English
    private func t(_ en: String, sv: String) -> String {
        lang == .swedish ? sv : en
    }

    // MARK: Common
    var cancel: String  { t("Cancel", sv: "Avbryt") }
    var done: String    { t("Done",   sv: "Klar") }
    var add: String     { t("Add",    sv: "Lägg till") }
    var none_: String   { t("None",   sv: "Ingen") }   // trailing _ avoids Swift keyword clash

    // MARK: Stack — greeting
    func greeting(_ name: String) -> String { t("Hi, \(name)!",      sv: "Hej, \(name)!") }
    var allDoneTitle: String { t("All done! 🎉",                      sv: "Klart! 🎉") }
    var greatWork: String    { t("Great work today.",                  sv: "Bra jobbat idag.") }
    func tasksLeft(_ n: Int) -> String {
        t("\(n) task\(n == 1 ? "" : "s") left today.",
          sv: "\(n) \(n == 1 ? "uppgift" : "uppgifter") kvar idag.")
    }

    // MARK: Stack — empty state
    var stackClear: String { t("Stack clear ✓",       sv: "Klart ✓") }
    func resumePaused(_ n: Int) -> String {
        t("Resume \(n) paused", sv: "Återuppta \(n) pausade")
    }
    var allDoneEmpty: String { t("All done!",          sv: "Allt klart!") }
    var askParent: String    { t("Ask a parent to add tasks",
                                  sv: "Be en vuxen lägga till uppgifter") }

    // MARK: Card overlay
    var swipeDone:  String { t("DONE",  sv: "KLAR") }
    var swipeLater: String { t("LATER", sv: "SENARE") }

    // MARK: Undo toast
    func undo(_ title: String) -> String { t("Undo — \(title)", sv: "Ångra — \(title)") }

    // MARK: Settings
    var settings: String          { t("Settings",          sv: "Inställningar") }
    var namePlaceholder: String   { t("Name",              sv: "Namn") }
    var childNamePlaceholder: String { t("Child's name",   sv: "Barnets namn") }
    var avatarColor: String       { t("Avatar color",      sv: "Avatarfärg") }
    var photoNote: String         { t("A photo is set. The color is used if the photo is removed.",
                                      sv: "Ett foto är inställt. Färgen används om fotot tas bort.") }
    var routines: String          { t("Routines",          sv: "Rutiner") }
    var addRoutine: String        { t("Add routine",       sv: "Lägg till rutin") }
    var routinesHint: String      { t("Group related tasks — e.g. Morning, Homework, Bedtime.",
                                      sv: "Gruppera relaterade uppgifter — t.ex. Morgon, Läxor, Läggdags.") }
    var tasks: String             { t("Tasks",             sv: "Uppgifter") }
    var addTask: String           { t("Add task",          sv: "Lägg till uppgift") }
    var allTasksInRoutine: String { t("All tasks belong to a routine.",
                                      sv: "Alla uppgifter tillhör en rutin.") }
    var tasksWithoutRoutine: String { t("Tasks without a routine appear here.",
                                        sv: "Uppgifter utan rutin visas här.") }
    var rewards: String           { t("Rewards",           sv: "Belöningar") }
    var addReward: String         { t("Add reward",        sv: "Lägg till belöning") }
    var rewardsHint: String       { t("Create goals tied to a task or routine — the child earns a reward when the streak target is reached.",
                                      sv: "Skapa mål kopplade till en uppgift eller rutin — barnet tjänar en belöning när streak-målet nås.") }
    var insights: String          { t("Insights",          sv: "Insikter") }
    var statistics: String        { t("Statistics",        sv: "Statistik") }
    var language: String          { t("Language",          sv: "Språk") }

    // MARK: Task creation / edit
    var newTask: String               { t("New task",                sv: "Ny uppgift") }
    var taskNamePlaceholder: String   { t("What needs to happen?",   sv: "Vad behöver hända?") }
    var sticker: String               { t("Sticker",                 sv: "Sticker") }
    var routine: String               { t("Routine",                 sv: "Rutin") }
    var newRoutine: String            { t("New routine…",            sv: "Ny rutin…") }
    var editTask: String              { t("Edit task",               sv: "Redigera uppgift") }
    var titlePlaceholder: String      { t("Title",                   sv: "Titel") }

    // MARK: Progress
    var progress: String         { t("Progress",           sv: "Framsteg") }
    var streakSection: String    { t("Streak",             sv: "Streak") }
    var currentStreak: String    { t("Current streak",     sv: "Nuvarande streak") }
    var bestStreak: String       { t("Best streak",        sv: "Bästa streak") }
    var shields: String          { t("Shields",            sv: "Sköldar") }
    var completed: String        { t("Completed",          sv: "Avklarade") }
    func dayUnit(_ n: Int) -> String  { t(n == 1 ? "day"  : "days",  sv: n == 1 ? "dag"      : "dagar") }
    func taskUnit(_ n: Int) -> String { t(n == 1 ? "task" : "tasks", sv: n == 1 ? "uppgift"  : "uppgifter") }
    var toNextLevel: String      { t("to next level",      sv: "till nästa nivå") }
    var level: String            { t("Level",              sv: "Nivå") }
    var noProgressYet: String    { t("No progress yet",    sv: "Inget framsteg ännu") }
    var noProgressDesc: String   { t("Complete your first task to start tracking progress.",
                                     sv: "Klara din första uppgift för att börja spåra framsteg.") }

    // MARK: Summary sheet
    var summaryAllDone: String   { t("All done!",                    sv: "Allt klart!") }
    var summaryPartial: String   { t("Good job!",                    sv: "Bra jobbat!") }
    var summaryNone: String      { t("Keep going!",                  sv: "Det händer!") }
    var summaryNextTime: String  { t("We'll get it next time.",      sv: "Vi tar nya tag nästa gång.") }
    var summaryDone: String      { t("Done",                         sv: "Klar") }
    func summaryCompleted(_ n: Int) -> String {
        t("\(n) \(n == 1 ? "task" : "tasks") completed",
          sv: "\(n) \(n == 1 ? "uppgift" : "uppgifter") avklarad\(n == 1 ? "" : "e")")
    }
    func summarySkipped(_ n: Int) -> String {
        t("\(n) skipped", sv: "\(n) hoppade över")
    }

    // MARK: Common actions
    var save: String          { t("Save",           sv: "Spara") }
    var create: String        { t("Create",         sv: "Skapa") }
    var back: String          { t("Back",           sv: "Tillbaka") }
    var unnamed: String       { t("Unnamed",        sv: "Namnlös") }
    var unnamedRoutine: String { t("Unnamed routine", sv: "Namnlös rutin") }
    var off: String           { t("Off",            sv: "Av") }
    var approve: String       { t("Approve",        sv: "Godkänn") }
    var deleteAction: String  { t("Delete",         sv: "Ta bort") }
    var active: String        { t("Active",         sv: "Aktiv") }

    // MARK: Settings — sections
    var users: String         { t("Users",          sv: "Användare") }
    var profile: String       { t("Profile",        sv: "Profil") }
    var activity: String      { t("Activity",       sv: "Aktivitet") }
    var general: String       { t("General",        sv: "Allmänt") }
    var account: String       { t("Account",        sv: "Konto") }
    var parentAccount: String { t("Parent account", sv: "Föräldrakonto") }

    // MARK: Settings — actions
    var newUser: String          { t("New user",           sv: "Ny användare") }
    var setAsActive: String      { t("Set as active user", sv: "Ange som aktiv användare") }
    var activeUser: String       { t("Active user",        sv: "Aktiv användare") }
    var deleteProfile: String    { t("Delete profile",     sv: "Ta bort profil") }
    var deleteProfileFooter: String { t("Permanently deletes the profile and all associated data.",
                                        sv: "Tar bort profilen och all tillhörande data permanent.") }
    var noRoutinesYet: String    { t("No routines yet.",   sv: "Inga rutiner ännu.") }
    var noFreestandingTasks: String { t("No freestanding tasks yet.", sv: "Inga fristående uppgifter ännu.") }
    var noRewardsYet: String     { t("No rewards yet.",    sv: "Inga belöningar ännu.") }
    var newReward: String        { t("New reward",         sv: "Ny belöning") }
    var editReward: String       { t("Edit reward",        sv: "Redigera belöning") }
    var deleteReward: String     { t("Delete reward",      sv: "Ta bort belöning") }
    var deleteTask: String       { t("Delete task",        sv: "Ta bort uppgift") }

    // MARK: Routine detail / creation
    var activeToggle: String     { t("Active",             sv: "Aktiv") }
    var routineActiveFooter: String { t("Tasks from this routine appear in the stack.",
                                        sv: "Uppgifter från den här rutinen visas i stacken.") }
    var routineInactiveFooter: String { t("Routine is off — tasks won't appear in the stack. Useful for seasonal routines.",
                                          sv: "Rutinen är av — uppgifter visas inte i stacken. Bra för säsongsrutiner.") }
    var routineNamePlaceholder: String { t("Routine name", sv: "Rutinnamn") }
    var details: String          { t("Details",            sv: "Detaljer") }
    var schedule: String         { t("Schedule",           sv: "Schema") }
    var cadence: String          { t("Cadence",            sv: "Frekvens") }
    var setTimeWindow: String    { t("Set time window",    sv: "Ange tidsintervall") }
    var from: String             { t("From",               sv: "Från") }
    var until: String            { t("Until",              sv: "Till") }
    var cardColor: String        { t("Card color",         sv: "Kortfärg") }
    var cardColorFooter: String  { t("Tasks in this routine will use this card color.",
                                      sv: "Uppgifter i den här rutinen använder den här kortfärgen.") }
    var taskOrder: String        { t("Task order",         sv: "Uppgiftsordning") }
    var fixedOrder: String       { t("Fixed order",        sv: "Fast ordning") }
    var fixedOrderOnFooter: String  { t("Tasks must be completed in sequence.",
                                         sv: "Uppgifter måste slutföras i ordning.") }
    var fixedOrderOffFooter: String { t("Tasks can be done in any order.",
                                         sv: "Uppgifter kan göras i valfri ordning.") }
    var addTaskToRoutine: String { t("Add task to routine", sv: "Lägg till uppgift i rutin") }
    var noTasksYet: String       { t("No tasks yet.",       sv: "Inga uppgifter ännu.") }
    var deleteRoutine: String    { t("Delete routine",      sv: "Ta bort rutin") }
    var newRoutineTitle: String  { t("New routine",         sv: "Ny rutin") }

    // MARK: Reward creation / edit
    var rewardNamePlaceholder: String { t("e.g. 30 min extra screen time",
                                           sv: "ex. 30 min extra speltid") }
    var linkedTo: String         { t("Linked to",           sv: "Kopplad till") }
    var noTasksAvailable: String { t("No tasks yet",        sv: "Inga uppgifter ännu") }
    var noRoutinesAvailable: String { t("No routines yet",  sv: "Inga rutiner ännu") }
    var streakGoal: String       { t("Streak goal",         sv: "Streak-mål") }
    func streakGoalFooter(_ name: String) -> String {
        t("Number of days in a row \(name) must be completed.",
          sv: "Antal dagar i rad som \(name) måste klaras.")
    }
    func daysInARow(_ n: Int) -> String {
        t("\(n) \(n == 1 ? "day" : "days") in a row",
          sv: "\(n) \(n == 1 ? "dag" : "dagar") i rad")
    }
    var rewardFallback: String   { t("Reward",              sv: "Belöning") }

    // MARK: Account / PIN
    var enableChildMode: String  { t("Enable child mode",   sv: "Aktivera barnläge") }
    var childModeFooter: String  { t("Child mode hides settings and locks the app to the stack view. Unlock with PIN or Face ID.",
                                      sv: "Barnläge döljer inställningar och låser appen till stackvyn. Lås upp med PIN eller Face ID.") }
    var pinProtection: String    { t("PIN protection",      sv: "PIN-skydd") }
    var configurePIN: String     { t("Set up PIN",          sv: "Konfigurera PIN") }
    var changePIN: String        { t("Change PIN",          sv: "Byt PIN") }
    var useBiometrics: String    { t("Use Face ID / Touch ID", sv: "Använd Face ID / Touch ID") }
    var removePIN: String        { t("Remove PIN",          sv: "Ta bort PIN") }
    var newPINPlaceholder: String   { t("New 4-digit PIN",  sv: "Ny 4-siffrig PIN") }
    var confirmPINPlaceholder: String { t("Confirm PIN",    sv: "Bekräfta PIN") }
    var pinMismatch: String      { t("PINs don't match — try again.", sv: "PIN-koderna stämmer inte — försök igen.") }
    var setPIN: String           { t("Set PIN",             sv: "Ange PIN") }

    // MARK: Lock sheet
    var parentAccess: String     { t("Parent access",       sv: "Föräldraåtkomst") }
    var enterPINPrompt: String   { t("Enter your PIN to unlock settings.",
                                      sv: "Ange din PIN för att låsa upp inställningar.") }
    var incorrectPIN: String     { t("Incorrect PIN",       sv: "Fel PIN") }
    var useFaceID: String        { t("Use Face ID / Touch ID", sv: "Använd Face ID / Touch ID") }
    var biometricReason: String  { t("Unlock FocusStack settings", sv: "Lås upp FocusStack-inställningar") }

    // MARK: Profile sheet
    var best: String             { t("Best",                sv: "Bäst") }

    // MARK: Activity
    var noActivity: String       { t("No activity for the selected filter.",
                                      sv: "Ingen aktivitet för valt filter.") }
    var activityTitle: String    { t("Activity",            sv: "Aktivitet") }
    var allUsers: String         { t("All",                 sv: "Alla") }
    var todayLabel: String       { t("Today",               sv: "Idag") }
    var yesterdayLabel: String   { t("Yesterday",           sv: "Igår") }
    var taskFallback: String     { t("Task",                sv: "Uppgift") }
    var userFallback: String     { t("User",                sv: "Användare") }
    var allTimeSpan: String      { t("All",                 sv: "Allt") }
    func sevenDays() -> String   { t("7 days",              sv: "7 dagar") }
    func thirtyDays() -> String  { t("30 days",             sv: "30 dagar") }

    // MARK: Progress / rewards
    var showParent: String       { t("Show to\na parent",   sv: "Visa för\nen vuxen") }
    var rewardUnlocked: String   { t("Unlocked! Show to a parent 🎉", sv: "Upplåst! Visa för en vuxen 🎉") }
    var rewardApproved: String   { t("Approved",            sv: "Godkänt") }
    func rewardApprovedOn(_ date: String) -> String { t("Approved \(date)", sv: "Tillåt \(date)") }
    var ofWord: String           { t("of",                  sv: "av") }
}
