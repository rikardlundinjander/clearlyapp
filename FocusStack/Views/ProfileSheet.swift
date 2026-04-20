import SwiftUI
import SwiftData

struct ProfileSheet: View {
    @Query private var streaks: [Streak]
    @AppStorage("childName") private var childName = "there"
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appLanguage) private var lang
    private var s: Str { Str(lang: lang) }

    private var streak: Streak? { streaks.first }

    @Query(sort: \ChildProfile.sortOrder) private var children: [ChildProfile]
    @AppStorage("activeChildID") private var activeChildID = ""
    private var activeChild: ChildProfile? {
        children.first { $0.id.uuidString == activeChildID } ?? children.first
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 20) {
                AvatarView(
                    name:      activeChild?.name ?? childName,
                    size:      72,
                    colorHex:  activeChild?.colorHex  ?? "",
                    imageData: activeChild?.avatarImageData
                )

                VStack(spacing: 6) {
                    Text(childName)
                        .font(.system(size: 24, weight: .bold))
                    if let streak = streak {
                        Text("Level \(streak.level) · \(streak.totalXP) XP")
                            .font(.system(size: 15))
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(.top, 32)
            .padding(.bottom, 28)

            if let streak = streak {
                HStack(spacing: 0) {
                    statCell(value: "\(streak.currentStreak)",    label: "Streak",    icon: "flame.fill",  iconColor: Color(hex: "FBBF24"))
                    Divider().frame(height: 44)
                    statCell(value: "\(streak.longestStreak)",    label: s.best,      icon: "star.fill",   iconColor: Color(hex: "A78BFA"))
                    Divider().frame(height: 44)
                    statCell(value: "\(streak.shieldsAvailable)", label: s.shields,   icon: "shield.fill", iconColor: Color(hex: "60A5FA"))
                }
                .padding(.horizontal, 24)
            }

            Spacer()
        }
        .frame(maxWidth: .infinity)
        .background(AppTheme.background)
        .presentationBackground(AppTheme.background)
    }

    private func statCell(value: String, label: String, icon: String, iconColor: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .foregroundStyle(iconColor)
                .font(.system(size: 18))
            Text(value)
                .font(.system(size: 22, weight: .bold))
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
    }
}
