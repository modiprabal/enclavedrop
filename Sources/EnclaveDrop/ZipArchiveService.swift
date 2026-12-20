import Foundation

enum ZipArchiveError: LocalizedError, Sendable {
    case sourceNotFound(URL)
    case notADirectory(URL)
    case emptyFileList
    case externalSymlinkRejected(String)
    case archiveCreationFailed(exitCode: Int32, details: String)
    case missingArchiveOutput(URL)

    var errorDescription: String? {
        switch self {
        case .sourceNotFound(let url):
            return "Source item does not exist: \(url.lastPathComponent)"
        case .notADirectory(let url):
            return "Expected a folder for packaging: \(url.lastPathComponent)"
        case .emptyFileList:
            return "No shared files are available to bundle into a ZIP archive."
        case .externalSymlinkRejected(let name):
            return "Blocked packaging folder containing external symlink: \(name)"
        case .archiveCreationFailed(let code, let details):
            if details.isEmpty {
                return "macOS ditto failed to build ZIP archive (exit code \(code))."
            }
            return "macOS ditto failed to build ZIP archive (exit code \(code)): \(details)"
        case .missingArchiveOutput(let url):
            return "ZIP archive was not produced at expected path: \(url.lastPathComponent)"
        }
    }
}

/// Ephemeral session ZIP packaging service backed by `/usr/bin/ditto`.
/// Creates folder archives and cached batch bundles inside a `0o700` scratch directory.
final class ZipArchiveService: @unchecked Sendable {
    static let shared = ZipArchiveService()

    private struct BatchFileSignature: Equatable {
        let id: String
        let size: Int64
    }

    private static let scratchDirectoryName = "enclavedrop-zips"
    private static let dittoExecutableURL = URL(fileURLWithPath: "/usr/bin/ditto")

    private static let cacheLock = NSLock()
    private static var cachedSignature: [BatchFileSignature]?
    private static var cachedBundleURL: URL?

    init() {}

    /// Packages a Finder directory into `<scratch>/<UUID>/<FolderName>.zip` with `--keepParent`
    /// so extracting on mobile devices preserves the `<FolderName>/...` root folder cleanly.
    func packageFolderForSharing(folderURL: URL) throws -> URL {
        let fm = FileManager.default
        let standardizedFolder = folderURL.standardizedFileURL

        var isDir: ObjCBool = false
        guard fm.fileExists(atPath: standardizedFolder.path, isDirectory: &isDir) else {
            throw ZipArchiveError.sourceNotFound(standardizedFolder)
        }
        guard isDir.boolValue else {
            throw ZipArchiveError.notADirectory(standardizedFolder)
        }

        try Self.verifyNoExternalSymlinks(inside: standardizedFolder)

        let jobDirectory = try makeUniqueJobDirectory()
        let rawName = standardizedFolder.lastPathComponent
        let sanitizedBase = NetworkUtils.sanitizeFilename(rawName.isEmpty ? "SharedFolder" : rawName)
        let archiveFilename = "\(sanitizedBase).zip"
        let archiveURL = jobDirectory.appendingPathComponent(archiveFilename, isDirectory: false)

        try Self.runDitto(arguments: [
            "-c",
            "-k",
            "--sequesterRsrc",
            "--keepParent",
            standardizedFolder.path,
            archiveURL.path
        ])

        guard fm.fileExists(atPath: archiveURL.path) else {
            throw ZipArchiveError.missingArchiveOutput(archiveURL)
        }
        try? fm.setAttributes([.posixPermissions: NSNumber(value: Int16(0o600))], ofItemAtPath: archiveURL.path)

        return archiveURL
    }

    /// Builds (or returns a cached) single `.zip` bundle for all currently shared Mac files.
    /// Uses hardlinks via `linkItem` with automatic fallback to `copyItem` across volumes,
    /// resolves duplicate filenames safely, and removes the staging directory immediately.
    func buildBatchBundleZip(files: [SharedMacFile]) throws -> URL {
        guard !files.isEmpty else {
            throw ZipArchiveError.emptyFileList
        }

        let fm = FileManager.default
        let signature = files.map { BatchFileSignature(id: $0.id, size: $0.size) }

        Self.cacheLock.lock()
        if let existingSignature = Self.cachedSignature,
           let existingURL = Self.cachedBundleURL,
           existingSignature == signature,
           fm.fileExists(atPath: existingURL.path) {
            Self.cacheLock.unlock()
            return existingURL
        }
        Self.cacheLock.unlock()

        // Serialize archive construction so simultaneous taps share one build and cache update.
        Self.cacheLock.lock()
        defer { Self.cacheLock.unlock() }

        if let existingSignature = Self.cachedSignature,
           let existingURL = Self.cachedBundleURL,
           existingSignature == signature,
           fm.fileExists(atPath: existingURL.path) {
            return existingURL
        }

        let jobDirectory = try makeUniqueJobDirectory()
        let stagingDirectory = jobDirectory.appendingPathComponent("staging", isDirectory: true)
        try fm.createDirectory(
            at: stagingDirectory,
            withIntermediateDirectories: true,
            attributes: [.posixPermissions: NSNumber(value: Int16(0o700))]
        )
        defer {
            try? fm.removeItem(at: stagingDirectory)
        }

        for file in files {
            let sourceURL = file.localURL.standardizedFileURL
            guard fm.fileExists(atPath: sourceURL.path) else {
                throw ZipArchiveError.sourceNotFound(sourceURL)
            }

            let preferredName = file.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? sourceURL.lastPathComponent
                : file.name
            let stagedItemURL = NetworkUtils.uniqueDestinationURL(
                in: stagingDirectory,
                preferredName: preferredName
            )

            do {
                try fm.linkItem(at: sourceURL, to: stagedItemURL)
            } catch {
                try fm.copyItem(at: sourceURL, to: stagedItemURL)
            }
        }

        let timestampFormatter = DateFormatter()
        timestampFormatter.locale = Locale(identifier: "en_US_POSIX")
        timestampFormatter.dateFormat = "yyyyMMdd-HHmmss"
        let timestamp = timestampFormatter.string(from: Date())

        let bundleFilename = "EnclaveDrop-Bundle-\(timestamp).zip"
        let archiveURL = jobDirectory.appendingPathComponent(bundleFilename, isDirectory: false)

        try Self.runDitto(arguments: [
            "-c",
            "-k",
            "--sequesterRsrc",
            stagingDirectory.path,
            archiveURL.path
        ])

        guard fm.fileExists(atPath: archiveURL.path) else {
            throw ZipArchiveError.missingArchiveOutput(archiveURL)
        }
        try? fm.setAttributes([.posixPermissions: NSNumber(value: Int16(0o600))], ofItemAtPath: archiveURL.path)

        Self.cachedSignature = signature
        Self.cachedBundleURL = archiveURL
        return archiveURL
    }

    /// Removes the entire `enclavedrop-zips` temporary folder and invalidates cached bundle pointers.
    func cleanupAllScratchArchives() {
        Self.cacheLock.lock()
        Self.cachedSignature = nil
        Self.cachedBundleURL = nil
        Self.cacheLock.unlock()

        let fm = FileManager.default
        let scratchRoot = Self.scratchRootDirectoryURL()
        if fm.fileExists(atPath: scratchRoot.path) {
            try? fm.removeItem(at: scratchRoot)
        }
    }

    // MARK: - Static Convenience Forwarding

    static func packageFolderForSharing(folderURL: URL) throws -> URL {
        try shared.packageFolderForSharing(folderURL: folderURL)
    }

    static func buildBatchBundleZip(files: [SharedMacFile]) throws -> URL {
        try shared.buildBatchBundleZip(files: files)
    }

    static func cleanupAllScratchArchives() {
        shared.cleanupAllScratchArchives()
    }

    // MARK: - Private Helpers

    private static func scratchRootDirectoryURL() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent(scratchDirectoryName, isDirectory: true)
    }

    private func ensureScratchRootDirectory() throws -> URL {
        let fm = FileManager.default
        let rootURL = Self.scratchRootDirectoryURL()
        let perms: [FileAttributeKey: Any] = [
            .posixPermissions: NSNumber(value: Int16(0o700))
        ]
        if !fm.fileExists(atPath: rootURL.path) {
            try fm.createDirectory(
                at: rootURL,
                withIntermediateDirectories: true,
                attributes: perms
            )
        } else {
            try? fm.setAttributes(perms, ofItemAtPath: rootURL.path)
        }
        let noIndex = rootURL.appendingPathComponent(".metadata_never_index")
        if !fm.fileExists(atPath: noIndex.path) {
            fm.createFile(atPath: noIndex.path, contents: Data(), attributes: [.posixPermissions: NSNumber(value: Int16(0o600))])
        }
        return rootURL
    }

    private static func verifyNoExternalSymlinks(inside rootFolder: URL) throws {
        let fm = FileManager.default
        let resolvedRoot = rootFolder.resolvingSymlinksInPath().standardizedFileURL.path
        let rootPrefix = resolvedRoot.hasSuffix("/") ? resolvedRoot : (resolvedRoot + "/")

        // Check if root itself is a symlink
        if let rootVals = try? rootFolder.resourceValues(forKeys: [.isSymbolicLinkKey]),
           rootVals.isSymbolicLink == true {
            throw ZipArchiveError.externalSymlinkRejected(rootFolder.lastPathComponent)
        }

        guard let enumerator = fm.enumerator(
            at: rootFolder,
            includingPropertiesForKeys: [.isSymbolicLinkKey],
            options: []
        ) else { return }

        for case let itemURL as URL in enumerator {
            if let vals = try? itemURL.resourceValues(forKeys: [.isSymbolicLinkKey]),
               vals.isSymbolicLink == true {
                let targetPath = itemURL.resolvingSymlinksInPath().standardizedFileURL.path
                if targetPath != resolvedRoot && !targetPath.hasPrefix(rootPrefix) {
                    throw ZipArchiveError.externalSymlinkRejected(itemURL.lastPathComponent)
                }
            }
        }
    }

    private func makeUniqueJobDirectory() throws -> URL {
        let rootURL = try ensureScratchRootDirectory()
        let jobURL = rootURL.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(
            at: jobURL,
            withIntermediateDirectories: true,
            attributes: [.posixPermissions: NSNumber(value: Int16(0o700))]
        )
        return jobURL
    }

    private static func runDitto(arguments: [String]) throws {
        let process = Process()
        process.executableURL = dittoExecutableURL
        process.arguments = arguments
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice

        let stderrPipe = Pipe()
        process.standardError = stderrPipe

        try process.run()
        let stderrData = stderrPipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()

        guard process.terminationStatus == 0 else {
            let details = String(data: stderrData, encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            throw ZipArchiveError.archiveCreationFailed(
                exitCode: process.terminationStatus,
                details: details
            )
        }
    }
}
