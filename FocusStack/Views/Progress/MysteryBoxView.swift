import SwiftUI

struct MysteryBoxView: View {
    @Binding var isPresented: Bool
    let onReveal: () -> Void

    @State private var isShaking = false
    @State private var isRevealed = false

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            if !isRevealed {
                boxView
            } else {
                revealView
            }

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.ultraThinMaterial)
        .onAppear { animateShake() }
    }

    private var boxView: some View {
        VStack(spacing: 24) {
            Text("??")
                .font(.system(size: 72))
                .rotationEffect(.degrees(isShaking ? -8 : 8))
                .animation(.easeInOut(duration: 0.1).repeatForever(autoreverses: true), value: isShaking)

            Text("Mystery Box")
                .font(.system(size: 17, weight: .medium, design: .monospaced))
                .foregroundStyle(.secondary)

            Button {
                withAnimation(.spring(response: 0.4)) { isRevealed = true }
                onReveal()
            } label: {
                Text("Open")
                    .font(.system(size: 15, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 14)
                    .background(Color.orange, in: RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    private var revealView: some View {
        VStack(spacing: 24) {
            Text("⚙️")
                .font(.system(size: 72))
                .transition(.scale.combined(with: .opacity))

            Text("Machine part unlocked!")
                .font(.system(size: 17, weight: .medium, design: .monospaced))

            Button {
                isPresented = false
            } label: {
                Text("Nice")
                    .font(.system(size: 15, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 14)
                    .background(Color.primary, in: RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    private func animateShake() {
        isShaking = true
    }
}
