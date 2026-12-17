import AppKit
import Foundation
import ServiceManagement

/// The "open at login" switch, as Koban has it.
///
/// `SMAppService.mainApp` registers the app itself as a login item, and macOS —
/// not Qiao — decides whether that takes effect: the user can revoke it in
/// System Settings at any time. So the state is always read back from the
/// service rather than remembered from the last write.
@MainActor
final class LoginItem: ObservableObject {
    @Published private(set) var status: SMAppService.Status = .notRegistered
    @Published private(set) var lastError: String?

    private let service = SMAppService.mainApp

    var isEnabled: Bool { status == .enabled }

    /// Registered, but waiting for the user to allow it in System Settings.
    var needsApproval: Bool { status == .requiresApproval }

    func refresh() {
        status = service.status
    }

    func setEnabled(_ enabled: Bool) {
        lastError = nil
        do {
            if enabled {
                try service.register()
            } else {
                try service.unregister()
            }
        } catch {
            lastError = error.localizedDescription
        }
        refresh()
    }

    /// A bridge that is not running bridges nothing, so the first launch turns
    /// this on once — the old install script did the same with a LaunchAgent.
    /// macOS announces the new login item itself, and 通用 turns it off.
    func enableOnFirstLaunch() {
        let key = "didSetUpLoginItem"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        UserDefaults.standard.set(true, forKey: key)
        refresh()
        // A freshly installed app often reads `.notFound` rather than
        // `.notRegistered` until it has registered once, so anything short of
        // enabled (or already waiting for approval) gets registered.
        if status != .enabled && status != .requiresApproval { setEnabled(true) }
        if let lastError { Logger.shared.write("Could not add the login item: \(lastError)") }
    }

    static func openLoginItemsSettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.LoginItems-Settings.extension") else { return }
        NSWorkspace.shared.open(url)
    }

    /// Whether this launch is macOS opening the login item, which has to stay
    /// as quiet as `--background` does.
    static var launchedAtLogin: Bool {
        guard let event = NSAppleEventManager.shared().currentAppleEvent else { return false }
        return event.eventID == kAEOpenApplication
            && event.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem
    }
}
