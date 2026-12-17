import AppKit
import Combine

/// The bunny in the menu bar. It blinks when the trigger fires, greys out when
/// the bridge cannot work, and disappears when the user hides it in 通用.
@MainActor
final class StatusItemController: NSObject, NSMenuDelegate {
    private let model: AppModel
    private let openSettings: (SettingsPane?) -> Void
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private var subscriptions = Set<AnyCancellable>()
    private var reopenEyes: DispatchWorkItem?

    private static let idle = StatusGlyph.image(.idle)
    private static let blink = StatusGlyph.image(.blink)

    init(model: AppModel, openSettings: @escaping (SettingsPane?) -> Void) {
        self.model = model
        self.openSettings = openSettings
        super.init()

        item.button?.image = Self.idle
        let menu = NSMenu()
        menu.autoenablesItems = false
        menu.delegate = self
        item.menu = menu

        model.$hidesStatusItem
            .sink { [weak self] hidden in self?.item.isVisible = !hidden }
            .store(in: &subscriptions)
        Publishers.CombineLatest3(model.$isTrusted, model.$listener, model.$config)
            .sink { [weak self] trusted, listener, config in
                self?.updateState(trusted: trusted, listener: listener, config: config)
            }
            .store(in: &subscriptions)
        model.$fireCount
            .dropFirst()
            .sink { [weak self] _ in self?.blinkOnce() }
            .store(in: &subscriptions)
    }

    private func updateState(trusted: Bool, listener: ListenerState, config: BridgeConfig) {
        let healthy = trusted && !isFailed(listener)
        item.button?.appearsDisabled = !healthy
        item.button?.toolTip = "Qiao\n" + (healthy ? config.summary : headline(trusted: trusted, listener: listener, config: config))
    }

    private func isFailed(_ listener: ListenerState) -> Bool {
        if case .failed = listener { return true }
        return false
    }

    /// A blink is the only confirmation the trigger was heard: the output goes
    /// to another app and may well do nothing visible.
    private func blinkOnce() {
        reopenEyes?.cancel()
        item.button?.image = Self.blink
        let work = DispatchWorkItem { [weak self] in self?.item.button?.image = Self.idle }
        reopenEyes = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.32, execute: work)
    }

    private func headline(trusted: Bool, listener: ListenerState, config: BridgeConfig) -> String {
        if !trusted { return "需要辅助功能权限" }
        if isFailed(listener) { return "快捷键注册失败" }
        return "监听中 · \(config.summary)"
    }

    // MARK: Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        let status = NSMenuItem(title: headline(trusted: model.isTrusted, listener: model.listener, config: model.config), action: nil, keyEquivalent: "")
        if !model.isTrusted {
            status.action = #selector(openPermission)
            status.target = self
            status.image = NSImage(systemSymbolName: "exclamationmark.triangle.fill", accessibilityDescription: nil)
        } else if isFailed(model.listener) {
            status.action = #selector(openShortcut)
            status.target = self
            status.image = NSImage(systemSymbolName: "exclamationmark.triangle.fill", accessibilityDescription: nil)
        } else {
            status.isEnabled = false
        }
        menu.addItem(status)
        menu.addItem(.separator())

        add(to: menu, "测试输出", #selector(testOutput), "t").isEnabled = model.isTrusted
        add(to: menu, "重启监听", #selector(restartListener), "r")
        menu.addItem(.separator())
        add(to: menu, "设置…", #selector(openGeneral), ",")
        add(to: menu, "关于 Qiao", #selector(openAbout))
        menu.addItem(.separator())
        let quit = menu.addItem(withTitle: "退出", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quit.target = NSApp
    }

    @discardableResult
    private func add(to menu: NSMenu, _ title: String, _ action: Selector, _ key: String = "") -> NSMenuItem {
        let entry = menu.addItem(withTitle: title, action: action, keyEquivalent: key)
        entry.target = self
        return entry
    }

    @objc private func testOutput() { model.testOutput() }
    @objc private func restartListener() { model.restartListener() }
    @objc private func openGeneral() { openSettings(nil) }
    @objc private func openAbout() { openSettings(.about) }
    @objc private func openPermission() { openSettings(.permission) }
    @objc private func openShortcut() { openSettings(.shortcut) }
}
