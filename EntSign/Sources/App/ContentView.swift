import SwiftUI
import UniformTypeIdentifiers

private enum ImportTarget {
    case p12, provision, ipa
}

struct ContentView: View {
    @StateObject private var model = SignModel()
    @State private var password = ""
    @State private var bundleID = ""
    @State private var importTarget: ImportTarget = .ipa
    @State private var showImporter = false

    var body: some View {
        NavigationStack {
            Form {
                identitySection
                ipaSection
                signSection
                if !model.log.isEmpty {
                    logSection
                }
            }
            .navigationTitle("EntSign")
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [.data]) { result in
                handleImport(result)
            }
            .alert("Problem", isPresented: errorBinding) {
                Button("OK", role: .cancel) { model.errorText = nil }
            } message: {
                Text(model.errorText ?? "")
            }
        }
        .onAppear {
            password = PasswordStore.load() ?? ""
            model.refreshIdentity()
        }
    }

    // MARK: Sections

    private var identitySection: some View {
        Section {
            Button {
                importTarget = .p12
                showImporter = true
            } label: {
                Label("Import .p12 certificate", systemImage: "key")
            }
            Button {
                importTarget = .provision
                showImporter = true
            } label: {
                Label("Import .mobileprovision", systemImage: "doc.badge.gearshape")
            }
            SecureField("p12 password (blank if none)", text: $password)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()

            if let profile = model.profile {
                VStack(alignment: .leading, spacing: 4) {
                    Text(profile.name).font(.headline)
                    Text("\(profile.teamName) (\(profile.teamID))").font(.subheadline)
                    Text("App ID: \(profile.appID)").font(.footnote).foregroundStyle(.secondary)
                    Text(profile.kind).font(.footnote).foregroundStyle(.secondary)
                    if let expires = profile.expires {
                        Text("Expires \(expires.formatted(date: .abbreviated, time: .omitted))")
                            .font(.footnote)
                            .foregroundColor(profile.isExpired ? Color.red : Color.secondary)
                    }
                }
            }
            if model.identityReady {
                Button("Remove saved identity", role: .destructive) {
                    model.resetIdentity()
                    password = ""
                }
            }
        } header: {
            Text("Signing identity")
        } footer: {
            Text("Files and password stay on this device (password in the Keychain). The profile must contain the certificate inside your .p12.")
        }
    }

    private var ipaSection: some View {
        Section {
            Button {
                importTarget = .ipa
                showImporter = true
            } label: {
                Label(model.ipaName.isEmpty ? "Choose IPA" : model.ipaName, systemImage: "app.badge")
            }
            TextField("New bundle ID (optional)", text: $bundleID)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        } header: {
            Text("App")
        } footer: {
            Text("Leave the bundle ID empty to keep the app's own. It must match your profile's App ID (a wildcard profile accepts any).")
        }
    }

    private var signSection: some View {
        Section {
            Button {
                model.sign(password: password, bundleID: bundleID)
            } label: {
                if model.isSigning {
                    HStack {
                        ProgressView()
                        Text("Signing…")
                    }
                } else {
                    Label("Sign", systemImage: "signature")
                }
            }
            .disabled(!model.identityReady || model.ipaURL == nil || model.isSigning)

            if let output = model.outputURL {
                ShareLink(item: output) {
                    Label("Share \(output.lastPathComponent)", systemImage: "square.and.arrow.up")
                }
                Text("Also saved in Files → On My iPhone → EntSign → Signed")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var logSection: some View {
        Section("Log") {
            Text(model.log)
                .font(.system(.footnote, design: .monospaced))
                .textSelection(.enabled)
        }
    }

    // MARK: Helpers

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { model.errorText != nil },
            set: { if !$0 { model.errorText = nil } }
        )
    }

    private func handleImport(_ result: Result<URL, Error>) {
        switch result {
        case .failure(let error):
            model.errorText = error.localizedDescription
        case .success(let url):
            do {
                switch importTarget {
                case .p12: try IdentityStore.importP12(url)
                case .provision: try IdentityStore.importProvision(url)
                case .ipa: try model.selectIPA(url)
                }
                model.refreshIdentity()
            } catch {
                model.errorText = error.localizedDescription
            }
        }
    }
}
