import SwiftUI

struct ProgressHeaderView: View {
    let level: Int
    let progress: Double
    let streak: Int
    let shields: Int

    var body: some View {
        HStack(spacing: 20) {
            levelBadge
            Spacer()
            streakIndicator
            shieldIndicator
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 16)
    }

    private var levelBadge: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("LVL \(level)")
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(.secondary)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(.tertiarySystemFill))
                        .frame(height: 4)
                    Capsule()
                        .fill(Color.orange)
                        .frame(width: geo.size.width * progress, height: 4)
                }
            }
            .frame(height: 4)
            .frame(width: 80)
        }
    }

    private var streakIndicator: some View {
        HStack(spacing: 4) {
            Image(systemName: "flame.fill")
                .foregroundStyle(.orange)
                .font(.system(size: 14))
            Text("\(streak)")
                .font(.system(size: 14, weight: .semibold, design: .monospaced))
        }
    }

    private var shieldIndicator: some View {
        HStack(spacing: 4) {
            Image(systemName: "shield.fill")
                .foregroundStyle(.blue)
                .font(.system(size: 14))
            Text("\(shields)")
                .font(.system(size: 14, weight: .semibold, design: .monospaced))
        }
    }
}
