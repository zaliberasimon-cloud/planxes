import Foundation
import Testing
@testable import Planxes

struct ProvisioningProfileTests {
    private let plist = """
    <?xml version="1.0" encoding="UTF-8"?>
    <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
    <plist version="1.0"><dict>
    <key>Name</key><string>Planxes Test</string>
    <key>TeamName</key><string>Simon</string>
    <key>ExpirationDate</key><date>2026-12-19T10:00:00Z</date>
    <key>Entitlements</key><dict>
    <key>com.apple.security.application-groups</key><array><string>group.com.planxes.app</string></array>
    <key>com.apple.developer.healthkit</key><true/>
    </dict>
    </dict></plist>
    """

    @Test func parsesProfileEmbeddedInSignatureBytes() throws {
        var data = Data([0x30, 0x82, 0x0F, 0x00, 0xFF])
        data.append(Data(plist.utf8))
        data.append(Data([0xA0, 0x00, 0x31]))

        let info = try #require(ProvisioningProfile.parse(data))
        #expect(info.name == "Planxes Test")
        #expect(info.teamName == "Simon")
        #expect(info.expirationDate == ISO8601DateFormatter().date(from: "2026-12-19T10:00:00Z"))
        #expect(info.entitlementKeys == ["com.apple.developer.healthkit", "com.apple.security.application-groups"])
        #expect(info.appGroups == ["group.com.planxes.app"])
    }

    @Test func resolvesAppGroupForEachSigningTool() {
        // Sideloadly: unverändert
        #expect(AppGroup.resolve(from: ["group.com.planxes.app"]) == "group.com.planxes.app")
        // Impactor: Team-ID angehängt, dazu eine Standardgruppe pro Bundle
        #expect(AppGroup.resolve(from: ["group.com.planxes.app.SH6LKL8924", "group.com.planxes.app.widgets.SH6LKL8924"])
                == "group.com.planxes.app.SH6LKL8924")
        #expect(AppGroup.resolve(from: ["group.com.planxes.app.widgets.SH6LKL8924", "group.com.planxes.app.SH6LKL8924"])
                == "group.com.planxes.app.SH6LKL8924")
        // Kein Profil (Simulator)
        #expect(AppGroup.resolve(from: []) == "group.com.planxes.app")
    }

    @Test func returnsNilForGarbage() {
        #expect(ProvisioningProfile.parse(Data("kein profil".utf8)) == nil)
        #expect(ProvisioningProfile.parse(Data()) == nil)
    }

    @Test func simulatorHasNoProfile() {
        #expect(ProvisioningProfile.current() == nil)
    }
}
