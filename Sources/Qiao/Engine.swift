import AppKit
import ApplicationServices
import Carbon
import Foundation

// The bridge itself: hear one global shortcut, type another. Nothing in this
// file draws anything; the settings window and the menu bar only read and write
// `BridgeConfig` through `AppModel`.

enum Modifier: String, Codable, CaseIterable {
    case control
    case option
    case command
    case shift

    var displayName: String {
        switch self {
        case .control: return "Control"
        case .option: return "Option"
        case .command: return "Command"
        case .shift: return "Shift"
        }
    }

    var symbol: String {
        switch self {
        case .control: return "⌃"
        case .option: return "⌥"
        case .command: return "⌘"
        case .shift: return "⇧"
        }
    }

    var carbonFlag: UInt32 {
        switch self {
        case .control: return UInt32(controlKey)
        case .option: return UInt32(optionKey)
        case .command: return UInt32(cmdKey)
        case .shift: return UInt32(shiftKey)
        }
    }

    var cgFlag: CGEventFlags {
        switch self {
        case .control: return .maskControl
        case .option: return .maskAlternate
        case .command: return .maskCommand
        case .shift: return .maskShift
        }
    }

    var eventFlag: NSEvent.ModifierFlags {
        switch self {
        case .control: return .control
        case .option: return .option
        case .command: return .command
        case .shift: return .shift
        }
    }

    /// The key itself, left- or right-hand.
    func keyCode(right: Bool) -> CGKeyCode {
        switch self {
        case .control: return right ? 0x3e : 0x3b
        case .option: return right ? 0x3d : 0x3a
        case .command: return right ? 0x36 : 0x37
        case .shift: return right ? 0x3c : 0x38
        }
    }

    /// The device-dependent bit a real keyboard sets beside the generic flag
    /// (`NX_DEVICELCTLKEYMASK` and friends). It is the only thing that says
    /// *which* Control is down, and apps that tell the sides apart read it:
    /// Doubao ignored a synthesized ⌃J without it and starts on one with it
    /// (measured 2026-12-18).
    func deviceFlag(right: Bool) -> UInt64 {
        switch self {
        case .control: return right ? 0x2000 : 0x0001
        case .shift: return right ? 0x0004 : 0x0002
        case .command: return right ? 0x0010 : 0x0008
        case .option: return right ? 0x0040 : 0x0020
        }
    }

    static func from(_ flags: NSEvent.ModifierFlags) -> [Modifier] {
        allCases.filter { flags.contains($0.eventFlag) }
    }

    /// The modifiers held on the right only, read from an event's device bits.
    /// With both sides of one modifier down, it counts as left.
    static func rightHanded(_ flags: NSEvent.ModifierFlags) -> [Modifier] {
        let raw = UInt64(flags.rawValue)
        return allCases.filter {
            flags.contains($0.eventFlag) && raw & $0.deviceFlag(right: true) != 0 && raw & $0.deviceFlag(right: false) == 0
        }
    }
}

struct Shortcut: Codable, Equatable {
    var modifiers: [Modifier]
    var keyCode: UInt16?
    /// The modifiers meant on the right-hand side; every other one is the
    /// left-hand key. Only the output uses it — a registered hot key fires for
    /// either side. Absent in settings saved before 2.1, which meant left.
    var rightModifiers: [Modifier]? = nil

    func isRight(_ modifier: Modifier) -> Bool {
        rightModifiers?.contains(modifier) ?? false
    }

    /// Modifiers in the order macOS menus print them: ⌃⌥⇧⌘.
    var orderedModifiers: [Modifier] {
        [.control, .option, .shift, .command].filter { modifiers.contains($0) }
    }

    var keyName: String? { keyCode.flatMap { KeyCatalog.name(for: $0) } }

    /// The pieces a keycap row draws, one per cap.
    var caps: [String] {
        orderedModifiers.map(\.symbol) + (keyName.map { [$0] } ?? [])
    }

    var displayName: String {
        caps.isEmpty ? "未设置" : caps.joined()
    }

    /// Caps that name the side, the way Doubao's own setting does: `左⌃` `J`.
    var sidedCaps: [String] {
        orderedModifiers.map { (isRight($0) ? "右" : "左") + $0.symbol } + (keyName.map { [$0] } ?? [])
    }

    var sidedDisplayName: String {
        sidedCaps.isEmpty ? "未设置" : sidedCaps.joined()
    }

    /// The same keys whichever side they are on — what a hot key sees.
    func sameKeys(as other: Shortcut) -> Bool {
        Set(modifiers) == Set(other.modifiers) && keyCode == other.keyCode
    }

    var carbonModifiers: UInt32 {
        modifiers.reduce(UInt32(0)) { result, modifier in
            result | modifier.carbonFlag
        }
    }

    var eventFlags: CGEventFlags {
        modifiers.reduce(CGEventFlags()) { result, modifier in
            result.union(modifier.cgFlag)
        }
    }

    static func == (lhs: Shortcut, rhs: Shortcut) -> Bool {
        lhs.sameKeys(as: rhs)
            && Set(lhs.modifiers.filter(lhs.isRight)) == Set(rhs.modifiers.filter(rhs.isRight))
    }
}

struct BridgeConfig: Codable, Equatable {
    var trigger: Shortcut
    var output: Shortcut
    var repeatCount: Int
    var holdMilliseconds: Int
    var gapMilliseconds: Int

    static let defaultValue = BridgeConfig(
        trigger: Shortcut(modifiers: [.command], keyCode: UInt16(kVK_ANSI_O)),
        // Doubao's hands-free voice input: left Control + J, pressed once.
        output: Shortcut(modifiers: [.control], keyCode: UInt16(kVK_ANSI_J)),
        repeatCount: 1,
        holdMilliseconds: 50,
        gapMilliseconds: 10
    )

    static let repeatRange = 1...10
    static let millisecondRange = 10...500

    /// What the bridge does, in one line: `⌘O → 左⌃J`. The output names its
    /// sides, because the target app tells them apart; the trigger cannot.
    var summary: String {
        "\(trigger.displayName) → \(outputSummary)"
    }

    var outputSummary: String {
        repeatCount == 1 ? output.sidedDisplayName : "\(output.sidedDisplayName) ×\(repeatCount)"
    }
}

enum KeyCatalog {
    private static let names: [Int: String] = {
        var names: [Int: String] = [
            kVK_ANSI_A: "A", kVK_ANSI_B: "B", kVK_ANSI_C: "C", kVK_ANSI_D: "D", kVK_ANSI_E: "E",
            kVK_ANSI_F: "F", kVK_ANSI_G: "G", kVK_ANSI_H: "H", kVK_ANSI_I: "I", kVK_ANSI_J: "J",
            kVK_ANSI_K: "K", kVK_ANSI_L: "L", kVK_ANSI_M: "M", kVK_ANSI_N: "N", kVK_ANSI_O: "O",
            kVK_ANSI_P: "P", kVK_ANSI_Q: "Q", kVK_ANSI_R: "R", kVK_ANSI_S: "S", kVK_ANSI_T: "T",
            kVK_ANSI_U: "U", kVK_ANSI_V: "V", kVK_ANSI_W: "W", kVK_ANSI_X: "X", kVK_ANSI_Y: "Y",
            kVK_ANSI_Z: "Z",
            kVK_ANSI_0: "0", kVK_ANSI_1: "1", kVK_ANSI_2: "2", kVK_ANSI_3: "3", kVK_ANSI_4: "4",
            kVK_ANSI_5: "5", kVK_ANSI_6: "6", kVK_ANSI_7: "7", kVK_ANSI_8: "8", kVK_ANSI_9: "9",
            kVK_ANSI_Minus: "-", kVK_ANSI_Equal: "=", kVK_ANSI_LeftBracket: "[", kVK_ANSI_RightBracket: "]",
            kVK_ANSI_Backslash: "\\", kVK_ANSI_Semicolon: ";", kVK_ANSI_Quote: "'", kVK_ANSI_Comma: ",",
            kVK_ANSI_Period: ".", kVK_ANSI_Slash: "/", kVK_ANSI_Grave: "`",
            kVK_Space: "Space", kVK_Return: "↩", kVK_Tab: "⇥", kVK_Escape: "⎋", kVK_Delete: "⌫",
            kVK_ForwardDelete: "⌦", kVK_Home: "↖", kVK_End: "↘", kVK_PageUp: "⇞", kVK_PageDown: "⇟",
            kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓",
        ]
        let functionKeys = [
            kVK_F1, kVK_F2, kVK_F3, kVK_F4, kVK_F5, kVK_F6, kVK_F7, kVK_F8, kVK_F9, kVK_F10,
            kVK_F11, kVK_F12, kVK_F13, kVK_F14, kVK_F15, kVK_F16, kVK_F17, kVK_F18, kVK_F19, kVK_F20,
        ]
        for (index, code) in functionKeys.enumerated() { names[code] = "F\(index + 1)" }
        return names
    }()

    private static let functionKeyCodes: Set<Int> = [
        kVK_F1, kVK_F2, kVK_F3, kVK_F4, kVK_F5, kVK_F6, kVK_F7, kVK_F8, kVK_F9, kVK_F10,
        kVK_F11, kVK_F12, kVK_F13, kVK_F14, kVK_F15, kVK_F16, kVK_F17, kVK_F18, kVK_F19, kVK_F20,
    ]

    static func name(for keyCode: UInt16) -> String? {
        names[Int(keyCode)]
    }

    /// A function key can be a trigger on its own; any other key without a
    /// modifier would be stolen from normal typing.
    static func isFunctionKey(_ keyCode: UInt16) -> Bool {
        functionKeyCodes.contains(Int(keyCode))
    }
}

final class ConfigStore: @unchecked Sendable {
    static let shared = ConfigStore()

    private let key = "bridgeConfig"

    /// Qiao used to be Doubao Hotkey Bridge, with its settings under this
    /// bundle id. The first launch under the new name carries them over.
    private let legacyDomain = "com.local.doubao-hotkey-bridge"

    func load() -> BridgeConfig {
        guard
            let data = UserDefaults.standard.data(forKey: key) ?? migrateLegacy(),
            let config = try? JSONDecoder().decode(BridgeConfig.self, from: data)
        else {
            return .defaultValue
        }

        return config
    }

    private func migrateLegacy() -> Data? {
        guard let data = UserDefaults(suiteName: legacyDomain)?.data(forKey: key) else { return nil }
        UserDefaults.standard.set(data, forKey: key)
        Logger.shared.write("Carried settings over from \(legacyDomain).")
        return data
    }

    func save(_ config: BridgeConfig) {
        if let data = try? JSONEncoder().encode(config) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}

final class Logger: @unchecked Sendable {
    static let shared = Logger()

    private let logURL: URL

    private init() {
        logURL = FileManager.default
            .homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Logs/Qiao/qiao.log")
    }

    func write(_ message: String) {
        let timestamp = ISO8601DateFormatter().string(from: Date())
        let line = "[\(timestamp)] \(message)\n"

        fputs(line, stderr)

        do {
            try FileManager.default.createDirectory(
                at: logURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )

            if FileManager.default.fileExists(atPath: logURL.path) {
                let handle = try FileHandle(forWritingTo: logURL)
                try handle.seekToEnd()
                if let data = line.data(using: .utf8) {
                    try handle.write(contentsOf: data)
                }
                try handle.close()
            } else {
                try line.write(to: logURL, atomically: true, encoding: .utf8)
            }
        } catch {
            fputs("Failed to write log: \(error)\n", stderr)
        }
    }
}

final class ShortcutPoster {
    func post(_ shortcut: Shortcut, repeatCount: Int, holdMilliseconds: Int, gapMilliseconds: Int) {
        let repeats = max(1, min(repeatCount, 10))
        let hold = useconds_t(max(10, holdMilliseconds) * 1_000)
        let gap = useconds_t(max(10, gapMilliseconds) * 1_000)

        for index in 0..<repeats {
            tap(shortcut, hold: hold)

            if index < repeats - 1 {
                usleep(gap)
            }
        }
    }

    /// Every flag word is built the way a real keyboard's is: the generic
    /// modifier flags, the device bit for the side of each held modifier, and
    /// the non-coalesced bit.
    private func tap(_ shortcut: Shortcut, hold: useconds_t) {
        let orderedModifiers = Modifier.allCases.filter { shortcut.modifiers.contains($0) }
        var generic = CGEventFlags()
        var device: UInt64 = 0
        func flags() -> CGEventFlags {
            CGEventFlags(rawValue: generic.rawValue | device | 0x100)
        }

        for modifier in orderedModifiers {
            let right = shortcut.isRight(modifier)
            generic.insert(modifier.cgFlag)
            device |= modifier.deviceFlag(right: right)
            postModifier(modifier.keyCode(right: right), keyDown: true, flags: flags())
        }

        if let keyCode = shortcut.keyCode {
            postKey(CGKeyCode(keyCode), keyDown: true, flags: flags())
            usleep(hold)
            postKey(CGKeyCode(keyCode), keyDown: false, flags: flags())
        } else {
            usleep(hold)
        }

        for modifier in orderedModifiers.reversed() {
            let right = shortcut.isRight(modifier)
            generic.remove(modifier.cgFlag)
            device &= ~modifier.deviceFlag(right: right)
            postModifier(modifier.keyCode(right: right), keyDown: false, flags: flags())
        }
    }

    private func postModifier(_ keyCode: CGKeyCode, keyDown: Bool, flags: CGEventFlags) {
        let source = CGEventSource(stateID: .hidSystemState)
        let event = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: keyDown)
        event?.type = .flagsChanged
        event?.flags = flags
        event?.post(tap: .cghidEventTap)
    }

    private func postKey(_ keyCode: CGKeyCode, keyDown: Bool, flags: CGEventFlags) {
        let source = CGEventSource(stateID: .hidSystemState)
        let event = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: keyDown)
        event?.flags = flags
        event?.post(tap: .cghidEventTap)
    }
}

final class HotkeyController {
    private var eventHandler: EventHandlerRef?
    private var hotkeyRef: EventHotKeyRef?
    private var config = BridgeConfig.defaultValue
    private var lastFireAt: TimeInterval = 0
    private var pendingOutput: DispatchWorkItem?
    private let poster = ShortcutPoster()

    /// Called on the main thread each time the trigger fires, before the output
    /// is sent. The menu bar glyph uses it to blink.
    var onFire: (() -> Void)?

    init() {
        installEventHandler()
    }

    deinit {
        stop()
    }

    /// Registers `config.trigger` and returns the Carbon status: `noErr`, or the
    /// reason the system refused (most often another app owns the combination).
    @discardableResult
    func apply(_ config: BridgeConfig) -> OSStatus {
        self.config = config
        stop()
        return registerHotkey()
    }

    func testOutput() {
        Logger.shared.write("Manual test output: \(config.outputSummary)")
        poster.post(
            config.output,
            repeatCount: config.repeatCount,
            holdMilliseconds: config.holdMilliseconds,
            gapMilliseconds: config.gapMilliseconds
        )
    }

    func stop() {
        if let hotkeyRef {
            UnregisterEventHotKey(hotkeyRef)
        }

        hotkeyRef = nil
    }

    private func installEventHandler() {
        var eventSpec = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        let callback: EventHandlerUPP = { _, _, userData in
            guard let userData else { return noErr }

            let controller = Unmanaged<HotkeyController>
                .fromOpaque(userData)
                .takeUnretainedValue()

            controller.handleHotkey()
            return noErr
        }

        let status = InstallEventHandler(
            GetApplicationEventTarget(),
            callback,
            1,
            &eventSpec,
            Unmanaged.passUnretained(self).toOpaque(),
            &eventHandler
        )

        if status != noErr {
            Logger.shared.write("Failed to install hotkey handler. OSStatus: \(status)")
        }
    }

    private func registerHotkey() -> OSStatus {
        guard let keyCode = config.trigger.keyCode else {
            Logger.shared.write("Trigger shortcut needs a normal key, not modifiers only.")
            return OSStatus(paramErr)
        }

        let hotkeyID = EventHotKeyID(signature: fourCharCode("QIAO"), id: 1)
        let status = RegisterEventHotKey(
            UInt32(keyCode),
            config.trigger.carbonModifiers,
            hotkeyID,
            GetApplicationEventTarget(),
            0,
            &hotkeyRef
        )

        if status == noErr {
            Logger.shared.write("Registered trigger: \(config.trigger.displayName)")
        } else {
            Logger.shared.write("Failed to register trigger \(config.trigger.displayName). OSStatus: \(status)")
        }
        return status
    }

    private func handleHotkey() {
        let now = Date().timeIntervalSince1970
        guard now - lastFireAt >= 0.25 else { return }
        lastFireAt = now

        Logger.shared.write("Trigger fired: \(config.trigger.displayName). Output: \(config.outputSummary)")
        onFire?()
        scheduleOutputAfterTriggerRelease(config)
    }

    private func scheduleOutputAfterTriggerRelease(_ snapshot: BridgeConfig) {
        pendingOutput?.cancel()
        waitForTriggerRelease(snapshot, attempt: 0)
    }

    private func waitForTriggerRelease(_ snapshot: BridgeConfig, attempt: Int) {
        let shouldWait = isShortcutStillPressed(snapshot.trigger) && attempt < 100

        let workItem = DispatchWorkItem { [weak self] in
            guard let self else { return }

            if shouldWait {
                self.waitForTriggerRelease(snapshot, attempt: attempt + 1)
                return
            }

            self.poster.post(
                snapshot.output,
                repeatCount: snapshot.repeatCount,
                holdMilliseconds: snapshot.holdMilliseconds,
                gapMilliseconds: snapshot.gapMilliseconds
            )
        }

        pendingOutput = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + (shouldWait ? 0.03 : 0.08), execute: workItem)
    }

    private func isShortcutStillPressed(_ shortcut: Shortcut) -> Bool {
        if let keyCode = shortcut.keyCode,
           CGEventSource.keyState(.hidSystemState, key: CGKeyCode(keyCode)) {
            return true
        }

        // The mouse software may press either side.
        return shortcut.modifiers.contains { modifier in
            CGEventSource.keyState(.hidSystemState, key: modifier.keyCode(right: false))
                || CGEventSource.keyState(.hidSystemState, key: modifier.keyCode(right: true))
        }
    }
}

private func fourCharCode(_ string: String) -> FourCharCode {
    var result: FourCharCode = 0

    for scalar in string.unicodeScalars.prefix(4) {
        result = (result << 8) + FourCharCode(scalar.value)
    }

    return result
}
