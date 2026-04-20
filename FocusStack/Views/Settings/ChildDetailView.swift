import SwiftUI
import SwiftData
import PhotosUI

/// Per-child settings: profile, routines, tasks, rewards.
struct ChildDetailView: View {
    @Bindable var child: ChildProfile

    @Query(sort: \Routine.sortOrder)  private var allRoutines: [Routine]
    @Query(sort: \TaskItem.sortOrder) private var allTasks: [TaskItem]
    @Query private var allRewards: [Reward]
    @Query private var allCompletions: [TaskCompletion]

    @Environment(\.modelContext) private var modelContext
    @Environment(\.appLanguage) private var lang
    private var s: Str { Str(lang: lang) }

    @AppStorage("activeChildID") private var activeChildID = ""

    private var routines: [Routine]         { allRoutines.filter { $0.child?.id == child.id } }
    private var tasks: [TaskItem]           { allTasks.filter { $0.child?.id == child.id } }
    private var rewards: [Reward]           { allRewards.filter { $0.child?.id == child.id } }
    private var completions: [TaskCompletion] { allCompletions.filter { $0.childID == child.id } }
    private var unassignedTasks: [TaskItem] { tasks.filter { $0.routine == nil } }

    @State private var showAddRoutine = false
    @State private var showAddTask    = false
    @State private var showAddReward  = false

    // Avatar photo
    @State private var showAvatarOptions = false
    @State private var showCamera        = false
    @State private var showPhotoPicker   = false
    @State private var pickedPhoto: PhotosPickerItem? = nil

    @State private var rewardViewModel = RewardViewModel()

    private var isActive: Bool { child.id.uuidString == activeChildID }
    private var hasPhoto: Bool { !(child.avatarImageData?.isEmpty ?? true) }

    var body: some View {
        List {
            profileSection
            routinesSection
            tasksSection
            rewardsSection
            dangerSection
        }
        .navigationTitle(child.name.isEmpty ? s.unnamed : child.name)
        .navigationBarTitleDisplayMode(.inline)
        .scrollContentBackground(.hidden)
        .background(AppTheme.background)
        .sheet(isPresented: $showAddRoutine) { RoutineCreationSheet(preselectedChild: child) }
        .sheet(isPresented: $showAddTask)    { TaskCreationSheet(preselectedChild: child) }
        .sheet(isPresented: $showAddReward)  { RewardCreationSheet(preselectedChild: child) }
        .confirmationDialog("Profilbild", isPresented: $showAvatarOptions, titleVisibility: .visible) {
            if UIImagePickerController.isSourceTypeAvailable(.camera) {
                Button("Ta foto") { showCamera = true }
            }
            Button("Välj från bibliotek") { showPhotoPicker = true }
            if hasPhoto {
                Button("Ta bort foto", role: .destructive) { child.avatarImageData = nil }
            }
            Button(s.cancel, role: .cancel) {}
        }
        .photosPicker(isPresented: $showPhotoPicker, selection: $pickedPhoto, matching: .images)
        .onChange(of: pickedPhoto) { _, item in
            Task {
                guard let item,
                      let data = try? await item.loadTransferable(type: Data.self),
                      let img  = UIImage(data: data) else { return }
                saveImage(img)
                pickedPhoto = nil
            }
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPickerView { img in saveImage(img) }
        }
    }

    // MARK: - Sections

    @ViewBuilder private var profileSection: some View {
        Section(s.profile) {
            // Avatar + name
            HStack(spacing: 16) {
                Button { showAvatarOptions = true } label: {
                    AvatarView(
                        name:      child.name,
                        size:      52,
                        colorHex:  child.colorHex,
                        imageData: child.avatarImageData
                    )
                    .overlay(alignment: .bottomTrailing) {
                        Image(systemName: "camera.fill")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 18, height: 18)
                            .background(.black.opacity(0.55), in: Circle())
                            .offset(x: 2, y: 2)
                    }
                }
                .buttonStyle(.plain)

                VStack(alignment: .leading, spacing: 2) {
                    Text(s.namePlaceholder)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    TextField(s.childNamePlaceholder, text: $child.name)
                        .font(.system(size: 17, weight: .medium))
                }
            }
            .padding(.vertical, 4)

            // Color picker
            VStack(alignment: .leading, spacing: 10) {
                Text(s.avatarColor)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                AvatarColorPicker(selectedHex: $child.colorHex)
            }
            .padding(.vertical, 6)

            // Set as active
            if !isActive {
                Button {
                    activeChildID = child.id.uuidString
                } label: {
                    Label(s.setAsActive, systemImage: "checkmark.circle")
                        .foregroundStyle(.primary)
                }
            } else {
                Label(s.activeUser, systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.secondary)
                    .font(.system(size: 15))
            }
        }
    }

    @ViewBuilder private var routinesSection: some View {
        Section {
            ForEach(routines) { routine in
                NavigationLink {
                    RoutineDetailView(routine: routine)
                } label: {
                    ChildRoutineRow(routine: routine, s: s)
                }
            }
            .onDelete(perform: deleteRoutines)
            .onMove(perform: moveRoutines)

            Button { showAddRoutine = true } label: {
                Label(s.newRoutineTitle, systemImage: "plus.circle.fill").foregroundStyle(.primary)
            }
        } header: {
            HStack { Text(s.routines); Spacer(); EditButton().font(.footnote) }
        } footer: {
            if routines.isEmpty { Text(s.noRoutinesYet) }
        }
    }

    @ViewBuilder private var tasksSection: some View {
        Section {
            ForEach(unassignedTasks) { task in
                NavigationLink {
                    TaskDetailView(task: task)
                } label: {
                    ChildTaskRow(task: task)
                }
            }
            .onDelete(perform: deleteTasks)
            .onMove(perform: moveTasks)

            Button { showAddTask = true } label: {
                Label(s.newTask, systemImage: "plus.circle.fill").foregroundStyle(.primary)
            }
        } header: {
            HStack { Text(s.tasks); Spacer(); EditButton().font(.footnote) }
        } footer: {
            if unassignedTasks.isEmpty && !tasks.isEmpty {
                Text(s.allTasksInRoutine)
            } else if unassignedTasks.isEmpty {
                Text(s.noFreestandingTasks)
            }
        }
    }

    @ViewBuilder private var rewardsSection: some View {
        Section {
            ForEach(rewards) { reward in
                NavigationLink {
                    RewardEditView(reward: reward)
                } label: {
                    ChildRewardRow(
                        reward: reward,
                        streak: rewardViewModel.currentStreak(for: reward, completions: completions),
                        s: s
                    ) {
                        rewardViewModel.redeemAndReset(reward)
                    }
                }
            }
            .onDelete(perform: deleteRewards)

            Button { showAddReward = true } label: {
                Label(s.newReward, systemImage: "plus.circle.fill").foregroundStyle(.primary)
            }
        } header: {
            HStack { Text(s.rewards); Spacer(); EditButton().font(.footnote) }
        } footer: {
            if rewards.isEmpty { Text(s.noRewardsYet) }
        }
    }

    @ViewBuilder private var dangerSection: some View {
        Section {
            Button(role: .destructive) {
                deleteChild()
            } label: {
                Label(s.deleteProfile, systemImage: "trash")
            }
        } footer: {
            Text(s.deleteProfileFooter)
        }
    }

    // MARK: - Helpers

    private func saveImage(_ image: UIImage) {
        let maxPx: CGFloat = 400
        let sz    = image.size
        let scale = min(maxPx / sz.width, maxPx / sz.height, 1)
        let size  = CGSize(width: sz.width * scale, height: sz.height * scale)
        let r     = UIGraphicsImageRenderer(size: size)
        let img   = r.image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
        child.avatarImageData = img.jpegData(compressionQuality: 0.8)
    }

    private func deleteChild() {
        if child.id.uuidString == activeChildID {
            // handled by cascade — just clear AppStorage
            activeChildID = ""
        }
        modelContext.delete(child)
    }

    private func deleteRoutines(at offsets: IndexSet) {
        for i in offsets { modelContext.delete(routines[i]) }
    }

    private func moveRoutines(from source: IndexSet, to destination: Int) {
        var arr = routines
        arr.move(fromOffsets: source, toOffset: destination)
        for (i, r) in arr.enumerated() { r.sortOrder = i }
    }

    private func deleteTasks(at offsets: IndexSet) {
        let arr = unassignedTasks
        for i in offsets { modelContext.delete(arr[i]) }
    }

    private func deleteRewards(at offsets: IndexSet) {
        for i in offsets { modelContext.delete(rewards[i]) }
    }

    private func moveTasks(from source: IndexSet, to destination: Int) {
        var arr = unassignedTasks
        arr.move(fromOffsets: source, toOffset: destination)
        for (i, t) in arr.enumerated() { t.sortOrder = i }
    }
}

// MARK: - Row helpers

private struct ChildRoutineRow: View {
    let routine: Routine
    let s: Str
    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(routine.name.isEmpty ? s.unnamedRoutine : routine.name)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(routine.name.isEmpty ? .secondary : .primary)
                HStack(spacing: 4) {
                    if !routine.isActive {
                        Text(s.off).foregroundStyle(.secondary)
                    } else {
                        Text(routine.cadence.rawValue)
                    }
                }
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
            }
            Spacer()
            if !routine.colorHex.isEmpty {
                Circle().fill(Color(hex: routine.colorHex)).frame(width: 12, height: 12)
            }
        }
        .padding(.vertical, 2)
    }
}

private struct ChildTaskRow: View {
    let task: TaskItem
    var body: some View {
        HStack(spacing: 12) {
            if !task.sticker.isEmpty {
                StickerView(stickerID: task.sticker, size: 32)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            } else if !task.emoji.isEmpty {
                Text(task.emoji)
                    .font(.title3)
                    .frame(width: 32, height: 32)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(task.title)
                    .font(.system(size: 16, weight: .medium))
                if let r = task.routine {
                    Text(r.name).font(.system(size: 13)).foregroundStyle(.secondary)
                }
            }
            Spacer()
        }
        .padding(.vertical, 2)
    }
}

private struct ChildRewardRow: View {
    let reward: Reward
    var streak: Int
    let s: Str
    var onRedeem: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(reward.title)
                    .font(.system(size: 16, weight: .medium))
                HStack(spacing: 4) {
                    Image(systemName: "flame.fill").foregroundStyle(.orange).font(.system(size: 12))
                    Text(subtitle).font(.system(size: 13)).foregroundStyle(.secondary)
                }
            }
            Spacer()
            if reward.status == .unlocked, let redeem = onRedeem {
                Button(s.approve, action: redeem)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(.green, in: Capsule())
            } else if reward.status == .redeemed {
                Image(systemName: "checkmark.seal.fill").foregroundStyle(.green)
            }
        }
        .padding(.vertical, 2)
    }

    private var subtitle: String {
        switch reward.status {
        case .active:   return "\(streak)/\(reward.requiredStreak) \(s.dayUnit(reward.requiredStreak)) — \(reward.targetName)"
        case .unlocked: return "Mål nått! — \(reward.targetName)"
        case .redeemed: return "Klar — \(reward.targetName)"
        }
    }
}

// MARK: - Shared helpers (used by both ChildDetailView and SettingsView)

struct AvatarColorPicker: View {
    @Binding var selectedHex: String
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 5)

    var body: some View {
        LazyVGrid(columns: columns, spacing: 10) {
            swatch(isSelected: selectedHex.isEmpty) {
                ZStack {
                    Circle().fill(Color(.systemGray5))
                    if selectedHex.isEmpty {
                        Image(systemName: "checkmark").font(.system(size: 11, weight: .bold)).foregroundStyle(.primary)
                    }
                }
                .overlay(Circle().strokeBorder(selectedHex.isEmpty ? Color.primary : .clear, lineWidth: 2).padding(-3))
            } onTap: { selectedHex = "" }

            ForEach(AppTheme.avatarPalette, id: \.self) { hex in
                let selected = selectedHex == hex
                swatch(isSelected: selected) {
                    ZStack {
                        Circle().fill(Color(hex: hex))
                        if selected {
                            Image(systemName: "checkmark").font(.system(size: 11, weight: .bold)).foregroundStyle(.white)
                        }
                    }
                    .overlay(Circle().strokeBorder(selected ? Color(hex: hex) : .clear, lineWidth: 2).padding(-3))
                } onTap: { selectedHex = selected ? "" : hex }
            }
        }
    }

    @ViewBuilder
    private func swatch<C: View>(isSelected: Bool, @ViewBuilder content: () -> C, onTap: @escaping () -> Void) -> some View {
        Button(action: onTap) { content().frame(width: 38, height: 38) }.buttonStyle(.plain)
    }
}

struct CameraPickerView: UIViewControllerRepresentable {
    let onImage: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let p = UIImagePickerController(); p.sourceType = .camera; p.delegate = context.coordinator; return p
    }
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPickerView
        init(_ parent: CameraPickerView) { self.parent = parent }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let img = info[.originalImage] as? UIImage { parent.onImage(img) }
            parent.dismiss()
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { parent.dismiss() }
    }
}
