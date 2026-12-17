import AppKit
import Carbon
import SwiftUI

/// Click, press the shortcut, done. Replaces the old row of modifier checkboxes
/// and a 60-item key menu.
///
/// A bare modifier counts as a shortcut when `allowsModifierOnly` is set: press
/// and release Control on its own and the output becomes `左⌃`. With `sided`,
/// the side of each modifier is recorded and shown, because the output has to
/// match what the target app listens for. ⎋ on its own cancels.
struct ShortcutRecorder: View {
    @Binding var shortcut: Shortcut
    var allowsModifierOnly = false
    var sided = false
    /// Why a candidate is refused, or nil to accept it.
    var problem: (Shortcut) -> String?
    let onRecordingChange: (Bool) -> Void

    @StateObject private var capture = ShortcutCapture()
    @State private var message: String?
    @State private var hovering = false

    var body: some View {
        VStack(alignment: .trailing, spacing: 5) {
            Button(action: toggle) {
                HStack(spacing: 8) {
                    if capture.isRecording {
                        if capture.held.modifiers.isEmpty {
                            Text(allowsModifierOnly ? "按下快捷键或单个修饰键…" : "按下快捷键…")
                                .font(.system(size: 12.5))
                                .foregroundStyle(.secondary)
                        } else {
                            Keycaps(caps: sided ? capture.held.sidedCaps : capture.held.caps)
                        }
                    } else {
                        let caps = sided ? shortcut.sidedCaps : shortcut.caps
                        Keycaps(caps: caps.isEmpty ? ["–"] : caps)
                    }
                    Image(systemName: capture.isRecording ? "xmark.circle.fill" : "record.circle")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(capture.isRecording ? AnyShapeStyle(.secondary) : AnyShapeStyle(hovering ? Palette.accent : .secondary.opacity(0.6)))
                }
                .padding(.leading, 8)
                .padding(.trailing, 9)
                .frame(minWidth: 132, minHeight: 32, alignment: .trailing)
                .background(.primary.opacity(capture.isRecording ? 0.04 : 0.07), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(Palette.accent, lineWidth: 1.5)
                        .opacity(capture.isRecording ? 1 : 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .onHover { hovering in withAnimation(Motion.hover) { self.hovering = hovering } }
            .help(capture.isRecording ? "按 ⎋ 取消" : "点按后按下新的快捷键")
            .accessibilityLabel(capture.isRecording ? "正在录制快捷键" : "快捷键 \(sided ? shortcut.sidedDisplayName : shortcut.displayName)")
            .accessibilityHint("点按后按下新的快捷键")

            if let message {
                Text(message)
                    .font(.system(size: 11))
                    .foregroundStyle(Palette.warning)
                    .fixedSize()
                    .transition(.opacity)
            }
        }
        .animation(Motion.hover, value: capture.isRecording)
        .animation(Motion.hover, value: message)
        // A refusal explains the last attempt; left up, it reads as a fault
        // with the shortcut that is still in force.
        .task(id: message) {
            guard message != nil else { return }
            try? await Task.sleep(for: .seconds(5))
            message = nil
        }
        .onDisappear { capture.cancel() }
    }

    private func toggle() {
        if capture.isRecording {
            capture.cancel()
            return
        }
        message = nil
        onRecordingChange(true)
        capture.start(allowsModifierOnly: allowsModifierOnly) { result in
            switch result {
            case .recorded(var candidate):
                // A registered hot key fires for either side, so the trigger
                // keeps none.
                if !sided { candidate.rightModifiers = nil }
                if let problem = problem(candidate) {
                    message = problem
                } else {
                    shortcut = candidate
                }
            case .refused(let reason):
                message = reason
            case .cancelled:
                break
            }
            onRecordingChange(false)
        }
    }
}

/// The key listening behind `ShortcutRecorder`: a local event monitor that eats
/// every key while it is on, so ⌘Q or ⌘W are recorded rather than performed.
/// Main thread only — local monitors are called there.
final class ShortcutCapture: ObservableObject {
    enum Result {
        case recorded(Shortcut)
        case refused(String)
        case cancelled
    }

    @Published private(set) var isRecording = false
    /// The modifiers held right now, with their sides, drawn live while recording.
    @Published private(set) var held = Shortcut(modifiers: [], keyCode: nil)

    /// Only one recorder listens at a time: two monitors would fight over
    /// the same key press, and the first would swallow it.
    private static weak var active: ShortcutCapture?

    private var monitor: Any?
    private var peak: Set<Modifier> = []
    private var peakRight: Set<Modifier> = []
    private var allowsModifierOnly = false
    private var completion: ((Result) -> Void)?

    func start(allowsModifierOnly: Bool, completion: @escaping (Result) -> Void) {
        cancel()
        if Self.active !== self { Self.active?.cancel() }
        Self.active = self
        self.allowsModifierOnly = allowsModifierOnly
        self.completion = completion
        peak = []
        peakRight = []
        held = Shortcut(modifiers: [], keyCode: nil)
        isRecording = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { [weak self] event in
            self?.handle(event) ?? event
        }
        // Losing the window ends recording: a monitor left on would keep
        // swallowing keys in a window the user is no longer looking at.
        NotificationCenter.default.addObserver(self, selector: #selector(windowResigned), name: NSWindow.didResignKeyNotification, object: nil)
    }

    func cancel() {
        finish(.cancelled)
    }

    @objc private func windowResigned() {
        cancel()
    }

    private func handle(_ event: NSEvent) -> NSEvent? {
        let modifiers = Modifier.from(event.modifierFlags)
        let right = Modifier.rightHanded(event.modifierFlags)
        switch event.type {
        case .flagsChanged:
            held = Shortcut(modifiers: modifiers, keyCode: nil, rightModifiers: right)
            if modifiers.isEmpty {
                // Everything let go without a key: a modifier-only shortcut.
                if !peak.isEmpty {
                    let sides = peak.intersection(peakRight)
                    let candidate = Shortcut(modifiers: Array(peak), keyCode: nil, rightModifiers: sides.isEmpty ? nil : Array(sides))
                    if allowsModifierOnly {
                        finish(.recorded(candidate))
                    } else {
                        finish(.refused("触发快捷键要有一个普通按键，比如 ⌘O。"))
                    }
                }
            } else {
                peak.formUnion(modifiers)
                peakRight.formUnion(right)
            }
            return nil
        case .keyDown:
            if event.keyCode == UInt16(kVK_Escape) && modifiers.isEmpty {
                finish(.cancelled)
                return nil
            }
            guard KeyCatalog.name(for: event.keyCode) != nil else {
                finish(.refused("不支持这个按键，换一个试试。"))
                return nil
            }
            finish(.recorded(Shortcut(modifiers: modifiers, keyCode: event.keyCode, rightModifiers: right.isEmpty ? nil : right)))
            return nil
        default:
            return event
        }
    }

    private func finish(_ result: Result) {
        guard isRecording else { return }
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        NotificationCenter.default.removeObserver(self, name: NSWindow.didResignKeyNotification, object: nil)
        isRecording = false
        held = Shortcut(modifiers: [], keyCode: nil)
        peak = []
        peakRight = []
        let completion = completion
        self.completion = nil
        completion?(result)
    }
}
