import SwiftUI

/// Thin wrapper around SF Pro. Swap this file if the font ever changes.
enum AppFont {
    static func regular(size: CGFloat) -> Font { .system(size: size, weight: .regular) }
    static func medium(size: CGFloat)  -> Font { .system(size: size, weight: .medium) }
    static func bold(size: CGFloat)    -> Font { .system(size: size, weight: .semibold) }
    static func black(size: CGFloat)   -> Font { .system(size: size, weight: .black) }
}
