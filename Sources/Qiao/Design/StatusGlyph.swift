import AppKit

/// The menu bar glyph: the app icon's bunny, drawn rather than picked from SF
/// Symbols, so the menu bar and the icon (`Resources/AppIcon-artwork.png`)
/// speak the same language. It replaces the old `⌃⌃` text title — the two
/// ears are what is left of it.
///
/// Geometry is in points, y up, 18 × 18. Edges the eye reads as "the" edge — the
/// eyes, the head's base — land on integers, so the 1x rasterisation stays crisp
/// next to the system's own icons.
enum StatusGlyph {
    enum State {
        /// Listening: eyes open.
        case idle
        /// The trigger just fired: eyes shut for a beat.
        case blink
    }

    private static let side: CGFloat = 18

    /// The head: 14 × 10, a little wider than tall, like the icon's.
    private static let head = CGRect(x: 2, y: 1, width: 14, height: 10)
    /// Each ear is an ellipse leaning out from the crown, tall enough to read
    /// as a rabbit's rather than a cat's or a bear's.
    private static let earCentre = CGPoint(x: 6.1, y: 12.9)
    private static let earRadius = CGSize(width: 2, height: 4.9)
    private static let earLean: CGFloat = 12

    /// Two vertical pills, a little below the head's centre — which is what
    /// makes the face read as young rather than surprised.
    private static let eyes = [CGRect(x: 5, y: 4, width: 2, height: 3), CGRect(x: 11, y: 4, width: 2, height: 3)]
    /// Shut eyes: a short bar where the pill's middle was.
    private static let shutEyes = [CGRect(x: 4.5, y: 5, width: 3, height: 1), CGRect(x: 10.5, y: 5, width: 3, height: 1)]

    static func image(_ state: State) -> NSImage {
        let image = NSImage(size: NSSize(width: side, height: side), flipped: false) { _ in
            draw(state)
            return true
        }
        // A template is a mask: the menu bar tints it for light, dark and
        // highlighted states. Without this it stays black on a dark bar.
        image.isTemplate = true
        image.accessibilityDescription = "Qiao"
        return image
    }

    /// Solid silhouette, eyes cut out of it. Cut, not painted white: in a
    /// template a white disc would be tinted as ink like everything else.
    static func draw(_ state: State) {
        NSColor.black.setFill()
        NSBezierPath(ovalIn: head).fill()
        ear(mirrored: false).fill()
        ear(mirrored: true).fill()

        guard let context = NSGraphicsContext.current else { return }
        context.saveGraphicsState()
        context.compositingOperation = .destinationOut
        for rect in state == .idle ? eyes : shutEyes {
            let radius = min(rect.width, rect.height) / 2
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
        }
        context.restoreGraphicsState()
    }

    private static func ear(mirrored: Bool) -> NSBezierPath {
        let centre = mirrored ? CGPoint(x: side - earCentre.x, y: earCentre.y) : earCentre
        let path = NSBezierPath(ovalIn: CGRect(
            x: -earRadius.width, y: -earRadius.height,
            width: earRadius.width * 2, height: earRadius.height * 2
        ))
        var transform = AffineTransform(translationByX: centre.x, byY: centre.y)
        transform.rotate(byDegrees: mirrored ? -earLean : earLean)
        path.transform(using: transform)
        return path
    }
}
