import Foundation
import Testing
@testable import SideSign

@Suite("GrandSlam App Identity Headers Tests", .serialized)
struct GrandSlamHeadersTests {
    private func sampleAnisetteData(serial: String = "0") -> AnisetteData {
        AnisetteData(
            machineID: "test-mid",
            oneTimePassword: "test-otp",
            localUserID: "0",
            routingInfo: "17106176",
            deviceID: "00000000-0000-0000-0000-000000000000",
            serialNumber: serial,
            clientInfo: "<MacBookPro18,3> <Mac OS X;26.6;25F84> <com.apple.AuthKit/1 (com.apple.akd/1.0)>",
            userAgent: "AuthKit/1 (Macintosh; OS X 26.6) (com.apple.akd/1.0)",
            clientTime: "2026-12-26T00:00:00Z",
            locale: "en_US",
            timeZone: "UTC"
        )
    }

    @Test
    func anisetteV3IdentifierUsesBase64OfSixteenRawBytes() {
        let bytes = Array(UInt8(0)...UInt8(15))
        let encoded = RemoteAnisetteDataProvider.encodedV3Identifier(bytes)
        #expect(encoded == "AAECAwQFBgcICQoLDA0ODw==")
        #expect(Data(base64Encoded: encoded) == Data(bytes))
        #expect(encoded != bytes.map { String(format: "%02x", $0) }.joined())
    }

    @Test
    func anisetteV3IdentifierPreservesHighBitBytes() {
        let bytes = Array(UInt8(240)...UInt8(255))
        let encoded = RemoteAnisetteDataProvider.encodedV3Identifier(bytes)
        #expect(Data(base64Encoded: encoded) == Data(bytes))
        #expect(encoded.count == 24)
    }

    @Test
    func defaultGrandSlamHeadersIncludeAppIdentity() {
        let headers = SideSignHeaders()
        #expect(headers.grandSlam.clientBundleID == "com.SideStore.SideStore")
        #expect(headers.grandSlam.clientAppName == "SideStore")
    }

    @Test
    func legacyGrandSlamJSONDecodesWithAppIdentityDefaults() throws {
        let legacyJSON = """
        {
          "service": "iCloud",
          "headerVersion": "1.0.1",
          "authApp": "com.apple.gs.xcode.auth",
          "userAgent": "AuthKit/1 (Macintosh; OS X 26.6) (com.apple.dt.Xcode/26.0)"
        }
        """
        let decoded = try JSONDecoder().decode(SideSignHeaders.GrandSlam.self, from: Data(legacyJSON.utf8))
        #expect(decoded.service == "iCloud")
        #expect(decoded.clientBundleID == Constants.GrandSlam.clientBundleID)
        #expect(decoded.clientAppName == Constants.GrandSlam.clientAppName)
    }

    @Test
    func requestUsesProvidedSerial() throws {
        UserDefaults.standard.set(false, forKey: "SideSign.iLoaderCompatibilityMode")
        defer { UserDefaults.standard.removeObject(forKey: "SideSign.iLoaderCompatibilityMode") }
        let portal = DeveloperPortal()
        for serial in ["test-serial-A", "test-serial-B", "0"] {
            let request = try portal.makeAuthenticationRequest(
                parameters: ["o": "init", "u": "user@example.com"],
                anisetteData: sampleAnisetteData(serial: serial)
            )
            #expect(request.value(forHTTPHeaderField: "X-Apple-I-SRL-NO") == serial)
        }
    }

    @Test
    func authenticationRequestIncludesDefaultAppIdentityHeaders() throws {
        UserDefaults.standard.set(false, forKey: "SideSign.iLoaderCompatibilityMode")
        defer { UserDefaults.standard.removeObject(forKey: "SideSign.iLoaderCompatibilityMode") }
        let portal = DeveloperPortal()
        let request = try portal.makeAuthenticationRequest(
            parameters: ["o": "init", "u": "user@example.com"],
            anisetteData: sampleAnisetteData()
        )
        #expect(request.url == Constants.URLs.grandSlamAuth)
        #expect(request.value(forHTTPHeaderField: "X-Apple-I-Client-Bundle-Id") == "com.SideStore.SideStore")
        #expect(request.value(forHTTPHeaderField: "X-Apple-Client-App-Name") == "SideStore")
    }

    @Test
    func authenticationRequestRespectsCustomAndEmptyAppIdentityHeaders() throws {
        UserDefaults.standard.set(false, forKey: "SideSign.iLoaderCompatibilityMode")
        defer { UserDefaults.standard.removeObject(forKey: "SideSign.iLoaderCompatibilityMode") }
        let customPortal = DeveloperPortal(
            customHeaders: SideSignHeaders(
                grandSlam: .init(clientBundleID: "com.example.App", clientAppName: "ExampleApp")
            )
        )
        let customRequest = try customPortal.makeAuthenticationRequest(
            parameters: ["o": "complete", "u": "user@example.com"],
            anisetteData: sampleAnisetteData()
        )
        #expect(customRequest.value(forHTTPHeaderField: "X-Apple-I-Client-Bundle-Id") == "com.example.App")
        #expect(customRequest.value(forHTTPHeaderField: "X-Apple-Client-App-Name") == "ExampleApp")

        let omittedPortal = DeveloperPortal(
            customHeaders: SideSignHeaders(
                grandSlam: .init(clientBundleID: "", clientAppName: "")
            )
        )
        let omittedRequest = try omittedPortal.makeAuthenticationRequest(
            parameters: ["o": "init", "u": "user@example.com"],
            anisetteData: sampleAnisetteData()
        )
        #expect(omittedRequest.value(forHTTPHeaderField: "X-Apple-I-Client-Bundle-Id") == nil)
        #expect(omittedRequest.value(forHTTPHeaderField: "X-Apple-Client-App-Name") == nil)
    }
    @Test
    func iLoaderCompatibleRequestMatchesRustReference() throws {
        UserDefaults.standard.set(true, forKey: "SideSign.iLoaderCompatibilityMode")
        defer { UserDefaults.standard.removeObject(forKey: "SideSign.iLoaderCompatibilityMode") }
        let portal = DeveloperPortal()
        let anisette = sampleAnisetteData(serial: "test-serial")
        let cpd = portal.makeClientProvidedData(anisetteData: anisette)
        let expected = ["bootstrap": "true", "icscrec": "true", "pbe": "false", "prkgen": "true", "svct": "iCloud", "loc": "en_US", "capp": "Xcode", "X-Mme-Device-Id": anisette.deviceID, "X-Apple-I-MD": anisette.oneTimePassword, "X-Apple-I-MD-M": anisette.machineID]
        #expect(cpd.count == expected.count)
        for (key, value) in expected { #expect(cpd[key] as? String == value) }
        let request = try portal.makeAuthenticationRequest(parameters: ["o": "init", "cpd": cpd], anisetteData: anisette)
        let headers = ["Accept": "text/x-xml-plist", "X-Apple-Client-App-Name": "Xcode", "X-Apple-I-Client-Bundle-Id": "com.apple.dt.Xcode", "X-Xcode-Version": "27.0 (27A5218g)", "X-Apple-App-Info": "com.apple.gs.xcode.auth", "X-Apple-I-SRL-NO": "C02000000000", "User-Agent": anisette.userAgent]
        for (key, value) in headers { #expect(request.value(forHTTPHeaderField: key) == value) }
        let data = try #require(request.httpBody)
        let plist = try #require(PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
        let body = try #require(plist["Request"] as? [String: Any])
        let actual = try #require(body["cpd"] as? [String: String])
        #expect(actual == expected)
    }

}
