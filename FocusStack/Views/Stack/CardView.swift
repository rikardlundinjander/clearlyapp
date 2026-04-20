import SwiftUI

struct CardView: View {
    let task: TaskItem
    /// –1 = fully swiped up (done), +1 = fully swiped down (later), 0 = neutral
    var dragProgress: CGFloat = 0
    /// False for cards behind the front — no swipe overlay
    var isActive: Bool = true
    /// False for fixed-order placeholder backing cards — shows only the card shell, no content
    var showContent: Bool = true

    @Environment(\.appLanguage) private var lang
    private var s: Str { Str(lang: lang) }

    var body: some View {
        ZStack {
            // MARK: Content (hidden for fixed-order placeholder backing cards)
            if showContent { VStack(spacing: 32) {
                // Sticker / emoji hero — 160×160 pt, 1:1
                Group {
                    if !task.sticker.isEmpty {
                        StickerView(stickerID: task.sticker, size: 160)
                    } else if !task.emoji.isEmpty {
                        Text(task.emoji)
                            .font(.system(size: 80))
                    } else {
                        Color.clear
                    }
                }
                .frame(width: 160, height: 160)

                // Task title — font-size/32, line-height/32 (tight/single spacing)
                Text(task.title)
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                    .multilineTextAlignment(.center)
                    .lineSpacing(0)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)

                // Category + XP (centered row)
                HStack(spacing: 12) {
                    if !task.category.isEmpty {
                        Text(task.category)
                    }
                    Text("+\(task.xpValue) XP")
                }
                .font(.system(size: 16, weight: .regular))
                .foregroundStyle(AppTheme.ink.opacity(0.6))
            }
            .padding(40)      // space/40 token
            .frame(maxWidth: .infinity)
            } // end if showContent

            // MARK: Swipe overlay (active card only, content visible)
            if isActive && showContent {
                swipeOverlay
            }
        }
        .frame(width: 338, height: 392)
        .background(
            AppTheme.cardColor(for: task),
            in: RoundedRectangle(cornerRadius: 24, style: .continuous)  // border-radius/24
        )
        .shadow(
            color: .black.opacity(0.12),
            radius: shadowRadius,
            x: 0,
            y: shadowY
        )
    }

    // MARK: Swipe overlay

    private var upOpacity: Double   { dragProgress < -0.25 ? Double(min((-dragProgress - 0.25) / 0.35, 1)) : 0 }
    private var downOpacity: Double { dragProgress >  0.25 ? Double(min(( dragProgress - 0.25) / 0.35, 1)) : 0 }

    // Shadow/Card/Resting → Raised interpolated by drag amount
    private var dragAmount: CGFloat { min(abs(dragProgress), 1) }
    private var shadowRadius: CGFloat { 2 + dragAmount * 46 }   // 2 → 48
    private var shadowY: CGFloat      { 1 + dragAmount * 15 }   // 1 → 16

    private var swipeOverlay: some View {
        ZStack {
            // Done (swipe up)
            VStack(spacing: 8) {
                Image(systemName: "checkmark")
                    .font(.system(size: 22, weight: .bold))
                Text(s.swipeDone)
                    .font(.system(size: 11, weight: .bold))
                    .tracking(2)
            }
            .foregroundStyle(AppTheme.ink)
            .opacity(upOpacity)
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Later (swipe down)
            VStack(spacing: 8) {
                Image(systemName: "arrow.down")
                    .font(.system(size: 22, weight: .bold))
                Text(s.swipeLater)
                    .font(.system(size: 11, weight: .bold))
                    .tracking(2)
            }
            .foregroundStyle(AppTheme.ink)
            .opacity(downOpacity)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}
