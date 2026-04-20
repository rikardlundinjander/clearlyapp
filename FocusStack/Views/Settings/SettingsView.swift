import SwiftUI
import SwiftData

/// Top-level parent view — accessible via the settings button in StackView.
struct SettingsView: View {
    @Query(sort: \ChildProfile.sortOrder) private var children: [ChildProfile]
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss)      private var dismiss
    @AppStorage("activeChildID") private var activeChildID = ""
    @AppStorage("appLanguage")   private var storedLang: String = "en"

    @Environment(\.appLanguage) private var lang
    private var s: Str { Str(lang: lang) }

    @State private var showAddChild     = false
    @State private var childToDelete:   ChildProfile? = nil

    // Fetch active child from store to compare by identity — avoids .id access on
    // potentially-invalidated @Query results.
    private var activeChildObject: ChildProfile? {
        guard !activeChildID.isEmpty, let uuid = UUID(uuidString: activeChildID) else { return nil }
        var d = FetchDescriptor<ChildProfile>(predicate: #Predicate { $0.id == uuid })
        d.fetchLimit = 1
        return try? modelContext.fetch(d).first
    }

    var body: some View {
        List {

            // MARK: Users
            Section(s.users) {
                // Use persistentModelID as ForEach identifier — safer than .id on
                // potentially-invalidated ChildProfile instances.
                ForEach(children, id: \.persistentModelID) { child in
                    NavigationLink {
                        ChildDetailView(child: child)
                    } label: {
                        ChildRow(child: child, isActive: child === activeChildObject)
                    }
                }
                .onDelete { offsets in
                    if let i = offsets.first { childToDelete = children[i] }
                }

                Button {
                    showAddChild = true
                } label: {
                    Label(s.newUser, systemImage: "plus.circle.fill")
                        .foregroundStyle(.primary)
                }
            }

            // MARK: Activity
            Section(s.activity) {
                NavigationLink {
                    ActivityView()
                } label: {
                    Label("Feed", systemImage: "list.bullet.rectangle")
                }
            }

            // MARK: General
            Section(s.general) {
                ForEach(AppLanguage.allCases) { language in
                    Button {
                        storedLang = language.rawValue
                    } label: {
                        HStack {
                            Text(language.displayName).foregroundStyle(.primary)
                            Spacer()
                            if storedLang == language.rawValue {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(.blue)
                                    .font(.system(size: 14, weight: .semibold))
                            }
                        }
                    }
                }
            }

            // MARK: Account
            Section(s.account) {
                NavigationLink {
                    AccountView()
                } label: {
                    Label(s.parentAccount, systemImage: "person.badge.key.fill")
                }
            }
        }
        .navigationTitle(s.settings)
        .navigationBarTitleDisplayMode(.inline)
        .scrollContentBackground(.hidden)
        .background(AppTheme.background)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .fontWeight(.semibold)
                }
            }
        }
        .sheet(isPresented: $showAddChild) {
            AddChildSheet()
        }
        .confirmationDialog(
            s.deleteProfile,
            isPresented: Binding(get: { childToDelete != nil },
                                 set: { if !$0 { childToDelete = nil } }),
            titleVisibility: .visible
        ) {
            Button(s.deleteAction, role: .destructive) {
                if let child = childToDelete { deleteChild(child) }
                childToDelete = nil
            }
            Button(s.cancel, role: .cancel) { childToDelete = nil }
        }
    }

    private func deleteChild(_ child: ChildProfile) {
        if child === activeChildObject {
            let remaining = children.filter { $0 !== child }
            var d = FetchDescriptor<ChildProfile>(sortBy: [SortDescriptor(\.sortOrder)])
            d.fetchLimit = 1
            activeChildID = remaining.first.map { $0.id.uuidString } ?? ""
        }
        modelContext.delete(child)
    }
}

// MARK: - Child row

private struct ChildRow: View {
    let child: ChildProfile
    let isActive: Bool

    @Environment(\.appLanguage) private var lang
    private var s: Str { Str(lang: lang) }

    var body: some View {
        HStack(spacing: 12) {
            AvatarView(
                name: child.name,
                size: 40,
                colorHex: child.colorHex,
                imageData: child.avatarImageData
            )
            VStack(alignment: .leading, spacing: 2) {
                Text(child.name.isEmpty ? s.unnamed : child.name)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(.primary)
                if isActive {
                    Text(s.active)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Add child sheet

struct AddChildSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss)      private var dismiss
    @Environment(\.appLanguage) private var lang
    private var s: Str { Str(lang: lang) }

    @Query(sort: \ChildProfile.sortOrder) private var existingChildren: [ChildProfile]
    @Query private var accounts: [ParentAccount]

    @AppStorage("activeChildID") private var activeChildID = ""

    @State private var name     = ""
    @State private var colorHex = "43c43f"

    var body: some View {
        NavigationStack {
            Form {
                Section(s.namePlaceholder) {
                    TextField(s.childNamePlaceholder, text: $name)
                }
                Section(s.avatarColor) {
                    AvatarColorPicker(selectedHex: $colorHex)
                        .padding(.vertical, 4)
                }
            }
            .navigationTitle(s.newUser)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(s.cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(s.add) { addChild() }
                        .fontWeight(.semibold)
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func addChild() {
        let child  = ChildProfile(
            name:      name.trimmingCharacters(in: .whitespaces),
            colorHex:  colorHex,
            sortOrder: existingChildren.count
        )
        child.parent = accounts.first
        let streak   = Streak()
        streak.child = child
        child.streak = streak
        modelContext.insert(child)
        modelContext.insert(streak)
        activeChildID = child.id.uuidString
        dismiss()
    }
}
