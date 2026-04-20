import Foundation

/// Represents one of the available custom PDF stickers.
/// The `filename` must match the PDF file name (without extension) in the Stickers/ bundle folder.
struct Sticker: Identifiable, Hashable {
    let id: String          // same as filename
    let filename: String
    let displayName: String

    static let all: [Sticker] = [
        Sticker(id: "Backpack 1 [Vectorized]",  filename: "Backpack 1 [Vectorized]",  displayName: "Backpack"),
        Sticker(id: "Fotboll 1 [Vectorized]",   filename: "Fotboll 1 [Vectorized]",   displayName: "Football"),
        Sticker(id: "Gold 1 [Vectorized]",      filename: "Gold 1 [Vectorized]",      displayName: "Gold"),
        Sticker(id: "Hot dog 1 [Vectorized]",   filename: "Hot dog 1 [Vectorized]",   displayName: "Hot Dog"),
        Sticker(id: "Pill 1 [Vectorized]",      filename: "Pill 1 [Vectorized]",      displayName: "Pill"),
        Sticker(id: "Pingis 1 [Vectorized]",    filename: "Pingis 1 [Vectorized]",    displayName: "Ping Pong"),
        Sticker(id: "Socks 1 [Vectorized]",     filename: "Socks 1 [Vectorized]",     displayName: "Socks"),
        Sticker(id: "Spaghetti 1 [Vectorized]", filename: "Spaghetti 1 [Vectorized]", displayName: "Spaghetti"),
    ]

    static func named(_ id: String) -> Sticker? {
        all.first { $0.id == id }
    }
}
