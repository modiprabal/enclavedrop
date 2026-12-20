import Foundation
import Security
import Network
import CryptoKit

struct EphemeralTLSIdentity {
    let secIdentity: sec_identity_t
    let fingerprintSHA256: String
    let certificatePEM: Data
    let signedByPrivateCA: Bool

    init(
        secIdentity: sec_identity_t,
        fingerprintSHA256: String,
        certificatePEM: Data,
        signedByPrivateCA: Bool = false
    ) {
        self.secIdentity = secIdentity
        self.fingerprintSHA256 = fingerprintSHA256
        self.certificatePEM = certificatePEM
        self.signedByPrivateCA = signedByPrivateCA
    }
}

enum TLSIdentityError: LocalizedError {
    case opensslFailed(String)
    case pkcs12ImportFailed(OSStatus)
    case secIdentityCreationFailed

    var errorDescription: String? {
        switch self {
        case .opensslFailed(let msg):
            return "Failed to generate ephemeral TLS certificate: \(msg)"
        case .pkcs12ImportFailed(let status):
            return "Failed to load in-memory TLS identity (OSStatus \(status))."
        case .secIdentityCreationFailed:
            return "Failed to wrap SecIdentity for Network TLS."
        }
    }
}

enum TLSIdentityProvider {
    /// Generates a short-lived TLS certificate for the active LAN IP and imports it strictly into memory.
    /// If the Personal Root CA is installed, signs a 2-day leaf certificate with full CA chain; otherwise falls back to self-signed.
    /// Does not modify or touch the user's macOS Keychain.
    static func generateInMemoryIdentity(ipAddress: String) throws -> EphemeralTLSIdentity {
        if PrivateRootCAManager.status().isInstalled {
            if let caSigned = try? generateCASignedInMemoryIdentity(ipAddress: ipAddress) {
                return caSigned
            }
        }
        return try generateSelfSignedInMemoryIdentity(ipAddress: ipAddress)
    }

    private static func makeSubjectAltNameLine(sanitizedIP: String) -> String {
        if sanitizedIP.isEmpty || sanitizedIP == "127.0.0.1" {
            return "IP:127.0.0.1,DNS:session.enclavedrop.local"
        } else {
            return "IP:\(sanitizedIP),IP:127.0.0.1,DNS:session.enclavedrop.local"
        }
    }

    private static func generateCASignedInMemoryIdentity(ipAddress: String) throws -> EphemeralTLSIdentity {
        let fm = FileManager.default
        let tempDir = fm.temporaryDirectory.appendingPathComponent("enclavedrop-tls-ca-\(UUID().uuidString)", isDirectory: true)
        try fm.createDirectory(at: tempDir, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        defer {
            try? fm.removeItem(at: tempDir)
        }

        let keyURL = tempDir.appendingPathComponent("key.pem")
        let csrURL = tempDir.appendingPathComponent("leaf.csr")
        let extURL = tempDir.appendingPathComponent("leaf-ext.cnf")
        let certURL = tempDir.appendingPathComponent("cert.pem")
        let derURL = tempDir.appendingPathComponent("cert.der")
        let p12URL = tempDir.appendingPathComponent("identity.p12")
        let cnfURL = tempDir.appendingPathComponent("openssl-csr.cnf")

        let pass = NetworkUtils.randomURLSafeToken(byteCount: 24)
        let sanitizedIP = ipAddress.filter { $0.isNumber || $0 == "." }
        let sanLine = makeSubjectAltNameLine(sanitizedIP: sanitizedIP)

        let csrConfig = """
        [req]
        distinguished_name = req_distinguished_name
        prompt = no

        [req_distinguished_name]
        CN = session.enclavedrop.local
        O = EnclaveDrop Ephemeral Local Session
        """
        try csrConfig.write(to: cnfURL, atomically: true, encoding: .utf8)

        let leafExtensions = """
        basicConstraints = critical,CA:FALSE
        keyUsage = critical,digitalSignature,keyEncipherment
        extendedKeyUsage = serverAuth
        subjectKeyIdentifier = hash
        authorityKeyIdentifier = keyid,issuer
        subjectAltName = \(sanLine)
        """
        try leafExtensions.write(to: extURL, atomically: true, encoding: .utf8)

        try runProcess(
            executable: "/usr/bin/openssl",
            arguments: [
                "req", "-new",
                "-newkey", "rsa:2048",
                "-nodes",
                "-config", cnfURL.path,
                "-keyout", keyURL.path,
                "-out", csrURL.path
            ]
        )

        let caCertURL = try PrivateRootCAManager.signServerCertificate(
            csrURL: csrURL,
            extFileURL: extURL,
            outCertURL: certURL,
            validityDays: 2
        )

        try runProcess(
            executable: "/usr/bin/openssl",
            arguments: [
                "x509",
                "-in", certURL.path,
                "-outform", "DER",
                "-out", derURL.path
            ]
        )

        try runProcess(
            executable: "/usr/bin/openssl",
            arguments: [
                "pkcs12", "-export",
                "-keypbe", "PBE-SHA1-3DES",
                "-certpbe", "PBE-SHA1-3DES",
                "-macalg", "sha1",
                "-inkey", keyURL.path,
                "-in", certURL.path,
                "-certfile", caCertURL.path,
                "-out", p12URL.path,
                "-passout", "pass:\(pass)"
            ]
        )

        return try importIdentityFromFiles(
            p12URL: p12URL,
            certURL: certURL,
            derURL: derURL,
            passphrase: pass,
            signedByPrivateCA: true
        )
    }

    private static func generateSelfSignedInMemoryIdentity(ipAddress: String) throws -> EphemeralTLSIdentity {
        let fm = FileManager.default
        let tempDir = fm.temporaryDirectory.appendingPathComponent("enclavedrop-tls-\(UUID().uuidString)", isDirectory: true)
        try fm.createDirectory(at: tempDir, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        defer {
            try? fm.removeItem(at: tempDir)
        }

        let keyURL = tempDir.appendingPathComponent("key.pem")
        let certURL = tempDir.appendingPathComponent("cert.pem")
        let derURL = tempDir.appendingPathComponent("cert.der")
        let p12URL = tempDir.appendingPathComponent("identity.p12")
        let cnfURL = tempDir.appendingPathComponent("openssl.cnf")

        let pass = NetworkUtils.randomURLSafeToken(byteCount: 24)
        let sanitizedIP = ipAddress.filter { $0.isNumber || $0 == "." }
        let sanLine = makeSubjectAltNameLine(sanitizedIP: sanitizedIP)

        let opensslConfig = """
        [req]
        distinguished_name = req_distinguished_name
        x509_extensions = v3_req
        prompt = no

        [req_distinguished_name]
        CN = session.enclavedrop.local
        O = EnclaveDrop Ephemeral Local Session

        [v3_req]
        basicConstraints = critical,CA:FALSE
        keyUsage = critical,digitalSignature,keyEncipherment
        extendedKeyUsage = serverAuth
        subjectAltName = \(sanLine)
        """
        try opensslConfig.write(to: cnfURL, atomically: true, encoding: .utf8)

        try runProcess(
            executable: "/usr/bin/openssl",
            arguments: [
                "req", "-x509",
                "-newkey", "rsa:2048",
                "-days", "1",
                "-nodes",
                "-config", cnfURL.path,
                "-extensions", "v3_req",
                "-keyout", keyURL.path,
                "-out", certURL.path
            ]
        )

        try runProcess(
            executable: "/usr/bin/openssl",
            arguments: [
                "x509",
                "-in", certURL.path,
                "-outform", "DER",
                "-out", derURL.path
            ]
        )

        try runProcess(
            executable: "/usr/bin/openssl",
            arguments: [
                "pkcs12", "-export",
                "-keypbe", "PBE-SHA1-3DES",
                "-certpbe", "PBE-SHA1-3DES",
                "-macalg", "sha1",
                "-inkey", keyURL.path,
                "-in", certURL.path,
                "-out", p12URL.path,
                "-passout", "pass:\(pass)"
            ]
        )

        return try importIdentityFromFiles(
            p12URL: p12URL,
            certURL: certURL,
            derURL: derURL,
            passphrase: pass,
            signedByPrivateCA: false
        )
    }

    private static func importIdentityFromFiles(
        p12URL: URL,
        certURL: URL,
        derURL: URL,
        passphrase: String,
        signedByPrivateCA: Bool
    ) throws -> EphemeralTLSIdentity {
        let p12Data = try Data(contentsOf: p12URL)
        let certPEM = try Data(contentsOf: certURL)
        let certDER = try Data(contentsOf: derURL)

        let digest = SHA256.hash(data: certDER)
        let fingerprint = digest
            .prefix(16)
            .map { String(format: "%02X", $0) }
            .joined(separator: ":")

        let options: [String: Any] = [
            kSecImportExportPassphrase as String: passphrase,
            kSecImportToMemoryOnly as String: kCFBooleanTrue!
        ]

        var rawItems: CFArray?
        let status = SecPKCS12Import(p12Data as CFData, options as CFDictionary, &rawItems)
        guard status == errSecSuccess,
              let items = rawItems as? [[String: Any]],
              let first = items.first,
              let identityObj = first[kSecImportItemIdentity as String] else {
            throw TLSIdentityError.pkcs12ImportFailed(status)
        }

        let cfIdentity = identityObj as! SecIdentity

        var leafCertRef: SecCertificate?
        SecIdentityCopyCertificate(cfIdentity, &leafCertRef)
        let leafData = leafCertRef.map { SecCertificateCopyData($0) as Data }

        var extraCerts: [SecCertificate] = []
        if let certChain = first[kSecImportItemCertChain as String] as? [SecCertificate] {
            for cert in certChain {
                let data = SecCertificateCopyData(cert) as Data
                if data != leafData {
                    extraCerts.append(cert)
                }
            }
        }

        let nwIdentityOrNil: sec_identity_t?
        if extraCerts.isEmpty {
            nwIdentityOrNil = sec_identity_create(cfIdentity)
        } else {
            nwIdentityOrNil = sec_identity_create_with_certificates(cfIdentity, extraCerts as CFArray)
        }
        guard let nwIdentity = nwIdentityOrNil else {
            throw TLSIdentityError.secIdentityCreationFailed
        }

        return EphemeralTLSIdentity(
            secIdentity: nwIdentity,
            fingerprintSHA256: fingerprint,
            certificatePEM: certPEM,
            signedByPrivateCA: signedByPrivateCA
        )
    }

    static func makeTLSParameters(identity: EphemeralTLSIdentity, bindIPAddress: String? = nil) -> NWParameters {
        let tlsOptions = NWProtocolTLS.Options()
        sec_protocol_options_set_local_identity(tlsOptions.securityProtocolOptions, identity.secIdentity)
        // Enforce strict TLS 1.3 only for mandatory ephemeral ECDHE Perfect Forward Secrecy
        sec_protocol_options_set_min_tls_protocol_version(tlsOptions.securityProtocolOptions, .TLSv13)
        sec_protocol_options_set_max_tls_protocol_version(tlsOptions.securityProtocolOptions, .TLSv13)

        let tcpOptions = NWProtocolTCP.Options()
        tcpOptions.enableFastOpen = true
        tcpOptions.noDelay = true

        let params = NWParameters(tls: tlsOptions, tcp: tcpOptions)
        params.allowLocalEndpointReuse = false
        if let ip = bindIPAddress?.trimmingCharacters(in: .whitespacesAndNewlines), !ip.isEmpty {
            params.requiredLocalEndpoint = .hostPort(host: NWEndpoint.Host(ip), port: .any)
        }
        return params
    }

    private static func runProcess(executable: String, arguments: [String]) throws {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: executable)
        proc.arguments = arguments
        let errPipe = Pipe()
        proc.standardOutput = Pipe()
        proc.standardError = errPipe
        try proc.run()
        proc.waitUntilExit()
        if proc.terminationStatus != 0 {
            let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
            let msg = String(data: errData, encoding: .utf8) ?? "exit \(proc.terminationStatus)"
            throw TLSIdentityError.opensslFailed(msg.trimmingCharacters(in: .whitespacesAndNewlines))
        }
    }
}
