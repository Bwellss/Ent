import Foundation
import Security

enum IdentityError: LocalizedError {
    case wrongExtension(expected: String)
    case keychain(OSStatus)

    var errorDescription: String? {
        switch self {
        case .wrongExtension(let expected):
            return "That file is not a \(expected) file."
        case .keychain(let status):
            return "Keychain error \(status) while saving the password."
        }
    }
}

enum Workspace {
    static var applicationSupport: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    }
    static var documents: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
    static var identityDirectory: URL {
        applicationSupport.appendingPathComponent("Identity", isDirectory: true)
    }
    static var signedDirectory: URL {
        documents.appendingPathComponent("Signed", isDirectory: true)
    }
    static var inputIPA: URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("input.ipa")
    }
}

enum IdentityStore {
    static var p12URL: URL { Workspace.identityDirectory.appendingPathComponent("identity.p12") }
    static var provisionURL: URL { Workspace.identityDirectory.appendingPathComponent("profile.mobileprovision") }

    /// Copies a user-picked file into app storage. Handles security-scoped URLs from the file picker.
    static func copyIn(_ source: URL, to destination: URL) throws {
        let scoped = source.startAccessingSecurityScopedResource()
        defer { if scoped { source.stopAccessingSecurityScopedResource() } }
        let fm = FileManager.default
        try fm.createDirectory(at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
        if fm.fileExists(atPath: destination.path) {
            try fm.removeItem(at: destination)
        }
        try fm.copyItem(at: source, to: destination)
    }

    static func importP12(_ source: URL) throws {
        let ext = source.pathExtension.lowercased()
        guard ext == "p12" || ext == "pfx" else { throw IdentityError.wrongExtension(expected: ".p12") }
        try copyIn(source, to: p12URL)
    }

    static func importProvision(_ source: URL) throws {
        guard source.pathExtension.lowercased() == "mobileprovision" else {
            throw IdentityError.wrongExtension(expected: ".mobileprovision")
        }
        try copyIn(source, to: provisionURL)
    }

    static func clear() {
        try? FileManager.default.removeItem(at: p12URL)
        try? FileManager.default.removeItem(at: provisionURL)
        PasswordStore.clear()
    }
}

enum PasswordStore {
    private static let service = "EntSign.p12"
    private static let account = "password"

    private static var baseQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }

    static func save(_ password: String) throws {
        SecItemDelete(baseQuery as CFDictionary)
        var add = baseQuery
        add[kSecValueData as String] = Data(password.utf8)
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        let status = SecItemAdd(add as CFDictionary, nil)
        guard status == errSecSuccess else { throw IdentityError.keychain(status) }
    }

    static func load() -> String? {
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func clear() {
        SecItemDelete(baseQuery as CFDictionary)
    }
}
