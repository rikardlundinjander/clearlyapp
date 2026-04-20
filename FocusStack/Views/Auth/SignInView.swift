import SwiftUI
import SwiftData

/// Shown when no ParentAccount exists — first launch or after data wipe.
///
/// NOTE: Sign in with Apple requires a paid Apple Developer account.
/// Using a local account identifier for now; swap in ASAuthorizationAppleIDCredential
/// when a paid account is available.
struct SignInView: View {
    @Environment(\.modelContext) private var modelContext

    var onSignedIn: (ParentAccount) -> Void

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            VStack(spacing: 12) {
                Image(systemName: "square.stack.fill")
                    .font(.system(size: 56, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                Text("FocusStack")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundStyle(AppTheme.ink)
                Text("For kids who get things done.")
                    .font(.system(size: 16, weight: .regular, design: .rounded))
                    .foregroundStyle(AppTheme.inkSecondary)
            }

            Spacer()

            Button {
                createLocalAccount()
            } label: {
                Text("Get started")
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(AppTheme.ink, in: RoundedRectangle(cornerRadius: 14))
            }
            .padding(.horizontal, 40)
            .padding(.bottom, 60)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppTheme.background)
    }

    private func createLocalAccount() {
        let account = ParentAccount(appleUserIdentifier: "local-\(UUID().uuidString)")
        modelContext.insert(account)
        onSignedIn(account)
    }
}
