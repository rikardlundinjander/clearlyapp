import SwiftUI

struct MysteryBoxView: View {
    @Binding var isPresented: Bool
    let onReveal: () -> Void

    @State private var isRevealed = false
    @State private var shakeAngle: Double = 0
    @State private var appeared = false

    private let rewards = ["⚙️", "🔩", "🔧", "🪛", "💡", "🔋", "📡", "🖲️"]
    @State private var chosenReward = "⚙️"

    var body: some View {
        ZStack {
            Color.black.opacity(0.9).ignoresSafeArea()

            VStack(spacing: 48) {
                Spacer()

                if !isRevealed {
                    closedBox
                } else {
                    openedBox
                }

                Spacer()
            }
        }
        .onAppear {
            chosenReward = rewards.randomElement() ?? "⚙️"
            withAnimation(.spring(response: 0.5, dampingFraction: 0.65)) {
                appeared = true
            }
            startShake()
        }
    }

    // MARK: Closed

    private var closedBox: some View {
        VStack(spacing: 36) {
            ZStack {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(Color(.systemGray5))
                    .frame(width: 140, height: 140)
                    .shadow(color: .white.opacity(0.08), radius: 24, y: 12)

                Text("?")
                    .font(.system(size: 72, weight: .black))
                    .foregroundStyle(Color(.label))
            }
            .rotationEffect(.degrees(shakeAngle))
            .scaleEffect(appeared ? 1 : 0.7)
            .opacity(appeared ? 1 : 0)

            VStack(spacing: 6) {
                Text("Mystery box")
                    .font(AppFont.bold(size: 22))
                    .foregroundStyle(.white)
                Text("You've earned a reward")
                    .font(AppFont.regular(size: 15))
                    .foregroundStyle(Color(.systemGray3))
            }

            Button {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.65)) {
                    isRevealed = true
                }
                onReveal()
            } label: {
                Text("Open")
                    .font(AppFont.bold(size: 17))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 44)
                    .padding(.vertical, 16)
                    .background(.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
        .transition(.opacity.combined(with: .scale(scale: 0.9)))
    }

    // MARK: Opened

    private var openedBox: some View {
        VStack(spacing: 36) {
            ZStack {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(Color(.systemGray5))
                    .frame(width: 140, height: 140)
                    .shadow(color: .white.opacity(0.1), radius: 28, y: 12)

                Text(chosenReward)
                    .font(.system(size: 72))
            }
            .transition(.scale(scale: 0.3).combined(with: .opacity))

            VStack(spacing: 6) {
                Text("Nice one!")
                    .font(AppFont.bold(size: 22))
                    .foregroundStyle(.white)
                Text("Added to your collection")
                    .font(AppFont.regular(size: 15))
                    .foregroundStyle(Color(.systemGray3))
            }

            Button {
                isPresented = false
            } label: {
                Text("Sweet")
                    .font(AppFont.bold(size: 17))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 44)
                    .padding(.vertical, 16)
                    .background(.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
        .transition(.opacity.combined(with: .scale(scale: 0.9)))
    }

    // MARK: Shake

    private func startShake() {
        let angles: [Double] = [-6, 6, -5, 5, -3, 3, 0]
        var delay = 0.5
        for angle in angles {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                withAnimation(.easeInOut(duration: 0.07)) { shakeAngle = angle }
            }
            delay += 0.07
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.8) {
            if !isRevealed { startShake() }
        }
    }
}
