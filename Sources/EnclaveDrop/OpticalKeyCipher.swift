import Foundation
import CryptoKit
import Network
import Security

enum OpticalCipherError: LocalizedError {
    case invalidKeyLength
    case invalidBase64Envelope
    case invalidJSONPayload
    case authenticationFailed

    var errorDescription: String? {
        switch self {
        case .invalidKeyLength:
            return "Optical master key must be exactly 32 bytes (256 bits)."
        case .invalidBase64Envelope:
            return "Invalid base64 encrypted envelope."
        case .invalidJSONPayload:
            return "Decrypted payload is not valid JSON."
        case .authenticationFailed:
            return "ChaCha20-Poly1305 authentication tag verification failed."
        }
    }
}

/// Manages the 256-bit out-of-band optical session key (transmitted strictly via QR `#` fragment,
/// never over Wi-Fi) and performs RFC 8439 `ChaCha20-Poly1305` authenticated encryption/decryption
/// via hardware-accelerated Apple `CryptoKit.ChaChaPoly`.
struct OpticalKeyCipher: Sendable {
    let rawKeyData: Data
    let base64URLKey: String
    let keyFingerprintSHA256: String
    private let symmetricKey: SymmetricKey

    init() {
        var bytes = [UInt8](repeating: 0, count: 32)
        _ = SecRandomCopyBytes(kSecRandomDefault, 32, &bytes)
        let data = Data(bytes)
        self.rawKeyData = data
        self.symmetricKey = SymmetricKey(data: data)
        self.base64URLKey = Self.encodeBase64URL(data)
        let digest = SHA256.hash(data: data)
        self.keyFingerprintSHA256 = digest
            .prefix(16)
            .map { String(format: "%02X", $0) }
            .joined(separator: ":")
    }

    init(rawKeyData: Data) throws {
        guard rawKeyData.count == 32 else {
            throw OpticalCipherError.invalidKeyLength
        }
        self.rawKeyData = rawKeyData
        self.symmetricKey = SymmetricKey(data: rawKeyData)
        self.base64URLKey = Self.encodeBase64URL(rawKeyData)
        let digest = SHA256.hash(data: rawKeyData)
        self.keyFingerprintSHA256 = digest
            .prefix(16)
            .map { String(format: "%02X", $0) }
            .joined(separator: ":")
    }

    /// Seals raw bytes into `[12-byte random Nonce || Ciphertext || 16-byte Poly1305 Tag]`.
    func seal(_ plaintext: Data, aad: String) throws -> Data {
        let aadData = Data(aad.utf8)
        let box = try ChaChaPoly.seal(plaintext, using: symmetricKey, authenticating: aadData)
        return box.combined
    }

    /// Verifies the 16-byte Poly1305 authentication tag (including AAD) and decrypts `[Nonce || Ciphertext || Tag]`.
    func open(_ combinedBox: Data, aad: String) throws -> Data {
        guard combinedBox.count >= 28 else {
            throw OpticalCipherError.authenticationFailed
        }
        let aadData = Data(aad.utf8)
        do {
            let box = try ChaChaPoly.SealedBox(combined: combinedBox)
            return try ChaChaPoly.open(box, using: symmetricKey, authenticating: aadData)
        } catch {
            throw OpticalCipherError.authenticationFailed
        }
    }

    /// Seals a JSON dictionary into a base64 string envelope `{"sealed": true, "box": "<base64>"}`.
    func sealJSON(_ object: [String: Any], aad: String) throws -> [String: Any] {
        let jsonBytes = try JSONSerialization.data(withJSONObject: object)
        let sealed = try seal(jsonBytes, aad: aad)
        return [
            "sealed": true,
            "box": sealed.base64EncodedString()
        ]
    }

    /// Opens an incoming JSON body `{"box": "<base64>"}` and parses the authenticated JSON dictionary.
    func openJSONEnvelope(_ envelopeBody: Data, aad: String) throws -> [String: Any] {
        guard let outer = try? JSONSerialization.jsonObject(with: envelopeBody) as? [String: Any],
              let b64 = outer["box"] as? String,
              let combined = Data(base64Encoded: b64) else {
            throw OpticalCipherError.invalidBase64Envelope
        }
        let plaintext = try open(combined, aad: aad)
        guard let inner = try? JSONSerialization.jsonObject(with: plaintext) as? [String: Any] else {
            throw OpticalCipherError.invalidJSONPayload
        }
        return inner
    }

    static func makeSingleInterfaceTCPParameters(bindIPAddress: String? = nil) -> NWParameters {
        let tcpOptions = NWProtocolTCP.Options()
        tcpOptions.enableFastOpen = true
        tcpOptions.noDelay = true

        let params = NWParameters(tls: nil, tcp: tcpOptions)
        params.allowLocalEndpointReuse = false
        if let ip = bindIPAddress?.trimmingCharacters(in: .whitespacesAndNewlines), !ip.isEmpty {
            params.requiredLocalEndpoint = .hostPort(host: NWEndpoint.Host(ip), port: .any)
        }
        return params
    }

    static func encodeBase64URL(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    static func decodeBase64URL(_ str: String) -> Data? {
        var b64 = str
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        let rem = b64.count % 4
        if rem > 0 {
            b64.append(String(repeating: "=", count: 4 - rem))
        }
        return Data(base64Encoded: b64)
    }
}
