import Foundation

enum Signer {
    struct Outcome {
        let code: Int32
        let log: String
        let output: URL?
    }

    /// Signs `ipa` with the stored p12 + mobileprovision. Blocking; call off the main thread.
    static func run(ipa: URL, displayName: String, bundleID: String, password: String) -> Outcome {
        let fm = FileManager.default
        let work = fm.temporaryDirectory.appendingPathComponent("zsign-work", isDirectory: true)
        let logURL = fm.temporaryDirectory.appendingPathComponent("zsign.log")

        do {
            try? fm.removeItem(at: work)
            try fm.createDirectory(at: work, withIntermediateDirectories: true)
            try fm.createDirectory(at: Workspace.signedDirectory, withIntermediateDirectories: true)
        } catch {
            return Outcome(code: -2, log: "Could not prepare folders: \(error.localizedDescription)", output: nil)
        }

        let base = (displayName as NSString).deletingPathExtension
        let output = Workspace.signedDirectory.appendingPathComponent("\(base)-signed.ipa")
        try? fm.removeItem(at: output)

        var args = ["zsign",
                    "-k", IdentityStore.p12URL.path,
                    "-m", IdentityStore.provisionURL.path,
                    "-t", work.path,
                    "-o", output.path]
        if !password.isEmpty {
            args += ["-p", password]
        }
        let trimmedBundleID = bundleID.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedBundleID.isEmpty {
            args += ["-b", trimmedBundleID]
        }
        args.append(ipa.path)

        var argv: [UnsafeMutablePointer<CChar>?] = args.map { strdup($0) }
        argv.append(nil)
        defer { for pointer in argv { free(pointer) } }

        let code = argv.withUnsafeMutableBufferPointer { buffer -> Int32 in
            zsign_run(Int32(args.count), buffer.baseAddress, logURL.path)
        }

        let rawLog = (try? String(contentsOf: logURL, encoding: .utf8)) ?? ""
        try? fm.removeItem(at: logURL)
        try? fm.removeItem(at: work)

        let log = rawLog.replacingOccurrences(of: "\u{001B}\\[[0-9;]*m", with: "", options: .regularExpression)
        let succeeded = code == 0 && fm.fileExists(atPath: output.path)
        return Outcome(code: code, log: log, output: succeeded ? output : nil)
    }
}
