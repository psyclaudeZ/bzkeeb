import AppKit
import ServiceManagement

@MainActor
final class LaunchAtLoginControl {
    let button = NSButton(checkboxWithTitle: "Launch at Login", target: nil, action: nil)
    private var setting = LaunchAtLogin()

    func reload() {
        setting = LaunchAtLogin()
        button.state = setting.initiallyEnabled ? .on : .off
    }

    func save() -> Bool {
        let alert = NSAlert()
        do {
            try setting.save(enabled: button.state == .on)
            return true
        } catch LaunchAtLogin.Failure.approvalRequired {
            alert.messageText = "Allow bzkeeb to launch at login"
            alert.informativeText = "Enable bzkeeb in Login Items in System Settings."
            alert.addButton(withTitle: "Open Login Items")
            alert.addButton(withTitle: "Cancel")
            if alert.runModal() == .alertFirstButtonReturn {
                SMAppService.openSystemSettingsLoginItems()
            }
        } catch {
            alert.messageText = "Couldn’t change Launch at Login"
            alert.informativeText = error is LaunchAtLogin.Failure
                ? "macOS couldn’t confirm the change. Check bzkeeb in System Settings → General → Login Items."
                : error.localizedDescription
            alert.runModal()
        }
        reload()
        return false
    }
}
