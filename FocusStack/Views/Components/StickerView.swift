import SwiftUI
import UIKit

// MARK: - Renderer + cache

/// Renders a PDF sticker from the app bundle at a given point size and caches the result.
final class StickerRenderer {
    static let shared = StickerRenderer()
    private init() {}

    private var cache: [String: UIImage] = [:]

    func image(named filename: String, size: CGFloat, subdirectory: String? = nil) -> UIImage? {
        let key = "\(subdirectory ?? "")|\(filename)@\(size)"
        if let cached = cache[key] { return cached }

        // Try with subdirectory first (manual folder reference), fall back to bundle root
        // (Xcode 16 synchronized groups copy everything flat into the bundle).
        guard
            let url = Bundle.main.url(forResource: filename, withExtension: "pdf", subdirectory: subdirectory)
                   ?? Bundle.main.url(forResource: filename, withExtension: "pdf"),
            let doc = CGPDFDocument(url as CFURL),
            let page = doc.page(at: 1)
        else { return nil }

        // Always render into a square canvas — scale-to-fit the PDF content inside it,
        // centred, with a transparent background. This guarantees a size×size UIImage
        // regardless of the PDF's own aspect ratio.
        let pageRect = page.getBoxRect(.mediaBox)
        let canvasSize = CGSize(width: size, height: size)
        let scale = min(size / pageRect.width, size / pageRect.height)
        let drawSize = CGSize(width: pageRect.width * scale, height: pageRect.height * scale)
        let drawOrigin = CGPoint(
            x: (size - drawSize.width)  / 2,
            y: (size - drawSize.height) / 2
        )

        let format = UIGraphicsImageRendererFormat()
        format.opaque = false   // transparent outside the PDF content
        let renderer = UIGraphicsImageRenderer(size: canvasSize, format: format)
        let image = renderer.image { ctx in
            let cgCtx = ctx.cgContext
            cgCtx.saveGState()
            // Translate to the centred draw rect, then flip Y for PDF coordinates
            cgCtx.translateBy(x: drawOrigin.x, y: drawOrigin.y + drawSize.height)
            cgCtx.scaleBy(x: scale, y: -scale)
            cgCtx.drawPDFPage(page)
            cgCtx.restoreGState()
        }

        cache[key] = image
        return image
    }
}

// MARK: - SwiftUI view

/// Displays a custom PDF sticker at the requested size (1:1 frame).
struct StickerView: View {
    let stickerID: String
    let size: CGFloat

    var body: some View {
        // The renderer already produces a square UIImage, so no further scaling is needed.
        // Using .scaledToFit() here keeps it pixel-perfect and avoids any blurring.
        Group {
            if let image = StickerRenderer.shared.image(named: stickerID, size: size, subdirectory: "Stickers") {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
            } else {
                // Fallback — should never appear once PDFs are in bundle
                Image(systemName: "photo")
                    .font(.system(size: size * 0.5))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: size, height: size)
        .clipped()
    }
}

// MARK: - PDF icon view (for UI chrome icons stored in Icons/)

/// Renders a PDF icon from the Icons/ bundle folder at an exact pixel size.
struct PDFIconView: View {
    let name: String       // filename without extension
    let size: CGFloat
    var color: Color = AppTheme.ink

    var body: some View {
        if let image = StickerRenderer.shared.image(named: name, size: size, subdirectory: "Icons") {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
                .colorMultiply(color)   // tints the icon; remove if icon should keep its own colours
        } else {
            Image(systemName: "gear")
                .font(.system(size: size * 0.8))
                .foregroundStyle(color)
                .frame(width: size, height: size)
        }
    }
}
