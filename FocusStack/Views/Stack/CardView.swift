import SwiftUI

struct CardView: View {
    let task: TaskItem
    let isActive: Bool
    let onComplete: () -> Void
    let onPause: () -> Void

    @State private var dragOffset: CGSize = .zero
    @State private var isExpanded: Bool = false

    private let swipeThreshold: CGFloat = 100

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            cardHeader

            if isExpanded && !task.subtasks.isEmpty {
                Divider().padding(.horizontal, 20)
                MicroTaskView(task: task)
            }
        }
        .frame(maxWidth: .infinity)
        .background(cardBackground)
        .offset(x: isActive ? dragOffset.width : 0)
        .rotationEffect(.degrees(isActive ? Double(dragOffset.width) / 20 : 0))
        .scaleEffect(isActive ? 1 : 0.95)
        .gesture(isActive ? swipeGesture : nil)
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: dragOffset)
        .overlay(swipeIndicator)
    }

    private var cardHeader: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(task.title)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.primary)

                Spacer()

                if !task.subtasks.isEmpty {
                    Button {
                        withAnimation(.spring(response: 0.3)) { isExpanded.toggle() }
                    } label: {
                        Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                            .foregroundStyle(.secondary)
                            .font(.system(size: 13, weight: .medium))
                    }
                }
            }

            if let duration = task.timerDuration {
                TimerRingView(duration: duration, isActive: isActive)
                    .frame(width: 80, height: 80)
            }
        }
        .padding(20)
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(Color(.secondarySystemBackground))
            .shadow(color: .black.opacity(0.06), radius: 12, x: 0, y: 4)
    }

    private var swipeIndicator: some View {
        HStack {
            if dragOffset.width < -30 {
                Label("Later", systemImage: "clock")
                    .font(.system(size: 13, weight: .medium, design: .monospaced))
                    .foregroundStyle(.orange)
                    .padding(.leading, 20)
            }
            Spacer()
            if dragOffset.width > 30 {
                Label("Done", systemImage: "checkmark")
                    .font(.system(size: 13, weight: .medium, design: .monospaced))
                    .foregroundStyle(.green)
                    .padding(.trailing, 20)
            }
        }
        .opacity(abs(dragOffset.width) > 30 ? 1 : 0)
        .animation(.easeOut(duration: 0.15), value: dragOffset)
    }

    private var swipeGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                dragOffset = value.translation
            }
            .onEnded { value in
                if value.translation.width > swipeThreshold {
                    withAnimation(.spring(response: 0.4)) { dragOffset.width = 500 }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { onComplete() }
                } else if value.translation.width < -swipeThreshold {
                    withAnimation(.spring(response: 0.4)) { dragOffset.width = -500 }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { onPause() }
                } else {
                    withAnimation(.spring(response: 0.4)) { dragOffset = .zero }
                }
            }
    }
}
