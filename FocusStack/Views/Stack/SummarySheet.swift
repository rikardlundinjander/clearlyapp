import SwiftUI

struct SummarySheet: View {

    enum CompletionState {
        case allDone      // every task was completed — celebrate
        case partial      // some done, some skipped — encourage
        case noneDone     // nothing done — pep talk
    }

    let state: CompletionState
    let completedCount: Int
    let skippedCount: Int
    let xpEarned: Int
    let onDismiss: () -> Void

    @Environment(\.appLanguage) private var lang
    private var s: Str { Str(lang: lang) }

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()
                stateContent
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                Spacer()
                doneButton
            }
        }
    }

    // MARK: State content

    @ViewBuilder
    private var stateContent: some View {
        switch state {

        case .allDone:
            VStack(spacing: 20) {
                Text("🎉")
                    .font(.system(size: 88))
                Text(s.summaryAllDone)
                    .font(AppFont.black(size: 36))
                    .foregroundStyle(AppTheme.ink)
                if xpEarned > 0 {
                    Text("+\(xpEarned) XP")
                        .font(AppFont.bold(size: 22))
                        .foregroundStyle(AppTheme.ink)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 8)
                        .background(AppTheme.ink.opacity(0.08), in: Capsule())
                }
            }

        case .partial:
            VStack(spacing: 20) {
                Text("👍")
                    .font(.system(size: 88))
                Text(s.summaryPartial)
                    .font(AppFont.black(size: 36))
                    .foregroundStyle(AppTheme.ink)
                VStack(spacing: 6) {
                    if completedCount > 0 {
                        Text(s.summaryCompleted(completedCount))
                            .font(AppFont.medium(size: 17))
                            .foregroundStyle(AppTheme.ink)
                    }
                    if skippedCount > 0 {
                        Text(s.summarySkipped(skippedCount))
                            .font(AppFont.regular(size: 17))
                            .foregroundStyle(AppTheme.inkSecondary)
                    }
                }
                if xpEarned > 0 {
                    Text("+\(xpEarned) XP")
                        .font(AppFont.bold(size: 20))
                        .foregroundStyle(AppTheme.ink)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 8)
                        .background(AppTheme.ink.opacity(0.08), in: Capsule())
                }
            }

        case .noneDone:
            VStack(spacing: 20) {
                Text("💪")
                    .font(.system(size: 88))
                Text(s.summaryNone)
                    .font(AppFont.black(size: 36))
                    .foregroundStyle(AppTheme.ink)
                Text(s.summaryNextTime)
                    .font(AppFont.regular(size: 19))
                    .foregroundStyle(AppTheme.inkSecondary)
            }
        }
    }

    // MARK: Done button

    private var doneButton: some View {
        Button(action: onDismiss) {
            Text(s.summaryDone)
                .font(AppFont.bold(size: 17))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(AppTheme.ink, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 48)
    }
}
