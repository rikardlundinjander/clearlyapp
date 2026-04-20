import SwiftUI
import LocalAuthentication

/// PIN / biometrics sheet shown when switching from child mode to parent mode.
struct LockSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appLanguage) private var lang
    private var s: Str { Str(lang: lang) }

    @AppStorage("parentPIN")     private var parentPIN     = ""
    @AppStorage("useBiometrics") private var useBiometrics = false
    @AppStorage("isChildMode")   private var isChildMode   = false

    @State private var enteredPIN  = ""
    @State private var pinError    = false
    @State private var shakeOffset: CGFloat = 0

    var onUnlocked: () -> Void

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            VStack(spacing: 12) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(AppTheme.ink)
                Text(s.parentAccess)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                Text(s.enterPINPrompt)
                    .font(.system(size: 16, design: .rounded))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .multilineTextAlignment(.center)
            }

            // PIN dots
            HStack(spacing: 20) {
                ForEach(0..<4, id: \.self) { i in
                    Circle()
                        .fill(i < enteredPIN.count ? AppTheme.ink : AppTheme.ink.opacity(0.15))
                        .frame(width: 16, height: 16)
                }
            }
            .offset(x: shakeOffset)

            if pinError {
                Text(s.incorrectPIN)
                    .font(.system(size: 14, design: .rounded))
                    .foregroundStyle(.red)
            }

            // Numpad
            numPad

            Spacer()

            if useBiometrics {
                Button {
                    authenticateWithBiometrics()
                } label: {
                    Label(s.useFaceID,
                          systemImage: LAContext().biometryType == .faceID ? "faceid" : "touchid")
                        .font(.system(size: 16, design: .rounded))
                        .foregroundStyle(AppTheme.ink)
                }
                .padding(.bottom, 32)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppTheme.background)
        .presentationBackground(AppTheme.background)
        .onAppear {
            if useBiometrics { authenticateWithBiometrics() }
        }
    }

    // MARK: - Numpad

    private var numPad: some View {
        let rows: [[String] ] = [
            ["1","2","3"],
            ["4","5","6"],
            ["7","8","9"],
            ["",  "0", "⌫"]
        ]
        return VStack(spacing: 12) {
            ForEach(rows, id: \.self) { row in
                HStack(spacing: 20) {
                    ForEach(row, id: \.self) { key in
                        if key.isEmpty {
                            Color.clear.frame(width: 72, height: 72)
                        } else {
                            Button {
                                handleKey(key)
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(Color(.secondarySystemGroupedBackground))
                                    Text(key)
                                        .font(.system(size: key == "⌫" ? 20 : 24, weight: .medium, design: .rounded))
                                        .foregroundStyle(AppTheme.ink)
                                }
                                .frame(width: 72, height: 72)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Logic

    private func handleKey(_ key: String) {
        pinError = false
        if key == "⌫" {
            if !enteredPIN.isEmpty { enteredPIN.removeLast() }
        } else if enteredPIN.count < 4 {
            enteredPIN.append(key)
            if enteredPIN.count == 4 { checkPIN() }
        }
    }

    private func checkPIN() {
        if enteredPIN == parentPIN {
            unlock()
        } else {
            pinError = true
            shake()
            enteredPIN = ""
        }
    }

    private func unlock() {
        isChildMode = false
        onUnlocked()
        dismiss()
    }

    private func shake() {
        let steps: [(CGFloat, TimeInterval)] = [(12,0.06),(-10,0.06),(8,0.06),(-5,0.06),(0,0)]
        var delay: TimeInterval = 0
        for (offset, duration) in steps {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                withAnimation(.spring(response: 0.1, dampingFraction: 0.4)) {
                    shakeOffset = offset
                }
            }
            delay += duration
        }
    }

    private func authenticateWithBiometrics() {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else { return }
        context.evaluatePolicy(
            .deviceOwnerAuthenticationWithBiometrics,
            localizedReason: s.biometricReason
        ) { success, _ in
            if success {
                DispatchQueue.main.async { unlock() }
            }
        }
    }
}
