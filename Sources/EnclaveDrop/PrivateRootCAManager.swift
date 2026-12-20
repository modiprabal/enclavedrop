import Foundation
import CryptoKit
import Security

struct PrivateCAStatus: Equatable {
    let isInstalled: Bool
    let fingerprintSHA256: String
    let createdAt: Date?
    let crtFileURL: URL?
}

enum PrivateCAError: LocalizedError {
    case opensslFailed(String)
    case caNotInstalled
    case invalidGeneratedArtifacts

    var errorDescription: String? {
        switch self {
        case .opensslFailed(let msg):
            return "Personal Root CA OpenSSL operation failed: \(msg)"
        case .caNotInstalled:
            return "Personal Root CA is not installed yet."
        case .invalidGeneratedArtifacts:
            return "Personal Root CA files could not be verified after generation."
        }
    }
}

enum PrivateRootCAManager {
    /// Optional override directory for isolated automated tests so the user's real Application Support folder is untouched.
    static var customStorageDirectory: URL? = nil

    static let keyFilename = "ca-key.pem"
    static let certPEMFilename = "ca-cert.pem"
    static let certCRTFilename = "EnclaveDrop-Personal-CA.crt"

    static func storageDirectory(baseDirectory: URL? = nil) -> URL {
        if let baseDirectory {
            return baseDirectory
        }
        if let customStorageDirectory {
            return customStorageDirectory
        }
        let fm = FileManager.default
        let appSupport = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fm.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support", isDirectory: true)
        return appSupport
            .appendingPathComponent("EnclaveDrop", isDirectory: true)
            .appendingPathComponent("PrivateCA", isDirectory: true)
    }

    static func status(baseDirectory: URL? = nil) -> PrivateCAStatus {
        let fm = FileManager.default
        let dir = storageDirectory(baseDirectory: baseDirectory)
        let keyURL = dir.appendingPathComponent(keyFilename)
        let certPEMURL = dir.appendingPathComponent(certPEMFilename)
        let crtURL = dir.appendingPathComponent(certCRTFilename)

        guard fm.fileExists(atPath: keyURL.path),
              fm.fileExists(atPath: certPEMURL.path),
              fm.fileExists(atPath: crtURL.path),
              let keyData = try? Data(contentsOf: keyURL), !keyData.isEmpty,
              let pemData = try? Data(contentsOf: certPEMURL), !pemData.isEmpty,
              let derData = try? Data(contentsOf: crtURL), !derData.isEmpty else {
            return PrivateCAStatus(
                isInstalled: false,
                fingerprintSHA256: "",
                createdAt: nil,
                crtFileURL: nil
            )
        }

        let digest = SHA256.hash(data: derData)
        let fingerprint = digest
            .prefix(16)
            .map { String(format: "%02X", $0) }
            .joined(separator: ":")

        let attrs = try? fm.attributesOfItem(atPath: certPEMURL.path)
        let createdAt = (attrs?[.creationDate] as? Date) ?? (attrs?[.modificationDate] as? Date)

        return PrivateCAStatus(
            isInstalled: true,
            fingerprintSHA256: fingerprint,
            createdAt: createdAt,
            crtFileURL: crtURL
        )
    }

    @discardableResult
    static func generateOrRotateCA(baseDirectory: URL? = nil) throws -> PrivateCAStatus {
        let fm = FileManager.default
        let dir = storageDirectory(baseDirectory: baseDirectory)

        try fm.createDirectory(
            at: dir,
            withIntermediateDirectories: true,
            attributes: [.posixPermissions: 0o700]
        )
        try fm.setAttributes([.posixPermissions: 0o700], ofItemAtPath: dir.path)

        let stagingDir = fm.temporaryDirectory.appendingPathComponent("enclavedrop-ca-stage-\(UUID().uuidString)", isDirectory: true)
        try fm.createDirectory(
            at: stagingDir,
            withIntermediateDirectories: true,
            attributes: [.posixPermissions: 0o700]
        )
        defer {
            try? fm.removeItem(at: stagingDir)
        }

        let cnfURL = stagingDir.appendingPathComponent("ca-openssl.cnf")
        let stagedKeyURL = stagingDir.appendingPathComponent(keyFilename)
        let stagedCertPEMURL = stagingDir.appendingPathComponent(certPEMFilename)
        let stagedCRTURL = stagingDir.appendingPathComponent(certCRTFilename)

        let caConfig = """
        [req]
        distinguished_name = req_distinguished_name
        x509_extensions = v3_ca
        prompt = no

        [req_distinguished_name]
        CN = EnclaveDrop Personal Root CA
        O = EnclaveDrop Local Trust

        [v3_ca]
        basicConstraints = critical,CA:TRUE,pathlen:0
        keyUsage = critical,keyCertSign,cRLSign
        subjectKeyIdentifier = hash
        authorityKeyIdentifier = keyid:always,issuer
        nameConstraints = critical,permitted;IP:192.168.0.0/255.255.0.0,permitted;IP:10.0.0.0/255.0.0.0,permitted;IP:172.16.0.0/255.240.0.0,permitted;IP:127.0.0.0/255.0.0.0,permitted;DNS:.enclavedrop.local,permitted;DNS:enclavedrop.local
        """
        try caConfig.write(to: cnfURL, atomically: true, encoding: .utf8)

        try runOpenSSL(arguments: [
            "req", "-x509",
            "-newkey", "rsa:2048",
            "-sha256",
            "-days", "3650",
            "-nodes",
            "-config", cnfURL.path,
            "-extensions", "v3_ca",
            "-keyout", stagedKeyURL.path,
            "-out", stagedCertPEMURL.path
        ])

        try fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: stagedKeyURL.path)

        try runOpenSSL(arguments: [
            "x509",
            "-in", stagedCertPEMURL.path,
            "-outform", "DER",
            "-out", stagedCRTURL.path
        ])

        let finalKeyURL = dir.appendingPathComponent(keyFilename)
        let finalCertPEMURL = dir.appendingPathComponent(certPEMFilename)
        let finalCRTURL = dir.appendingPathComponent(certCRTFilename)

        try replaceFile(at: finalKeyURL, with: stagedKeyURL, permissions: 0o600)
        try replaceFile(at: finalCertPEMURL, with: stagedCertPEMURL, permissions: 0o644)
        try replaceFile(at: finalCRTURL, with: stagedCRTURL, permissions: 0o644)
        try fm.setAttributes([.posixPermissions: 0o700], ofItemAtPath: dir.path)

        let currentStatus = status(baseDirectory: baseDirectory)
        guard currentStatus.isInstalled else {
            throw PrivateCAError.invalidGeneratedArtifacts
        }
        return currentStatus
    }

    static func removeCA(baseDirectory: URL? = nil) throws {
        let fm = FileManager.default
        let dir = storageDirectory(baseDirectory: baseDirectory)
        guard fm.fileExists(atPath: dir.path) else { return }

        let managedFiles = [
            keyFilename,
            certPEMFilename,
            certCRTFilename,
            "ca-cert.srl"
        ]
        for name in managedFiles {
            let fileURL = dir.appendingPathComponent(name)
            if fm.fileExists(atPath: fileURL.path) {
                try fm.removeItem(at: fileURL)
            }
        }

        if let remaining = try? fm.contentsOfDirectory(atPath: dir.path), remaining.isEmpty {
            try? fm.removeItem(at: dir)
        }
    }

    static func caCertificateDER(baseDirectory: URL? = nil) -> Data? {
        let crtURL = storageDirectory(baseDirectory: baseDirectory).appendingPathComponent(certCRTFilename)
        guard let data = try? Data(contentsOf: crtURL), !data.isEmpty else {
            return nil
        }
        return data
    }

    @discardableResult
    static func signServerCertificate(
        csrURL: URL,
        extFileURL: URL,
        outCertURL: URL,
        validityDays: Int = 2,
        baseDirectory: URL? = nil
    ) throws -> URL {
        let fm = FileManager.default
        let dir = storageDirectory(baseDirectory: baseDirectory)
        let caKeyURL = dir.appendingPathComponent(keyFilename)
        let caCertURL = dir.appendingPathComponent(certPEMFilename)

        guard fm.fileExists(atPath: caKeyURL.path),
              fm.fileExists(atPath: caCertURL.path) else {
            throw PrivateCAError.caNotInstalled
        }

        let serialHex = randomPositiveSerialHex()
        let clampedDays = max(1, validityDays)

        try runOpenSSL(arguments: [
            "x509", "-req",
            "-in", csrURL.path,
            "-CA", caCertURL.path,
            "-CAkey", caKeyURL.path,
            "-set_serial", "0x\(serialHex)",
            "-days", "\(clampedDays)",
            "-sha256",
            "-extfile", extFileURL.path,
            "-out", outCertURL.path
        ])

        return caCertURL
    }

    private static func replaceFile(at destination: URL, with source: URL, permissions: Int) throws {
        let fm = FileManager.default
        if fm.fileExists(atPath: destination.path) {
            try fm.removeItem(at: destination)
        }
        try fm.moveItem(at: source, to: destination)
        try fm.setAttributes([.posixPermissions: permissions], ofItemAtPath: destination.path)
    }

    private static func randomPositiveSerialHex(byteCount: Int = 16) -> String {
        var bytes = [UInt8](repeating: 0, count: byteCount)
        _ = SecRandomCopyBytes(kSecRandomDefault, byteCount, &bytes)
        // Ensure positive non-zero ASN.1 INTEGER (clear sign bit, ensure top byte non-zero).
        bytes[0] = (bytes[0] & 0x7F) | 0x01
        return bytes.map { String(format: "%02x", $0) }.joined()
    }

    private static func runOpenSSL(arguments: [String]) throws {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/openssl")
        proc.arguments = arguments
        let errPipe = Pipe()
        proc.standardOutput = Pipe()
        proc.standardError = errPipe
        try proc.run()
        proc.waitUntilExit()
        if proc.terminationStatus != 0 {
            let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
            let msg = String(data: errData, encoding: .utf8) ?? "exit \(proc.terminationStatus)"
            throw PrivateCAError.opensslFailed(msg.trimmingCharacters(in: .whitespacesAndNewlines))
        }
    }
}
