import ServiceManagement

protocol LoginItemService {
    var status: SMAppService.Status { get }
    func register() throws
    func unregister() throws
}

extension SMAppService: LoginItemService {}

struct LaunchAtLogin {
    enum Failure: Error {
        case approvalRequired
        case unavailable
    }

    private let service: LoginItemService
    let initiallyEnabled: Bool

    init(service: LoginItemService = SMAppService.mainApp) {
        self.service = service
        initiallyEnabled = service.status == .enabled
    }

    func save(enabled: Bool) throws {
        // Saving other settings must preserve changes made in System Settings.
        guard enabled != initiallyEnabled else { return }
        switch (enabled, service.status) {
        case (true, .enabled), (false, .notRegistered), (false, .notFound):
            return
        case (true, .requiresApproval):
            throw Failure.approvalRequired
        case (true, .notRegistered), (true, .notFound):
            // macOS can report a missing main-app login record before the first registration.
            do {
                try service.register()
            } catch {
                if service.status == .requiresApproval { throw Failure.approvalRequired }
                throw error
            }
            if service.status == .requiresApproval { throw Failure.approvalRequired }
            guard service.status == .enabled else { throw Failure.unavailable }
        case (false, .enabled), (false, .requiresApproval):
            try service.unregister()
        default:
            throw Failure.unavailable
        }
    }
}
