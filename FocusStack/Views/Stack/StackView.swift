import SwiftUI
import SwiftData

// MARK: - Supporting types

private enum DragAxis { case vertical, horizontal }

/// One slot in the visible card stack. `task` is nil only for fully empty
/// placeholders (fixed-order routines with fewer than 3 remaining tasks).
/// `showContent` is false for backing placeholder cards in fixed-order mode.
private struct CardSlot: Identifiable {
    let id: UUID
    let task: TaskItem?
    let showContent: Bool
}

private struct UndoEntry {
    let task: TaskItem
    let completion: TaskCompletion?   // non-nil = was completed, nil = was skipped
}

// MARK: - StackView

struct StackView: View {

    @Query(sort: \TaskItem.sortOrder) private var allTasks: [TaskItem]
    @Query private var allCompletions: [TaskCompletion]
    @Query private var allStreaks: [Streak]
    @Query private var allRewards: [Reward]
    @Query(sort: \ChildProfile.sortOrder) private var children: [ChildProfile]

    @Environment(HapticsService.self) private var haptics
    @Environment(AudioService.self)   private var audio
    @Environment(\.modelContext)      private var modelContext

    @AppStorage("activeChildID") private var activeChildID = ""
    @AppStorage("isChildMode")   private var isChildMode   = false

    @State private var rewardViewModel = RewardViewModel()
    @State private var showProfile   = false
    @State private var showSettings  = false
    @State private var showAddTask   = false
    @State private var showLockSheet = false

    // MARK: Confetti
    @State private var showSmallConfetti = false
    @State private var smallConfettiID   = 0
    @State private var showBigConfetti   = false
    @State private var bigConfettiID     = 0

    // MARK: Drag state
    @State private var dragX: CGFloat = 0
    @State private var dragY: CGFloat = 0
    @State private var dragAxis: DragAxis? = nil
    @State private var hasTriggeredHaptic = false
    @State private var shakeX: CGFloat = 0       // notSkippable shake

    // MARK: Browse state
    @State private var browseIndex: Int = 0

    // MARK: Horizontal cycle animation
    /// ID of the card currently flying off and returning to back of stack.
    @State private var transitID: UUID? = nil
    /// X offset applied to the transiting card throughout its journey.
    @State private var transitX: CGFloat = 0
    /// Scale applied to the transiting card (shrinks to back-card size off-screen, returns at that size).
    @State private var transitScale: CGFloat = 1.0

    // MARK: Undo state
    @State private var undoEntry: UndoEntry? = nil

    // MARK: Summary state
    @State private var showSummary = false
    @State private var summaryState: SummarySheet.CompletionState = .noneDone
    @State private var summaryXP = 0
    @State private var summaryCompleted = 0
    @State private var summarySkipped = 0

    @Environment(\.appLanguage) private var lang
    private var s: Str { Str(lang: lang) }

    // MARK: Active child helpers
    private var activeChild: ChildProfile? {
        children.first { $0.id.uuidString == activeChildID } ?? children.first
    }
    private var childName: String { activeChild?.name ?? "" }
    private var streak: Streak? { activeChild?.streak ?? allStreaks.first }

    /// Vertical swipe threshold: ~28% of a standard screen height, feels natural.
    private let threshold: CGFloat = 130

    // Card stack visual constants
    // No scaling — all cards identical size (338×392). Peek = Y offset only.
    private let cardBaseScales:    [CGFloat] = [1.0, 1.0, 1.0]
    private let cardBaseOffsets:   [CGFloat] = [0,   16,  32 ]   // card2 +16, card3 +16 more
    private let cardBaseOpacities: [Double]  = [1.0, 1.0, 1.0]

    // MARK: - Derived task lists

    private var startOfToday: Date { Calendar.current.startOfDay(for: Date()) }

    /// Tasks scoped to the active child (or all tasks if no child is set).
    private var childTasks: [TaskItem] {
        guard let child = activeChild else { return allTasks }
        return allTasks.filter { $0.child?.id == child.id }
    }

    /// Completions scoped to the active child.
    private var childCompletions: [TaskCompletion] {
        guard let child = activeChild else { return allCompletions }
        return allCompletions.filter { $0.childID == child.id }
    }

    private var todayCompletedIDs: Set<UUID> {
        Set(childCompletions.filter { $0.completedAt >= startOfToday }.map { $0.taskID })
    }

    private var everCompletedIDs: Set<UUID> {
        Set(childCompletions.map { $0.taskID })
    }

    private var activeTasks: [TaskItem] {
        let now     = Date()
        let cal     = Calendar.current
        let weekday = cal.component(.weekday, from: now)   // 1 = Sun, 7 = Sat

        // Step 1 — eligibility: not paused, routine active, cadence matches today
        let candidates = childTasks.filter { task in
            guard !task.isPaused else { return false }
            guard let r = task.routine else {
                // Loose task (no routine) — one-time: show until ever completed
                return !everCompletedIDs.contains(task.id)
            }
            guard r.isActive else { return false }
            switch r.cadence {
            case .daily:
                return !todayCompletedIDs.contains(task.id)
            case .weekdays:
                guard (2...6).contains(weekday) else { return false }   // Mon–Fri
                return !todayCompletedIDs.contains(task.id)
            case .weekends:
                guard weekday == 1 || weekday == 7 else { return false } // Sun or Sat
                return !todayCompletedIDs.contains(task.id)
            case .oneTime:
                return !everCompletedIDs.contains(task.id)
            }
        }

        // Step 2 — fixed-order gating: only the next uncompleted task per fixed routine
        var fixedNextOrder = [UUID: Int]()
        for task in candidates {
            guard let r = task.routine, r.fixedOrder else { continue }
            let current = fixedNextOrder[r.id, default: Int.max]
            if task.sortOrder < current { fixedNextOrder[r.id] = task.sortOrder }
        }
        let gated = candidates.filter { task in
            guard let r = task.routine, r.fixedOrder else { return true }
            return task.sortOrder == fixedNextOrder[r.id]
        }

        // Step 3 — sort: (0) active time-window by tightest remaining, (1) other routines
        //           by routine.sortOrder, (2) loose tasks by sortOrder
        return gated.sorted { a, b in
            let ga = sortGroup(for: a, now: now)
            let gb = sortGroup(for: b, now: now)
            if ga != gb { return ga < gb }
            switch ga {
            case 0:   // active window — ascending minutesRemaining (tightest first)
                let ma = a.routine.map { minutesRemaining(for: $0, now: now) } ?? Int.max
                let mb = b.routine.map { minutesRemaining(for: $0, now: now) } ?? Int.max
                if ma != mb { return ma < mb }
            case 1:   // routine, no active window — routine.sortOrder
                let ra = a.routine?.sortOrder ?? Int.max
                let rb = b.routine?.sortOrder ?? Int.max
                if ra != rb { return ra < rb }
            default:  // loose tasks — fall through to task.sortOrder
                break
            }
            return a.sortOrder < b.sortOrder
        }
    }

    /// Sort bucket: 0 = routine with currently-active time window,
    ///              1 = routine without active window, 2 = no routine.
    private func sortGroup(for task: TaskItem, now: Date) -> Int {
        guard let r = task.routine else { return 2 }
        if r.hasTimeWindow,
           let start = r.startTime, let end = r.endTime,
           isNowInWindow(start: start, end: end, now: now) { return 0 }
        return 1
    }

    /// Minutes from now until the routine's endTime (time-of-day only).
    /// Returns Int.max if no valid window is set.
    private func minutesRemaining(for routine: Routine, now: Date) -> Int {
        guard routine.hasTimeWindow, let e = routine.endTime else { return Int.max }
        let cal = Calendar.current
        let ec  = cal.dateComponents([.hour, .minute], from: e)
        let nc  = cal.dateComponents([.hour, .minute], from: now)
        let em  = (ec.hour ?? 0) * 60 + (ec.minute ?? 0)
        let nm  = (nc.hour ?? 0) * 60 + (nc.minute ?? 0)
        return max(em - nm, 0)
    }

    private func isNowInWindow(start: Date, end: Date, now: Date) -> Bool {
        let cal = Calendar.current
        let s   = cal.dateComponents([.hour, .minute], from: start)
        let e   = cal.dateComponents([.hour, .minute], from: end)
        let n   = cal.dateComponents([.hour, .minute], from: now)
        let sm  = (s.hour ?? 0) * 60 + (s.minute ?? 0)
        let em  = (e.hour ?? 0) * 60 + (e.minute ?? 0)
        let nm  = (n.hour ?? 0) * 60 + (n.minute ?? 0)
        return nm >= sm && nm <= em
    }

    private var pausedTasks: [TaskItem] { childTasks.filter { $0.isPaused } }

    /// Three card slots for the visible stack.
    ///
    /// - Fixed-order front: slot 0 has content; slots 1–2 are the next tasks in the
    ///   routine shown as blank card backs (or synthetic placeholders if the routine
    ///   has fewer than 3 remaining tasks).
    /// - Normal: up to 3 tasks rotated from activeTasks via browseIndex.
    private var displaySlots: [CardSlot] {
        guard !activeTasks.isEmpty else { return [] }
        let n         = activeTasks.count
        let frontTask = activeTasks[browseIndex % n]

        if let routine = frontTask.routine, routine.fixedOrder {
            var slots: [CardSlot] = [
                CardSlot(id: frontTask.id, task: frontTask, showContent: true)
            ]

            // Next uncompleted, non-paused tasks in the routine (as visual backing)
            let cadence     = routine.cadence
            let backingPool = routine.tasks
                .filter { t in
                    guard t.id != frontTask.id && !t.isPaused else { return false }
                    return cadence == .oneTime
                        ? !everCompletedIDs.contains(t.id)
                        : !todayCompletedIDs.contains(t.id)
                }
                .sorted { $0.sortOrder < $1.sortOrder }
                .prefix(2)

            for backing in backingPool {
                slots.append(CardSlot(id: backing.id, task: backing, showContent: false))
            }

            // Pad to 3 with stable synthetic placeholders derived from the routine ID
            var padIdx = 0
            while slots.count < 3 {
                var bytes   = routine.id.uuid
                bytes.14    = 0xFE                      // marker — won't collide with real UUIDs
                bytes.15    = UInt8(padIdx & 0xFF)
                slots.append(CardSlot(id: UUID(uuid: bytes), task: nil, showContent: false))
                padIdx += 1
            }
            return slots
        }

        // Normal mode — rotate through activeTasks
        return (0..<min(n, 3)).map { i in
            let task = activeTasks[(browseIndex + i) % n]
            return CardSlot(id: task.id, task: task, showContent: true)
        }
    }

    private var frontTask: TaskItem? { displaySlots.first?.task }

    private var totalActive: Int { activeTasks.count + pausedTasks.count }

    // MARK: - Body

    var body: some View {
        NavigationStack {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                AppTheme.background.ignoresSafeArea()

                VStack(spacing: 0) {
                    if activeTasks.isEmpty && !showSummary {
                        Spacer()
                        emptyState
                        Spacer()
                    } else {
                        messageArea
                        cardStack(geo: geo)
                        Spacer()
                    }
                }

                // Undo toast — floats above card stack, below nothing
                if let entry = undoEntry {
                    VStack {
                        Spacer()
                        UndoToast(taskTitle: entry.task.title) {
                            performUndo()
                        }
                        .padding(.bottom, 32)
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                // Confetti — non-interactive, always on top
                if showSmallConfetti {
                    ConfettiView(intensity: .small).id(smallConfettiID)
                }
                if showBigConfetti {
                    ConfettiView(intensity: .big).id(bigConfettiID)
                }
            }
        }
        // Watch for stack becoming empty → big confetti + summary
        .onChange(of: activeTasks.isEmpty) { _, isEmpty in
            guard isEmpty else { return }
            undoEntry = nil

            // Big confetti fires immediately when the last card clears
            bigConfettiID += 1
            showBigConfetti = true

            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(2500))
                triggerSummary()
                try? await Task.sleep(for: .seconds(2.8))
                showBigConfetti = false
            }
        }
        // Keep browseIndex in-bounds when activeTasks shrinks
        .onChange(of: activeTasks.count) { _, count in
            guard count > 0 else { return }
            if browseIndex >= count { browseIndex = 0 }
        }
        .toolbar {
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
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(AppTheme.background, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .sheet(isPresented: $showProfile) {
            ProfileSheet()
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showAddTask) {
            TaskCreationSheet(preselectedChild: activeChild)
        }
        .sheet(isPresented: $showLockSheet) {
            LockSheet {
                showSettings = true
            }
        }
        .navigationDestination(isPresented: $showSettings) {
            SettingsView()
        }
        .fullScreenCover(isPresented: $showSummary) {
            SummarySheet(
                state: summaryState,
                completedCount: summaryCompleted,
                skippedCount: summarySkipped,
                xpEarned: summaryXP
            ) {
                showSummary = false
                browseIndex = 0
                // "Next time" state: restore all skipped tasks
                if summaryState == .noneDone {
                    for task in pausedTasks { task.isPaused = false }
                }
            }
        }
        .fullScreenCover(isPresented: $rewardViewModel.showMysteryBox) {
            MysteryBoxView(isPresented: $rewardViewModel.showMysteryBox) {
                rewardViewModel.dismissMysteryBox()
            }
        }
        } // NavigationStack
    }

    // MARK: - Message area

    private var messageArea: some View {
        VStack(spacing: 4) {
            Text(greetingTitle)
                .font(.system(size: 24, weight: .bold))      // Medium Title token
                .foregroundStyle(AppTheme.ink)
            Text(greetingSubtitle)
                .font(.system(size: 18, weight: .regular))   // Large Label token
                .foregroundStyle(AppTheme.inkSubtle)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 40)   // space/40
        .padding(.vertical, 24)     // space/24
    }

    private var greetingTitle: String {
        guard !activeTasks.isEmpty else { return s.allDoneTitle }
        return s.greeting(childName)
    }

    private var greetingSubtitle: String {
        let n = totalActive
        guard n > 0 else { return s.greatWork }
        return s.tasksLeft(n)
    }

    // MARK: - Card stack

    private func cardStack(geo: GeometryProxy) -> some View {
        let w = geo.size.width
        let cardHeight: CGFloat = 392   // exact Figma spec (CardView also fixed at 392)
        // CardView width is fixed at 338pt inside CardView itself (Figma: 402 − 2×32 = 338)

        // Vertical drag ratio — used for departure rotation on the active card
        let dragRatio = dragY / threshold

        return ZStack(alignment: .top) {
            ForEach(Array(displaySlots.enumerated().reversed()), id: \.element.id) { index, slot in
                cardLayer(
                    slot: slot,
                    index: index,
                    dragRatio: dragRatio,
                    baseOffsets: cardBaseOffsets,
                    baseOpacities: cardBaseOpacities,
                    totalCards: displaySlots.count
                )
            }
        }
        // 392 + 32 (max offset) + 16 buffer = 440
        .frame(width: w, height: cardHeight + 48)
        .contentShape(Rectangle())
        .gesture(stackGesture)
        .animation(
            .spring(response: 0.4, dampingFraction: 0.7),
            value: displaySlots.map { $0.id }
        )
    }

    // MARK: - Card layer (extracted so the compiler can type-check it)

    @ViewBuilder
    private func cardLayer(
        slot: CardSlot,
        index: Int,
        dragRatio: CGFloat,
        baseOffsets: [CGFloat],
        baseOpacities: [Double],
        totalCards: Int
    ) -> some View {
        let isActive = index == 0
        let baseOff  = baseOffsets[index]

        let rotation: Double = isActive && dragAxis == .vertical && dragY < 0
            ? min(-dragY / threshold, 2.0) * (slot.task.map { departureRotation(for: $0) } ?? 0)
            : 0

        let hTilt: Double = isActive && dragAxis == .horizontal
            ? Double(dragX) / 30
            : 0

        let offsetX: CGFloat = cardOffsetX(slotID: slot.id, isActive: isActive)
        let offsetY: CGFloat = isActive
            ? (dragAxis == .vertical ? dragY : 0)
            : baseOff

        Group {
            if let task = slot.task {
                CardView(
                    task: task,
                    dragProgress: isActive ? dragRatio : 0,
                    isActive: isActive,
                    showContent: slot.showContent
                )
            } else {
                // Truly empty placeholder — blank card shell in default colour
                BlankCardView()
            }
        }
        .rotationEffect(.degrees(rotation + hTilt))
        .offset(x: offsetX, y: offsetY)
        .opacity(baseOpacities[index])
        .zIndex(Double(totalCards - index))
        .allowsHitTesting(false)
        .id(slot.id)
    }

    private func cardOffsetX(slotID: UUID, isActive: Bool) -> CGFloat {
        if slotID == transitID {
            return transitX + (isActive ? shakeX : 0)
        } else if isActive {
            return (dragAxis == .horizontal ? dragX : 0) + shakeX
        }
        return 0
    }

    // MARK: - Gesture

    private var stackGesture: some Gesture {
        DragGesture(minimumDistance: 6)
            .onChanged { v in
                // Lock direction after enough movement to distinguish axis
                if dragAxis == nil {
                    let dx = abs(v.translation.width)
                    let dy = abs(v.translation.height)
                    if dx > 14 || dy > 14 {
                        dragAxis = dx > dy ? .horizontal : .vertical
                    }
                }

                switch dragAxis {
                case .vertical:
                    dragY = v.translation.height
                    let crossed = abs(dragY) > threshold
                    if crossed && !hasTriggeredHaptic {
                        hasTriggeredHaptic = true
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    } else if !crossed {
                        hasTriggeredHaptic = false
                    }
                case .horizontal:
                    dragX = v.translation.width
                case nil:
                    break
                }
            }
            .onEnded { v in
                hasTriggeredHaptic = false
                let axis = dragAxis
                dragAxis = nil

                switch axis {
                case .vertical:   handleVerticalEnd(v: v)
                case .horizontal: handleHorizontalEnd(v: v)
                case nil:
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.62)) {
                        dragY = 0; dragX = 0
                    }
                }
            }
    }

    // MARK: Vertical end

    private func handleVerticalEnd(v: DragGesture.Value) {
        let vel      = v.predictedEndTranslation.height - v.translation.height
        let effective = v.translation.height + vel * 0.25

        guard let task = frontTask else {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.62)) { dragY = 0 }
            return
        }

        if effective < -threshold {
            // Small confetti fires immediately when the card is released
            smallConfettiID += 1
            showSmallConfetti = true
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(2.2))
                showSmallConfetti = false
            }

            // Swipe up → complete
            withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) { dragY = -900 }
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(240))
                completeTask(task)
                withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { dragY = 0 }
            }

        } else if effective > threshold {
            // Swipe down → skip (if allowed)
            // notSkippable is ignored for fixed-order routines — skipping always advances the chain
            let isFixedOrder = task.routine?.fixedOrder == true
            if task.notSkippable && !isFixedOrder {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.62)) { dragY = 0 }
                shakeCard()
            } else {
                withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) { dragY = 900 }
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(240))
                    skipTask(task)
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { dragY = 0 }
                }
            }
        } else {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.62)) { dragY = 0 }
        }
    }

    // MARK: Horizontal end

    private func handleHorizontalEnd(v: DragGesture.Value) {
        // Horizontal browse is locked when the front card belongs to a fixed-order routine
        if frontTask?.routine?.fixedOrder == true {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.62)) { dragX = 0 }
            return
        }

        let vel       = v.predictedEndTranslation.width - v.translation.width
        let effective = v.translation.width + vel * 0.25
        let hThreshold: CGFloat = 80

        guard abs(effective) > hThreshold, activeTasks.count > 1,
              let task = frontTask else {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.62)) { dragX = 0 }
            return
        }

        let dir: CGFloat = effective > 0 ? 1 : -1

        // Hand off from live-drag to the transit system.
        // dragAxis is already nil here, so dragX would have no visual effect;
        // transitID takes ownership of the card's offsetX and scale.
        transitID    = task.id
        transitX     = dragX       // pick up exactly where the finger released
        transitScale = 1.0         // horizontal drag doesn't change Y, so scale is full
        dragX        = 0

        // Phase 1 — exit: card continues in the same direction, decelerates
        // naturally off-screen. dampingFraction 1.0 = critically damped (no bounce).
        // Simultaneously shrink to back-card scale so it's ready to slot in.
        withAnimation(.spring(response: 0.32, dampingFraction: 1.0)) {
            transitX     = dir * 950
            transitScale = cardBaseScales[min(2, cardBaseScales.count - 1)]
        }

        Task { @MainActor in
            // Wait for the card to clear the screen edge (~300 ms at response 0.32).
            try? await Task.sleep(for: .milliseconds(290))

            // Phase 2 — cycle while off-screen: card moves to back of the active stack.
            // transitX stays at dir*950 and scale stays at back-card size — no visual jump.
            cycleCard()

            // Phase 3 — return: slide in from the same side it exited,
            // settling smoothly into the back position.
            withAnimation(.spring(response: 0.58, dampingFraction: 0.84)) {
                transitX = 0
            }

            // Phase 4 — clean up after return animation finishes.
            try? await Task.sleep(for: .milliseconds(680))
            transitID    = nil
            transitX     = 0
            transitScale = 1.0
        }
    }

    // MARK: - Actions

    private func completeTask(_ task: TaskItem) {
        haptics.playDone()
        audio.playDone()

        let record = TaskCompletion(
            taskID: task.id,
            xpAwarded: task.xpValue,
            taskTitle: task.title,
            childID: activeChild?.id
        )
        record.child = activeChild
        modelContext.insert(record)

        // Streak / XP
        guard let s = streak else { return }
        s.totalXP += task.xpValue
        s.level    = (s.totalXP / Streak.xpPerLevel) + 1
        let today  = Calendar.current.startOfDay(for: Date())
        if let last = s.lastCompletedDate {
            let diff = Calendar.current.dateComponents(
                [.day],
                from: Calendar.current.startOfDay(for: last),
                to: today
            ).day ?? 0
            if      diff == 1 { s.currentStreak += 1 }
            else if diff  > 1 {
                if s.shieldsAvailable > 0 { s.shieldsAvailable -= 1 }
                else { s.currentStreak = 1 }
            }
        } else {
            s.currentStreak = 1
        }
        s.longestStreak     = max(s.longestStreak, s.currentStreak)
        s.lastCompletedDate = Date()
        if s.currentStreak % 7 == 0 { s.shieldsAvailable += 1 }

        showUndo(task: task, completion: record)
        rewardViewModel.onTaskCompleted()

        // Check streak-based rewards now that a new TaskCompletion is inserted.
        // allCompletions from @Query won't reflect the new record yet, so we
        // build an updated list manually to include the just-inserted one.
        let updatedCompletions = childCompletions + [record]
        rewardViewModel.checkAndUnlock(
            rewards: allRewards,
            completions: updatedCompletions,
            childName: childName
        )
    }

    private func skipTask(_ task: TaskItem) {
        // No haptic / audio — intentionally unrewarding
        task.isPaused = true
        showUndo(task: task, completion: nil)
    }

    private func cycleCard() {
        guard activeTasks.count > 1 else { return }
        browseIndex = (browseIndex + 1) % activeTasks.count
    }

    // MARK: Undo

    private func showUndo(task: TaskItem, completion: TaskCompletion?) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            undoEntry = UndoEntry(task: task, completion: completion)
        }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(8))
            guard undoEntry?.task.id == task.id else { return }
            withAnimation { undoEntry = nil }
        }
    }

    private func performUndo() {
        guard let entry = undoEntry else { return }
        withAnimation { undoEntry = nil }

        if let completion = entry.completion {
            modelContext.delete(completion)
            // Note: XP / streak changes are not rolled back — acceptable for MVP
        } else {
            entry.task.isPaused = false
        }
        browseIndex = 0
    }

    // MARK: notSkippable shake

    private func shakeCard() {
        Task { @MainActor in
            let steps: [(CGFloat, UInt64)] = [(14, 70), (-11, 70), (8, 70), (-5, 70), (0, 0)]
            for (amt, ms) in steps {
                withAnimation(.spring(response: 0.09, dampingFraction: 0.35)) { shakeX = amt }
                if ms > 0 { try? await Task.sleep(nanoseconds: ms * 1_000_000) }
            }
        }
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }

    // MARK: Summary

    private func triggerSummary() {
        let completed = todayCompletedIDs.count
        let skipped   = pausedTasks.count

        summaryCompleted = completed
        summarySkipped   = skipped
        summaryXP = childCompletions
            .filter { $0.completedAt >= startOfToday }
            .reduce(0) { $0 + $1.xpAwarded }

        if completed == 0 {
            summaryState = .noneDone
        } else if skipped == 0 {
            summaryState = .allDone
        } else {
            summaryState = .partial
        }

        showSummary = true
    }

    // MARK: Per-card departure rotation (fixed per task, random-feeling)

    private func departureRotation(for task: TaskItem) -> Double {
        let sign      = task.id.hashValue % 2 == 0 ? 1.0 : -1.0
        let magnitude = 10.0 + Double(abs(task.id.hashValue) % 6)   // 10–15°
        return sign * magnitude
    }

    // MARK: - Empty state

    private var emptyState: some View {
        VStack(spacing: 0) {
            if childTasks.isEmpty {
                // No tasks exist yet — onboarding prompt
                VStack(spacing: 24) {
                    VStack(spacing: 8) {
                        Text("Inga uppgifter ännu")
                            .font(AppFont.bold(size: 22))
                            .foregroundStyle(AppTheme.ink)
                        Text("Lägg till uppgifter för att komma igång.")
                            .font(AppFont.regular(size: 16))
                            .foregroundStyle(AppTheme.inkSecondary)
                            .multilineTextAlignment(.center)
                    }
                    Button {
                        showAddTask = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 56, height: 56)
                            .background(AppTheme.ink, in: Circle())
                    }
                    .buttonStyle(.plain)
                }
            } else if !pausedTasks.isEmpty {
                // Tasks exist but all are paused
                VStack(spacing: 16) {
                    Text(s.stackClear)
                        .font(AppFont.bold(size: 22))
                        .foregroundStyle(AppTheme.ink)
                    Button {
                        for t in pausedTasks { t.isPaused = false }
                    } label: {
                        Text(s.resumePaused(pausedTasks.count))
                            .font(AppFont.bold(size: 16))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 28)
                            .padding(.vertical, 14)
                            .background(AppTheme.ink, in: Capsule())
                    }
                }
            } else {
                // All tasks done for today
                VStack(spacing: 8) {
                    Text(s.allDoneEmpty)
                        .font(AppFont.bold(size: 22))
                        .foregroundStyle(AppTheme.ink)
                    Text(s.askParent)
                        .font(AppFont.regular(size: 16))
                        .foregroundStyle(AppTheme.inkSecondary)
                }
            }
        }
    }
}

// MARK: - Undo toast

private struct UndoToast: View {
    let taskTitle: String
    let onUndo: () -> Void

    @Environment(\.appLanguage) private var lang

    var body: some View {
        Button(action: onUndo) {
            HStack(spacing: 10) {
                Image(systemName: "arrow.uturn.backward")
                    .font(.system(size: 14, weight: .semibold))
                Text(Str(lang: lang).undo(taskTitle))
                    .font(AppFont.medium(size: 15))
                    .lineLimit(1)
                Spacer()
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .background(Color(hex: "1C1C1E"), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .shadow(color: .black.opacity(0.2), radius: 12, y: 4)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 20)
    }
}

// MARK: - Blank card (fixed-order placeholder backing card)

private struct BlankCardView: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 24, style: .continuous)
            .fill(AppTheme.cardWhite)
            .frame(width: 338, height: 392)
            .shadow(color: .black.opacity(0.12), radius: 2, x: 0, y: 1)
    }
}

// MARK: - Avatar

struct AvatarView: View {
    let name: String
    let size: CGFloat
    /// Hex string for background color. Empty = default green.
    var colorHex: String = ""
    /// Optional avatar photo data (from ChildProfile).
    var imageData: Data? = nil

    private var initial: String { String(name.prefix(1)).uppercased() }
    private var backgroundColor: Color {
        colorHex.isEmpty ? AppTheme.cardGreen : Color(hex: colorHex)
    }

    var body: some View {
        Group {
            if let data = imageData, !data.isEmpty, let img = UIImage(data: data) {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    backgroundColor
                    Text(initial)
                        .font(.system(size: size * 0.35, weight: .bold))
                        .foregroundStyle(AppTheme.ink)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .shadow(color: .black.opacity(0.12), radius: 24, x: 0, y: 4)  // Shadow/Button
    }
}
