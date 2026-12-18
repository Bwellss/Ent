import Foundation

/// Read-only summary of a .mobileprovision, pulled from the plist embedded in its CMS wrapper.
struct ProfileInfo {
    let name: String
    let teamName: String
    let teamID: String
    let appID: String
    let expires: Date?
    let kind: String

    var isExpired: Bool {
        if let expires = expires { return expires < Date() }
        return false
    }

    init?(url: URL) {
        guard let data = try? Data(contentsOf: url),
              let start = data.range(of: Data("<?xml".utf8)),
              let end = data.range(of: Data("</plist>".utf8)),
              start.lowerBound < end.upperBound else { return nil }

        let plistData = data.subdata(in: start.lowerBound..<end.upperBound)
        guard let plist = try? PropertyListSerialization.propertyList(from: plistData, options: [], format: nil),
              let dict = plist as? [String: Any] else { return nil }

        name = dict["Name"] as? String ?? "Unnamed profile"
        teamName = dict["TeamName"] as? String ?? "Unknown team"
        teamID = (dict["TeamIdentifier"] as? [String])?.first ?? "?"
        expires = dict["ExpirationDate"] as? Date

        let entitlements = dict["Entitlements"] as? [String: Any]
        appID = entitlements?["application-identifier"] as? String ?? "?"

        if dict["ProvisionsAllDevices"] as? Bool == true {
            kind = "Enterprise (all devices)"
        } else if dict["ProvisionedDevices"] != nil {
            kind = (entitlements?["get-task-allow"] as? Bool == true) ? "Development" : "Ad Hoc"
        } else {
            kind = "App Store"
        }
    }
}
