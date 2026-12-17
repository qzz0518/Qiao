import AppKit

/// Command-line switches.
///
/// `--background` keeps a launch silent even with the menu bar icon hidden, as
/// a launch at login is (`LoginItem.launchedAtLogin`). Any other launch with
/// the icon hidden opens settings, because otherwise opening the app would
/// visibly do nothing.
///
/// `--preview <pane> [--appearance light|dark]` is for screenshots: it opens
/// the pane in a floating window and never registers the trigger or sends a key.
struct LaunchOptions {
    var background = false
    var preview: SettingsPane?
    var appearance: NSAppearance.Name?

    static func parse(_ arguments: [String] = CommandLine.arguments) -> LaunchOptions {
        var options = LaunchOptions()
        var iterator = arguments.dropFirst().makeIterator()
        while let argument = iterator.next() {
            switch argument {
            case "--background":
                options.background = true
            case "--preview":
                options.preview = iterator.next().flatMap(SettingsPane.init(rawValue:)) ?? .shortcut
            case "--appearance":
                options.appearance = iterator.next() == "dark" ? .darkAqua : .aqua
            default:
                break
            }
        }
        return options
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let options = LaunchOptions.parse()
    private lazy var model = AppModel(isPreview: options.preview != nil)
    private lazy var settings = SettingsWindowController(model: model)
    private var statusItem: StatusItemController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        NSApp.mainMenu = makeMainMenu()
        if let appearance = options.appearance { NSApp.appearance = NSAppearance(named: appearance) }

        model.start()
        statusItem = StatusItemController(model: model) { [weak self] pane in
            self?.settings.show(pane)
        }

        if let pane = options.preview {
            settings.show(pane)
            settings.float()
            return
        }

        Logger.shared.write("Status bar app started.")
        model.loginItem.enableOnFirstLaunch()
        let quiet = options.background || LoginItem.launchedAtLogin
        if !model.isTrusted {
            settings.show(.permission)
            // Opened by the user: take them straight to the list. A login
            // launch only shows the pane; System Settings jumping up at every
            // login would be worse than the missing grant.
            if !quiet { model.guidePermission() }
        } else if model.hidesStatusItem && !quiet {
            settings.show(.general)
        }
    }

    /// Opening the app again while it runs — from Finder, Spotlight or `open` —
    /// is the way back to settings when the menu bar icon is hidden.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        settings.show(model.hidesStatusItem ? .general : nil)
        return true
    }

    /// An accessory app shows no menu bar, but its menu still owns the key
    /// equivalents: without this ⌘W would not close the settings window.
    private func makeMainMenu() -> NSMenu {
        let main = NSMenu()
        let appItem = NSMenuItem()
        main.addItem(appItem)
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "关闭窗口", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        appMenu.addItem(withTitle: "退出 Qiao", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        return main
    }
}
