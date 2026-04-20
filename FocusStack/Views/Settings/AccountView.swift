import SwiftUI
import SwiftData

/// Parent account management — PIN, child mode, biometrics.
struct AccountView: View {
    @AppStorage("parentPIN")     private var parentPIN     = ""
    @AppStorage("useBiometrics") private var useBiometrics = false
    @AppStorage("isChildMode")   private var isChildMode   = false

    @Environment(\.appLanguage) private var lang
    private var s: Str { Str(lang: lang) }

    @State private var showPINSetup  = false
    @State private var showLockSheet = false

    var body: some View {
        List {
            // MARK: Child mode
            Section {
                Button {
                    if parentPIN.isEmpty {
                        showPINSetup = true
                    } else {
                        isChildMode = true
                    }
                } label: {
                    Label(s.enableChildMode, systemImage: "lock.fill")
                        .foregroundStyle(.primary)
                }
            } footer: {
                Text(s.childModeFooter)
            }

            // MARK: PIN
            Section(s.pinProtection) {
                if parentPIN.isEmpty {
                    Button { showPINSetup = true } label: {
                        Label(s.configurePIN, systemImage: "key.fill")
                            .foregroundStyle(.primary)
                    }
                } else {
                    Button { showPINSetup = true } label: {
                        Label(s.changePIN, systemImage: "key.fill")
                            .foregroundStyle(.primary)
                    }
                    Toggle(s.useBiometrics, isOn: $useBiometrics)
                    Button(role: .destructive) {
                        parentPIN = ""
                        useBiometrics = false
                    } label: {
                        Label(s.removePIN, systemImage: "trash")
                    }
                }
            }
        }
        .navigationTitle(s.parentAccount)
        .navigationBarTitleDisplayMode(.inline)
        .scrollContentBackground(.hidden)
        .background(AppTheme.background)
        .sheet(isPresented: $showPINSetup) { PINSetupSheet() }
    }
}

// MARK: - PIN setup sheet

struct PINSetupSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appLanguage) private var lang
    private var s: Str { Str(lang: lang) }

    @AppStorage("parentPIN") private var parentPIN = ""

    @State private var pin        = ""
    @State private var confirmPin = ""
    @State private var error      = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    SecureField(s.newPINPlaceholder, text: $pin)
                        .keyboardType(.numberPad)
                    SecureField(s.confirmPINPlaceholder, text: $confirmPin)
                        .keyboardType(.numberPad)
                } footer: {
                    if error {
                        Text(s.pinMismatch)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle(s.setPIN)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(s.cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(s.save) { save() }
                        .fontWeight(.semibold)
                        .disabled(pin.count != 4 || confirmPin.count != 4)
                }
            }
        }
        .presentationBackground(AppTheme.background)
    }

    private func save() {
        if pin == confirmPin {
            parentPIN = pin
            dismiss()
        } else {
            error = true
            pin = ""
            confirmPin = ""
        }
    }
}
