import AppKit
import SwiftUI

enum SettingsPane: String, CaseIterable, Identifiable {
    case shortcut
    case general
    case permission
    case about

    var id: String { rawValue }

    /// Sidebar groups, separated by extra space.
    static let groups: [[SettingsPane]] = [[.shortcut, .general], [.permission], [.about]]

    var title: String {
        switch self {
        case .shortcut: "快捷键"
        case .general: "通用"
        case .permission: "权限"
        case .about: "关于"
        }
    }

    var symbol: String {
        switch self {
        case .shortcut: "command"
        case .general: "gearshape.fill"
        case .permission: "hand.raised.fill"
        case .about: "info"
        }
    }

    var colors: [Color] {
        func c(_ hex: UInt32) -> Color { Color(nsColor: NSColor(hex: hex)) }
        switch self {
        case .shortcut: return [c(0x62C1FF), c(0x2E86F2)]
        case .general: return [c(0x9AA0AA), c(0x5E636D)]
        case .permission: return [c(0x3DDC97), c(0x12A56A)]
        case .about: return [c(0xB4B8BF), c(0x7C818A)]
        }
    }
}

/// Which pane is showing. Held outside the view so AppKit callers (the menu,
/// a reopen, first launch) can pick the pane before the window is drawn.
@MainActor
final class SettingsRouter: ObservableObject {
    @Published var pane: SettingsPane = .shortcut
}

/// The settings window, in the manner of Koban and Dukou: no title bar, a
/// sidebar running to the top edge under the traffic lights, and one column of
/// headed cards. Opened by AppKit and only when asked, so a launch at login
/// never drops a window in front of anyone.
@MainActor
final class SettingsWindowController: NSObject, NSWindowDelegate {
    private let model: AppModel
    private let router = SettingsRouter()
    private var window: NSWindow?

    init(model: AppModel) {
        self.model = model
    }

    var isVisible: Bool { window?.isVisible ?? false }

    func show(_ pane: SettingsPane?) {
        if let pane { router.pane = pane }
        // An accessory app is never brought forward on its own, so the window
        // would otherwise open behind whatever the user is looking at.
        NSApp.activate(ignoringOtherApps: true)

        if let window {
            window.makeKeyAndOrderFront(nil)
            return
        }

        let size = Metrics.settingsSize
        let root = SettingsRoot()
            .environmentObject(model)
            .environmentObject(router)
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
            backing: .buffered, defer: true
        )
        window.contentView = NSView.fixedSizeHost(root, size: size)
        window.title = "Qiao 设置"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        // Closing a menu bar app's only window must not deallocate it.
        window.isReleasedWhenClosed = false
        window.setFrame(NSRect(origin: .zero, size: size), display: false)
        window.center()
        window.delegate = self
        self.window = window

        window.makeKeyAndOrderFront(nil)
        // Opening a pane is not a request to edit its first control.
        window.makeFirstResponder(nil)
    }

    func close() { window?.close() }

    /// For preview runs: keeps the window above everything else so a
    /// screenshot of it is never covered.
    func float() {
        window?.level = .floating
        if let number = window?.windowNumber { print("QIAO_WINDOW \(number)") }
        fflush(stdout)
    }

    func windowDidBecomeKey(_ notification: Notification) {
        model.refreshPermission()
        model.loginItem.refresh()
    }
}

extension NSView {
    /// A content view for a fixed-size window with a transparent title bar,
    /// with `rootView` drawn from the very top edge.
    static func fixedSizeHost(_ rootView: some View, size: NSSize) -> NSView {
        let hosting = NSHostingView(rootView: rootView)
        // Left to itself the hosting view pushes its size at the window and
        // AppKit adds a title bar on top of it; this size is not negotiable.
        hosting.sizingOptions = []
        // A transparent title bar still reserves its safe area, which would
        // push the whole design down by the bar's height.
        hosting.safeAreaRegions = []
        hosting.frame = NSRect(origin: .zero, size: size)
        hosting.autoresizingMask = [.width, .height]
        // One level down, the hosting view only fills what it is given rather
        // than resizing the window (Dukou, measured on macOS 27).
        let container = NSView(frame: hosting.frame)
        container.addSubview(hosting)
        return container
    }
}

struct SettingsRoot: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var router: SettingsRouter

    var body: some View {
        HStack(spacing: 0) {
            SettingsSidebar()
                .frame(width: Metrics.sidebarWidth)
            Rectangle()
                .fill(.primary.opacity(0.08))
                .frame(width: 0.5)
            VStack(alignment: .leading, spacing: 0) {
                // Sits on the traffic lights' line, where Koban's toolbar title is.
                Text(router.pane.title)
                    .font(.system(size: 15, weight: .bold))
                    .frame(height: 52, alignment: .center)
                    .padding(.horizontal, 24)
                ScrollView {
                    pane
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 22)
                        .padding(.top, 4)
                        .padding(.bottom, 28)
                }
                .scrollIndicators(.automatic)
                .id(router.pane)
            }
        }
        .frame(width: Metrics.settingsSize.width, height: Metrics.settingsSize.height)
        .background(Palette.window)
        .tint(Palette.accent)
    }

    @ViewBuilder private var pane: some View {
        switch router.pane {
        case .shortcut: ShortcutPane()
        case .general: GeneralPane()
        case .permission: PermissionPane()
        case .about: AboutPane()
        }
    }
}

private struct SettingsSidebar: View {
    @EnvironmentObject private var router: SettingsRouter

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            IdentityRow()
                .padding(.bottom, 14)

            VStack(alignment: .leading, spacing: 14) {
                ForEach(SettingsPane.groups.indices, id: \.self) { index in
                    VStack(spacing: 2) {
                        ForEach(SettingsPane.groups[index]) { pane in
                            SidebarRow(pane: pane)
                        }
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .padding(.top, Metrics.trafficLightInset)
    }
}

/// The bunny, what it is listening for, and whether it can. Click for the
/// pane that fixes whatever is wrong.
private struct IdentityRow: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var router: SettingsRouter
    @State private var hovering = false

    var body: some View {
        Button {
            router.pane = model.isTrusted ? .shortcut : .permission
        } label: {
            HStack(spacing: 10) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 38, height: 38)
                VStack(alignment: .leading, spacing: 2) {
                    Text(model.config.summary)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    HStack(spacing: 6) {
                        StatusDot(color: state.color)
                        Text(state.text)
                    }
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 6)
            .background(.primary.opacity(hovering ? 0.05 : 0), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering in withAnimation(Motion.hover) { self.hovering = hovering } }
    }

    private var state: (text: String, color: Color) {
        if !model.isTrusted { return ("需要辅助功能权限", Palette.warning) }
        switch model.listener {
        case .listening: return ("监听中", Palette.positive)
        case .paused: return ("录制中，暂停监听", Palette.warning)
        case .failed: return ("快捷键注册失败", Palette.danger)
        }
    }
}

private struct SidebarRow: View {
    let pane: SettingsPane
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var router: SettingsRouter
    @State private var hovering = false

    var body: some View {
        let selected = router.pane == pane
        Button {
            router.pane = pane
        } label: {
            HStack(spacing: 10) {
                SquircleIcon(symbol: pane.symbol, colors: pane.colors)
                Text(pane.title)
                    .font(.system(size: 13, weight: selected ? .semibold : .medium))
                Spacer(minLength: 0)
                if pane == .permission && !model.isTrusted {
                    StatusDot(color: Palette.warning)
                }
            }
            .padding(.horizontal, 7)
            .frame(height: 32)
            .background {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(selected ? AnyShapeStyle(Palette.sidebarSelection) : AnyShapeStyle(.primary.opacity(hovering ? 0.04 : 0)))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering in withAnimation(Motion.hover) { self.hovering = hovering } }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
