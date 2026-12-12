import Foundation

struct ProvisioningInfo: Equatable, Sendable {
    let name: String?
    let teamName: String?
    let expirationDate: Date?
    let entitlementKeys: [String]
}

/// Liest das eingebettete Provisioning-Profil (von Sideloadly erzeugt).
/// Daraus kennt die App ihr eigenes Ablaufdatum und die tatsächlich erteilten Berechtigungen.
enum ProvisioningProfile {
    static func parse(_ data: Data) -> ProvisioningInfo? {
        guard
            let start = data.range(of: Data("<?xml".utf8)),
            let end = data.range(of: Data("</plist>".utf8), in: start.lowerBound..<data.endIndex)
        else { return nil }

        let plistData = data.subdata(in: start.lowerBound..<end.upperBound)
        guard
            let object = try? PropertyListSerialization.propertyList(from: plistData, format: nil),
            let dict = object as? [String: Any]
        else { return nil }

        let entitlements = dict["Entitlements"] as? [String: Any] ?? [:]
        return ProvisioningInfo(
            name: dict["Name"] as? String,
            teamName: dict["TeamName"] as? String,
            expirationDate: dict["ExpirationDate"] as? Date,
            entitlementKeys: entitlements.keys.sorted()
        )
    }

    static func current(bundle: Bundle = .main) -> ProvisioningInfo? {
        guard
            let url = bundle.url(forResource: "embedded", withExtension: "mobileprovision"),
            let data = try? Data(contentsOf: url)
        else { return nil }
        return parse(data)
    }
}
