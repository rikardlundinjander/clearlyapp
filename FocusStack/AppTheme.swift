import SwiftUI

enum AppTheme {

    // MARK: - Card background color tokens (from Figma variable library)

    static let cardYellow = Color(hex: "FDEF34")  // card/bg-color/yellow
    static let cardGreen  = Color(hex: "49D84E")  // card/bg-color/green
    static let cardBlue   = Color(hex: "92C8E7")  // card/bg-color/blue
    static let cardOrange = Color(hex: "FF7F29")  // card/bg-color/orange
    static let cardPurple = Color(hex: "BEAEEF")  // card/bg-color/purple
    static let cardWhite  = Color(hex: "FFFFFF")  // card/bg-color/white

    /// All 6 card colors — used for routine color picker
    static let routinePalette: [String] = [
        "FDEF34",  // yellow
        "49D84E",  // green
        "92C8E7",  // blue
        "FF7F29",  // orange
        "BEAEEF",  // purple
        "FFFFFF",  // white
    ]

    /// Same palette minus white — used for avatar color picker
    static let avatarPalette: [String] = [
        "FDEF34",  // yellow
        "49D84E",  // green
        "92C8E7",  // blue
        "FF7F29",  // orange
        "BEAEEF",  // purple
    ]

    /// Returns routine color if set, otherwise defaults to yellow
    static func cardColor(for task: TaskItem) -> Color {
        if let hex = task.routine?.colorHex, !hex.isEmpty {
            return Color(hex: hex)
        }
        return cardWhite
    }

    // MARK: - Chrome tokens

    static let background        = Color(hex: "efebe7")      // surface
    static let cardBorder        = Color.black.opacity(0.2)  // card/border-color
    static let buttonSecondaryBg = Color.white               // button/secondary/bg-color
    static let buttonBorder      = Color.black.opacity(0.2)  // button/secondary/border-color
    static let ink               = Color(hex: "111111")      // fg-strong / Labels/Primary
    static let inkSecondary      = Color(hex: "111111").opacity(0.4)
    static let inkSubtle         = Color.black.opacity(0.6)  // fg-subtle
    static let cardForeground    = Color(hex: "111111")
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255
        let g = Double((int >> 8)  & 0xFF) / 255
        let b = Double(int         & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}
