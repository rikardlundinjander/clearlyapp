import SwiftUI
import SwiftData

struct AppProgressView: View {
    @Query private var allStreaks: [Streak]
    @Query private var allCompletions: [TaskCompletion]
    @Query private var allRewards: [Reward]
    @Query(sort: \ChildProfile.sortOrder) private var children: [ChildProfile]

    @AppStorage("activeChildID") private var activeChildID = ""
    @AppStorage("isChildMode")   private var isChildMode   = false

    private var activeChild: ChildProfile? {
        children.first { $0.id.uuidString == activeChildID } ?? children.first
    }
    private var childName: String { activeChild?.name ?? "" }
    private var streak: Streak? { activeChild?.streak ?? allStreaks.first }
    private var completions: [TaskCompletion] {
        guard let c = activeChild else { return allCompletions }
        return allCompletions.filter { $0.childID == c.id }
    }
    private var rewards: [Reward] {
        guard let c = activeChild else { return allRewards }
        return allRewards.filter { $0.child?.id == c.id }
    }

    @Environment(\.appLanguage) private var lang
    private var str: Str { Str(lang: lang) }

    @State private var rewardViewModel = RewardViewModel()
    @State private var showProfile    = false
    @State private var showSettings   = false
    @State private var showLockSheet  = false

    /// Active rewards (streak in progress), capped at 3
    private var activeRewards: [Reward] {
        Array(rewards.filter { $0.status == .active }.prefix(3))
    }

    /// Unlocked rewards waiting for parent
    private var unlockedRewards: [Reward] {
        rewards.filter { $0.status == .unlocked }
    }

    /// Redeemed (most recent first, capped at 3)
    private var redeemedRewards: [Reward] {
        Array(rewards.filter { $0.status == .redeemed }
            .sorted { ($0.redeemedAt ?? .distantPast) > ($1.redeemedAt ?? .distantPast) }
            .prefix(3))
    }

    var body: some View {
        NavigationStack {
          Group {
            if let s = streak {
                List {
                    // MARK: Level hero
                    Section {
                        VStack(alignment: .leading, spacing: 16) {
                            HStack(alignment: .firstTextBaseline, spacing: 0) {
                                Text("\(s.level)")
                                    .font(.system(size: 64, weight: .black))
                                    .foregroundStyle(AppTheme.ink)
                                Text(" \(str.level)")
                                    .font(AppFont.medium(size: 20))
                                    .foregroundStyle(.secondary)

                                Spacer()

                                VStack(alignment: .trailing, spacing: 3) {
                                    Text("\(s.totalXP) XP")
                                        .font(AppFont.bold(size: 15))
                                        .foregroundStyle(AppTheme.ink)
                                    Text("\(s.xpToNextLevel) \(str.toNextLevel)")
                                        .font(AppFont.regular(size: 13))
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.bottom, 6)
                            }

                            // XP progress bar
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(Color(.tertiarySystemFill))
                                        .frame(height: 5)
                                    Capsule()
                                        .fill(AppTheme.ink)
                                        .frame(width: geo.size.width * s.progressToNextLevel, height: 5)
                                        .animation(.spring(response: 0.6, dampingFraction: 0.8), value: s.progressToNextLevel)
                                }
                            }
                            .frame(height: 5)
                        }
                        .padding(.vertical, 10)
                    }

                    // MARK: Streak
                    Section(str.streakSection) {
                        statRow(
                            icon: "flame.fill",
                            color: s.currentStreak > 0 ? .orange : Color(.tertiaryLabel),
                            label: str.currentStreak,
                            value: "\(s.currentStreak)",
                            unit: str.dayUnit(s.currentStreak)
                        )
                        statRow(
                            icon: "star.fill",
                            color: s.longestStreak > 0 ? Color(.systemYellow) : Color(.tertiaryLabel),
                            label: str.bestStreak,
                            value: "\(s.longestStreak)",
                            unit: str.dayUnit(s.longestStreak)
                        )
                        statRow(
                            icon: "shield.fill",
                            color: s.shieldsAvailable > 0 ? Color(.systemBlue) : Color(.tertiaryLabel),
                            label: str.shields,
                            value: "\(s.shieldsAvailable)",
                            unit: nil
                        )
                    }

                    // MARK: Tasks
                    Section(str.tasks) {
                        statRow(
                            icon: "checkmark.circle.fill",
                            color: Color(.systemGreen),
                            label: str.completed,
                            value: "\(completions.count)",
                            unit: str.taskUnit(completions.count)
                        )
                    }

                    // MARK: Rewards
                    if !allRewards.isEmpty {
                        Section(str.rewards) {
                            // Unlocked — waiting for parent
                            ForEach(unlockedRewards) { reward in
                                rewardProgressRow(reward)
                            }
                            // Active — building streak
                            ForEach(activeRewards) { reward in
                                rewardProgressRow(reward)
                            }
                            // Recently redeemed — history + pride
                            ForEach(redeemedRewards) { reward in
                                rewardProgressRow(reward)
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .background(AppTheme.background)
                .navigationTitle(str.progress)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { progressToolbar }
                .toolbarBackground(.automatic, for: .navigationBar)
            } else {
                // Empty state — no streak record yet
                ContentUnavailableView(
                    str.noProgressYet,
                    systemImage: "chart.bar",
                    description: Text(str.noProgressDesc)
                )
                .background(AppTheme.background)
                .navigationTitle(str.progress)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { progressToolbar }
                .toolbarBackground(.automatic, for: .navigationBar)
            }
          }
          .navigationDestination(isPresented: $showSettings) {
              SettingsView()
          }
        }
        .sheet(isPresented: $showProfile) {
            ProfileSheet()
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showLockSheet) {
            LockSheet { showSettings = true }
        }
    }

    @ToolbarContentBuilder
    private var progressToolbar: some ToolbarContent {
        ToolbarItem(placement: .navigationBarLeading) {
            let avatarBg: Color = {
                if let hex = activeChild?.colorHex, !hex.isEmpty { return Color(hex: hex) }
                return AppTheme.cardGreen
            }()
            Button { showProfile = true } label: {
                if let data = activeChild?.avatarImageData,
                   !data.isEmpty,
                   let img = UIImage(data: data) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 36, height: 36)
                        .clipShape(Circle())
                } else {
                    Circle()
                        .fill(avatarBg)
                        .frame(width: 36, height: 36)
                        .overlay {
                            Text(String(childName.prefix(1)).uppercased())
                                .font(.system(size: 17, weight: .bold, design: .rounded))
                                .foregroundStyle(AppTheme.ink)
                        }
                }
            }
            .buttonStyle(.plain)
        }
        ToolbarItem(placement: .navigationBarTrailing) {
            Button {
                if isChildMode { showLockSheet = true } else { showSettings = true }
            } label: {
                PDFIconView(name: "icon_settings", size: 22)
                    .clipShape(Circle())
            }
        }
    }

    // MARK: Reward progress row

    @ViewBuilder
    private func rewardProgressRow(_ reward: Reward) -> some View {
        let streak = rewardViewModel.currentStreak(for: reward, completions: completions)

        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                // Icon
                ZStack {
                    Circle()
                        .fill(rewardIconColor(reward).opacity(0.15))
                        .frame(width: 36, height: 36)
                    Image(systemName: rewardIcon(reward))
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(rewardIconColor(reward))
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(reward.title)
                        .font(AppFont.medium(size: 15))
                        .foregroundStyle(reward.status == .redeemed ? .secondary : .primary)

                    Text(rewardSubtitle(reward, streak: streak))
                        .font(AppFont.regular(size: 12))
                        .foregroundStyle(rewardIconColor(reward))
                }

                Spacer()

                if reward.status == .unlocked {
                    Text(str.showParent)
                        .font(.system(size: 11, weight: .semibold))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.green, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            }

            // Progress bar — only for active rewards
            if reward.status == .active {
                let progress = min(Double(streak) / Double(max(reward.requiredStreak, 1)), 1.0)
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color(.tertiarySystemFill))
                            .frame(height: 5)
                        Capsule()
                            .fill(Color.orange)
                            .frame(width: geo.size.width * progress, height: 5)
                            .animation(.spring(response: 0.5, dampingFraction: 0.8), value: progress)
                    }
                }
                .frame(height: 5)
                .padding(.leading, 46)
            }
        }
        .padding(.vertical, 4)
    }

    private func rewardIcon(_ reward: Reward) -> String {
        switch reward.status {
        case .active:   return "flame.fill"
        case .unlocked: return "gift.fill"
        case .redeemed: return "checkmark.seal.fill"
        }
    }

    private func rewardIconColor(_ reward: Reward) -> Color {
        switch reward.status {
        case .active:   return .orange
        case .unlocked: return .green
        case .redeemed: return Color(.tertiaryLabel)
        }
    }

    private func rewardSubtitle(_ reward: Reward, streak: Int) -> String {
        switch reward.status {
        case .active:
            return "\(streak) \(str.ofWord) \(reward.requiredStreak) \(str.dayUnit(reward.requiredStreak)) · \(reward.targetName)"
        case .unlocked:
            return str.rewardUnlocked
        case .redeemed:
            if let d = reward.redeemedAt {
                let fmt = DateFormatter()
                fmt.dateStyle = .medium
                fmt.timeStyle = .none
                return str.rewardApprovedOn(fmt.string(from: d))
            }
            return str.rewardApproved
        }
    }

    // MARK: Row helper

    private func statRow(
        icon: String,
        color: Color,
        label: String,
        value: String,
        unit: String?
    ) -> some View {
        HStack {
            Label {
                Text(label)
                    .foregroundStyle(.primary)
            } icon: {
                Image(systemName: icon)
                    .foregroundStyle(color)
            }

            Spacer()

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value)
                    .font(AppFont.bold(size: 17))
                    .foregroundStyle(.primary)
                    .monospacedDigit()
                if let unit {
                    Text(unit)
                        .font(AppFont.regular(size: 14))
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}
