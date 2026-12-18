import Foundation

@MainActor
final class SignModel: ObservableObject {
    @Published var identityReady = false
    @Published var profile: ProfileInfo?
    @Published var ipaName = ""
    @Published var ipaURL: URL?
    @Published var isSigning = false
    @Published var log = ""
    @Published var outputURL: URL?
    @Published var errorText: String?

    func refreshIdentity() {
        let fm = FileManager.default
        let hasP12 = fm.fileExists(atPath: IdentityStore.p12URL.path)
        let hasProvision = fm.fileExists(atPath: IdentityStore.provisionURL.path)
        profile = hasProvision ? ProfileInfo(url: IdentityStore.provisionURL) : nil
        identityReady = hasP12 && hasProvision
    }

    func resetIdentity() {
        IdentityStore.clear()
        refreshIdentity()
    }

    func selectIPA(_ source: URL) throws {
        guard source.pathExtension.lowercased() == "ipa" else {
            throw IdentityError.wrongExtension(expected: ".ipa")
        }
        try IdentityStore.copyIn(source, to: Workspace.inputIPA)
        ipaURL = Workspace.inputIPA
        ipaName = source.lastPathComponent
        outputURL = nil
        log = ""
    }

    func sign(password: String, bundleID: String) {
        guard let ipa = ipaURL, !isSigning else { return }
        do {
            try PasswordStore.save(password)
        } catch {
            errorText = error.localizedDescription
            return
        }

        isSigning = true
        log = ""
        outputURL = nil
        errorText = nil
        let name = ipaName

        Task.detached(priority: .userInitiated) {
            let outcome = Signer.run(ipa: ipa, displayName: name, bundleID: bundleID, password: password)
            await MainActor.run {
                self.log = outcome.log
                self.outputURL = outcome.output
                if outcome.output == nil {
                    self.errorText = "Signing failed (code \(outcome.code)). See the log below."
                }
                self.isSigning = false
            }
        }
    }
}
