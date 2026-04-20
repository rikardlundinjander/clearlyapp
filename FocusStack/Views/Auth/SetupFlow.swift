import SwiftUI
import SwiftData

/// Multi-step onboarding flow for a new parent account.
/// Steps: 1) Child name  2) Avatar color  3) Device mode  4) PIN setup
struct SetupFlow: View {
    let account: ParentAccount

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ChildProfile.sortOrder) private var existingChildren: [ChildProfile]

    @AppStorage("activeChildID") private var activeChildID = ""
    @AppStorage("isChildMode")   private var isChildMode   = false
    @AppStorage("parentPIN")     private var parentPIN     = ""

    @State private var step: Int      = 1
    @State private var childName      = ""
    @State private var colorHex       = "43c43f"
    @State private var wantChildMode  = true
    @State private var pin            = ""
    @State private var confirmPin     = ""
    @State private var pinError       = false

    var onComplete: () -> Void

    private let totalSteps = 4

    // Fallback name when the user skips naming
    private var defaultName: String {
        "User \(existingChildren.count + 1)"
    }

    var body: some View {
        NavigationStack {
            Group {
                switch step {
                case 1: nameStep
                case 2: colorStep
                case 3: modeStep
                case 4: pinStep
                default: EmptyView()
                }
            }
            .navigationBarBackButtonHidden(true)
            .toolbar {
                // Back button — visible from step 2 onwards
                if step > 1 {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button {
                            step -= 1
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "chevron.left")
                                    .font(.system(size: 16, weight: .semibold))
                                Text("Back")
                                    .font(.system(size: 16, design: .rounded))
                            }
                            .foregroundStyle(AppTheme.ink)
                        }
                    }
                }

                // Step dots
                ToolbarItem(placement: .principal) {
                    HStack(spacing: 6) {
                        ForEach(1...totalSteps, id: \.self) { i in
                            Circle()
                                .fill(i <= step ? AppTheme.ink : AppTheme.ink.opacity(0.2))
                                .frame(width: 6, height: 6)
                        }
                    }
                }
            }
        }
        .background(AppTheme.background)
    }

    // MARK: Step 1 — Child name

    private var nameStep: some View {
        VStack(spacing: 32) {
            Spacer()
            VStack(spacing: 12) {
                Text("What's your child's name?")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                Text("Used to personalise the experience.")
                    .font(.system(size: 16, design: .rounded))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .multilineTextAlignment(.center)
            }
            TextField("Name", text: $childName)
                .font(.system(size: 22, design: .rounded))
                .multilineTextAlignment(.center)
                .padding()
                .background(Color(.secondarySystemGroupedBackground),
                            in: RoundedRectangle(cornerRadius: 14))
                .padding(.horizontal, 40)
            Spacer()
            VStack(spacing: 12) {
                nextButton(label: "Next", enabled: !childName.trimmingCharacters(in: .whitespaces).isEmpty) {
                    step = 2
                }
                Button("Skip") {
                    childName = ""
                    step = 2
                }
                .font(.system(size: 15, design: .rounded))
                .foregroundStyle(AppTheme.inkSecondary)
            }
        }
        .padding(.bottom, 40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppTheme.background)
    }

    // MARK: Step 2 — Avatar color

    private var colorStep: some View {
        let displayName = childName.trimmingCharacters(in: .whitespaces)
        let title = displayName.isEmpty ? "Pick a colour" : "Pick a colour for \(displayName)"
        let avatarName = displayName.isEmpty ? defaultName : displayName

        return VStack(spacing: 32) {
            Spacer()
            VStack(spacing: 16) {
                AvatarView(name: avatarName, size: 80, colorHex: colorHex)
                Text(title)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
            }
            let cols = Array(repeating: GridItem(.flexible(), spacing: 16), count: 4)
            LazyVGrid(columns: cols, spacing: 16) {
                ForEach(AppTheme.avatarPalette, id: \.self) { hex in
                    let selected = colorHex == hex
                    ZStack {
                        Circle().fill(Color(hex: hex))
                        if selected {
                            Image(systemName: "checkmark")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white)
                        }
                    }
                    .frame(width: 52, height: 52)
                    .overlay(Circle()
                        .strokeBorder(selected ? Color(hex: hex) : .clear, lineWidth: 3)
                        .padding(-4))
                    .onTapGesture { colorHex = hex }
                }
            }
            .padding(.horizontal, 60)
            Spacer()
            nextButton(label: "Next", enabled: true) { step = 3 }
        }
        .padding(.bottom, 40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppTheme.background)
    }

    // MARK: Step 3 — Device mode

    private var modeStep: some View {
        VStack(spacing: 24) {
            Spacer()
            VStack(spacing: 12) {
                Text("How will this device be used?")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                Text("You can change this later in Settings.")
                    .font(.system(size: 16, design: .rounded))
                    .foregroundStyle(AppTheme.inkSecondary)
            }

            VStack(spacing: 12) {
                modeCard(
                    title: "Child's device",
                    subtitle: "Starts directly in child mode. Settings are PIN-protected.",
                    icon: "person.fill",
                    selected: wantChildMode
                ) { wantChildMode = true }

                modeCard(
                    title: "Shared / parent device",
                    subtitle: "Full access to settings. Set a PIN so the child can't reach them.",
                    icon: "person.2.fill",
                    selected: !wantChildMode
                ) { wantChildMode = false }
            }
            .padding(.horizontal, 24)

            Spacer()
            nextButton(label: "Next", enabled: true) { step = 4 }
        }
        .padding(.bottom, 40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppTheme.background)
    }

    // MARK: Step 4 — PIN setup

    private var pinStep: some View {
        let finishLabel = wantChildMode ? "Activate child mode" : "Done"

        return VStack(spacing: 32) {
            Spacer()
            VStack(spacing: 12) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(AppTheme.ink)
                Text("Set a parent PIN")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                Text("Protects settings from child access.")
                    .font(.system(size: 16, design: .rounded))
                    .foregroundStyle(AppTheme.inkSecondary)
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: 16) {
                SecureField("4-digit PIN", text: $pin)
                    .keyboardType(.numberPad)
                    .font(.system(size: 22, design: .rounded))
                    .multilineTextAlignment(.center)
                    .padding()
                    .background(Color(.secondarySystemGroupedBackground),
                                in: RoundedRectangle(cornerRadius: 14))
                SecureField("Confirm PIN", text: $confirmPin)
                    .keyboardType(.numberPad)
                    .font(.system(size: 22, design: .rounded))
                    .multilineTextAlignment(.center)
                    .padding()
                    .background(Color(.secondarySystemGroupedBackground),
                                in: RoundedRectangle(cornerRadius: 14))
                if pinError {
                    Text("PINs don't match — try again.")
                        .font(.system(size: 14, design: .rounded))
                        .foregroundStyle(.red)
                }
            }
            .padding(.horizontal, 40)

            Spacer()
            nextButton(label: finishLabel,
                       enabled: pin.count == 4 && confirmPin.count == 4) {
                if pin == confirmPin {
                    parentPIN = pin
                    finish(childMode: wantChildMode)
                } else {
                    pinError = true
                    pin = ""
                    confirmPin = ""
                }
            }
        }
        .padding(.bottom, 40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppTheme.background)
    }

    // MARK: Helpers

    private func finish(childMode: Bool) {
        let name = childName.trimmingCharacters(in: .whitespaces)
        let child = ChildProfile(
            name: name.isEmpty ? defaultName : name,
            colorHex: colorHex,
            sortOrder: existingChildren.count
        )
        child.parent = account
        let streak   = Streak()
        streak.child = child
        child.streak = streak
        modelContext.insert(child)
        modelContext.insert(streak)
        activeChildID = child.id.uuidString
        isChildMode   = childMode
        onComplete()
    }

    @ViewBuilder
    private func nextButton(label: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 17, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(enabled ? AppTheme.ink : AppTheme.ink.opacity(0.3),
                            in: RoundedRectangle(cornerRadius: 14))
        }
        .disabled(!enabled)
        .padding(.horizontal, 40)
    }

    @ViewBuilder
    private func modeCard(
        title: String, subtitle: String, icon: String,
        selected: Bool, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.system(size: 22))
                    .foregroundStyle(selected ? .white : AppTheme.ink)
                    .frame(width: 44)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(selected ? .white : AppTheme.ink)
                    Text(subtitle)
                        .font(.system(size: 13, design: .rounded))
                        .foregroundStyle(selected ? .white.opacity(0.8) : AppTheme.inkSecondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                if selected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                }
            }
            .padding(16)
            .background(selected ? AppTheme.ink : Color(.secondarySystemGroupedBackground),
                        in: RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }
}
