import AppKit
import SwiftUI

/// The settings window's colours, in the manner of Koban: soft warm white or
/// navy charcoal, cards one step apart, and one brand colour taken from the app
/// icon's sky for everything that is "on".
///
/// Every colour is one `NSColor` with two appearance branches, so no view has to
/// read the colour scheme to look right in the dark.
enum Palette {
    static func dynamicNS(light: UInt32, dark: UInt32, alpha: CGFloat = 1) -> NSColor {
        NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            return NSColor(hex: isDark ? dark : light, alpha: alpha)
        }
    }

    static func dynamic(light: UInt32, dark: UInt32, alpha: CGFloat = 1) -> Color {
        Color(nsColor: dynamicNS(light: light, dark: dark, alpha: alpha))
    }

    static let window = dynamic(light: 0xF6F5F2, dark: 0x101218)
    static let card = dynamic(light: 0xEBE9E4, dark: 0x181B22)
    static let sidebarSelection = dynamic(light: 0xE4E1DB, dark: 0x1F232C)

    /// The sky behind the bunny (`Resources/AppIcon-artwork.png`). Switches,
    /// the prominent button and the recorder's listening ring.
    static let accent = dynamic(light: 0x2F86F0, dark: 0x4DA6FF)
    /// Text sitting on `accent`.
    static let onAccent = Color.white

    static let positive = dynamic(light: 0x0C9A64, dark: 0x3DD68C)
    static let warning = dynamic(light: 0xC77A08, dark: 0xF0B429)
    static let danger = dynamic(light: 0xD93A34, dark: 0xFF7A6B)
}

enum Motion {
    static let spring = Animation.spring(response: 0.26, dampingFraction: 0.86)
    static let hover = Animation.easeOut(duration: 0.12)

    /// A floating panel arriving (the permission guide), as in Dukou.
    static let panelIn: TimeInterval = 0.18
    /// Holding station with a window somebody else is dragging.
    static let follow: TimeInterval = 0.18

    /// For AppKit code, which has no SwiftUI environment to read.
    static var systemReducesMotion: Bool {
        NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    }

    /// Window animations collapse to nothing under reduce motion.
    static func duration(_ seconds: TimeInterval) -> TimeInterval {
        systemReducesMotion ? 0 : seconds
    }

    static func reduced(_ animation: Animation, _ reduce: Bool = systemReducesMotion) -> Animation {
        reduce ? .easeOut(duration: 0.12) : animation
    }
}

enum Metrics {
    /// Fixed: every pane is written to this size, and a resizable window would
    /// only ever be resized wrong.
    static let settingsSize = NSSize(width: 760, height: 580)
    static let sidebarWidth: CGFloat = 214
    /// The sidebar runs to the top of the window and the traffic lights sit on
    /// it, so its first row starts below them.
    static let trafficLightInset: CGFloat = 48
}

extension NSColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(
            srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }
}
