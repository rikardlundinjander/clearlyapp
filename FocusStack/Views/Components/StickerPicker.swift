import SwiftUI

/// A grid of all available stickers for selecting one. Pass `""` to deselect.
struct StickerPicker: View {
    @Binding var selectedID: String

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 4)
    private let tileSize: CGFloat = 64
    private let stickerSize: CGFloat = 48

    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            // "None" tile
            noneTile

            ForEach(Sticker.all) { sticker in
                stickerTile(sticker)
            }
        }
        .padding(.vertical, 8)
    }

    private var noneTile: some View {
        let isSelected = selectedID.isEmpty
        return ZStack {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
            Image(systemName: "xmark")
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .frame(width: tileSize, height: tileSize)
        .onTapGesture { selectedID = "" }
    }

    private func stickerTile(_ sticker: Sticker) -> some View {
        let isSelected = selectedID == sticker.id
        return ZStack {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
            StickerView(stickerID: sticker.id, size: stickerSize)
        }
        .frame(width: tileSize, height: tileSize)
        .onTapGesture { selectedID = isSelected ? "" : sticker.id }
    }
}
