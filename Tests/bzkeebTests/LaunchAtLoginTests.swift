import ServiceManagement
import Testing
@testable import bzkeeb

private final class LoginItemStub: LoginItemService {
    enum Failure: Error { case denied }
    var status: SMAppService.Status = .notRegistered
    var onRegister: SMAppService.Status = .enabled
    var calls: [String] = []

    func register() throws {
        calls.append("register")
        status = onRegister
    }

    func unregister() throws {
        calls.append("unregister")
        throw Failure.denied
    }
}

@Test func launchAtLoginHonorsExternalChanges() throws {
    let service = LoginItemStub()
    let setting = LaunchAtLogin(service: service)
    #expect(!setting.initiallyEnabled)
    service.status = .enabled
    try setting.save(enabled: false)
    try setting.save(enabled: true)
    #expect(service.calls.isEmpty)
}

@Test func launchAtLoginRegistersAndReportsRemovalErrors() throws {
    let service = LoginItemStub()
    try LaunchAtLogin(service: service).save(enabled: true)
    let setting = LaunchAtLogin(service: service)
    #expect(setting.initiallyEnabled)
    #expect(throws: LoginItemStub.Failure.denied) { try setting.save(enabled: false) }
    #expect(service.calls == ["register", "unregister"])
}

@Test func launchAtLoginNeedsApprovalWithoutRegisteringTwice() {
    let service = LoginItemStub()
    service.onRegister = .requiresApproval
    for _ in 0..<2 {
        #expect(throws: LaunchAtLogin.Failure.approvalRequired) {
            try LaunchAtLogin(service: service).save(enabled: true)
        }
    }
    #expect(service.calls == ["register"])
}
