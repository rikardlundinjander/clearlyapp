import SwiftUI

struct TimerRingView: View {
    let duration: TimeInterval
    let isActive: Bool

    @State private var elapsed: TimeInterval = 0

    private var progress: Double {
        guard duration > 0 else { return 0 }
        return min(elapsed / duration, 1.0)
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color(.tertiarySystemFill), lineWidth: 6)

            Circle()
                .trim(from: 0, to: 1 - progress)
                .stroke(
                    Color.orange,
                    style: StrokeStyle(lineWidth: 6, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 1), value: progress)
        }
        .task(id: isActive) {
            guard isActive else { return }
            while elapsed < duration {
                try? await Task.sleep(for: .seconds(1))
                elapsed += 1
            }
        }
    }
}
