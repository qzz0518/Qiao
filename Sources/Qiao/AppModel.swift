import AppKit
import ApplicationServices
import Carbon
import Combine

/// Whether the trigger is actually registered with the system.
enum ListenerState: Equatable {
    case listening
    /// Recording a new shortcut, or a preview run: the trigger is let go on
    /// purpose so the key press reaches the recorder instead of firing.
    case paused
    case failed(OSStatus)
}

/// The one source of truth the menu bar and the settings window both read.
/// Every change applies at once: there is no "save" step to forget.
@MainActor
final class AppModel: ObservableObject {
    @Published var config: BridgeConfig {
        didSet {
            guard config != oldValue else { return }
            ConfigStore.shared.save(config)
            Logger.shared.write("Saved config. \(config.summary)")
            if recordingDepth == 0 { register() }
        }
    }

    @Published var hidesStatusItem: Bool {
        didSet { UserDefaults.standard.set(hidesStatusItem, forKey: Self.hidesStatusItemKey) }
    }

    @Published private(set) var listener: ListenerState = .paused
    @Published private(set) var isTrusted: Bool
    /// Bumped each time the trigger fires; the menu bar glyph blinks on it.
    @Published private(set) var fireCount = 0

    /// A screenshot run: draws everything, registers nothing, sends nothing.
    let isPreview: Bool
    let loginItem = LoginItem()
    private let guide = AccessibilityGuide()

    private static let hidesStatusItemKey = "hideStatusItem"
    private let hotkeys = HotkeyController()
    private var recordingDepth = 0
    private var permissionTimer: Timer?

    init(isPreview: Bool) {
        self.isPreview = isPreview
        config = ConfigStore.shared.load()
        hidesStatusItem = UserDefaults.standard.bool(forKey: Self.hidesStatusItemKey)
        isTrusted = Self.checkTrusted()
        hotkeys.onFire = { [weak self] in
            guard let self else { return }
            self.fireCount += 1
            // The trigger was heard but no key can be sent: the moment the
            // user notices, so that is when to show them the way.
            self.refreshPermission()
            if !self.isTrusted { self.guidePermission() }
        }
    }

    func start() {
        register()
        watchPermission()
    }

    // MARK: Listening

    var isHealthy: Bool { isTrusted && listener == .listening }

    func restartListener() {
        config = ConfigStore.shared.load()
        register()
        Logger.shared.write("Listener restarted.")
    }

    func testOutput() {
        guard !isPreview else { return }
        hotkeys.testOutput()
    }

    /// The recorder takes the trigger away from Carbon while it listens: a
    /// registered hot key is swallowed before any window sees it, so pressing
    /// the current trigger would fire the output instead of being recorded.
    func beginRecording() {
        recordingDepth += 1
        hotkeys.stop()
        listener = .paused
    }

    func endRecording() {
        recordingDepth = max(0, recordingDepth - 1)
        if recordingDepth == 0 { register() }
    }

    private func register() {
        guard !isPreview else {
            listener = .listening
            return
        }
        let status = hotkeys.apply(config)
        listener = status == noErr ? .listening : .failed(status)
    }

    // MARK: Shortcut rules

    /// Why `shortcut` cannot be the trigger, or nil if it can.
    func triggerProblem(_ shortcut: Shortcut) -> String? {
        guard let keyCode = shortcut.keyCode else {
            return "触发快捷键要有一个普通按键，比如 ⌘O。"
        }
        if shortcut.modifiers.isEmpty && !KeyCatalog.isFunctionKey(keyCode) {
            return "单独一个键会占掉正常打字，请加上 ⌘、⌥ 或 ⌃。"
        }
        if shortcut.sameKeys(as: config.output) {
            return "触发和输出不能是同一个快捷键。"
        }
        return nil
    }

    /// Why `shortcut` cannot be the output, or nil if it can.
    func outputProblem(_ shortcut: Shortcut) -> String? {
        // Sending the trigger would fire the trigger, forever.
        shortcut.sameKeys(as: config.trigger) ? "触发和输出不能是同一个快捷键。" : nil
    }

    // MARK: Permission

    /// Opens System Settings at Accessibility with a card beside the list that
    /// holds Qiao, ready to drag in — unless the grant is already there.
    func guidePermission() {
        refreshPermission()
        guard !isTrusted, !isPreview else { return }
        guide.present()
    }

    static func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    func refreshPermission() {
        let trusted = Self.checkTrusted()
        if trusted != isTrusted {
            isTrusted = trusted
            Logger.shared.write(trusted ? "Accessibility permission granted." : "Accessibility permission is required.")
        }
    }

    static func checkTrusted() -> Bool {
        AXIsProcessTrusted() && CGPreflightPostEventAccess()
    }

    /// The grant happens in System Settings, in another process. macOS posts a
    /// distributed notification when the Accessibility list changes; a slow
    /// timer covers the times it does not.
    private func watchPermission() {
        DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name("com.apple.accessibility.api"), object: nil, queue: .main
        ) { [weak self] _ in
            // The list is written a moment after the notification.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                MainActor.assumeIsolated { self?.refreshPermission() }
            }
        }
        let timer = Timer(timeInterval: 2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refreshPermission() }
        }
        timer.tolerance = 0.5
        RunLoop.main.add(timer, forMode: .common)
        permissionTimer = timer
    }

    /// A sentence for a failed registration.
    static func describe(_ status: OSStatus) -> String {
        if status == OSStatus(eventHotKeyExistsErr) {
            return "这个快捷键已经被别的 App 占用了，换一个试试。"
        }
        if status == OSStatus(paramErr) {
            return "触发快捷键要有一个普通按键。"
        }
        return "系统没能注册这个快捷键（\(status)）。"
    }
}
