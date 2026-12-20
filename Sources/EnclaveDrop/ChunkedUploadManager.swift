import Foundation
import CryptoKit

struct ResumableUploadStatus: Codable, Equatable {
    let uploadId: String
    let sanitizedFilename: String
    let totalBytes: Int64
    let receivedBytes: Int64
    let recommendedChunkSize: Int64
}

struct FinalizedChunkUpload: Equatable {
    let tempDataFileURL: URL
    let sanitizedFilename: String
    let totalBytes: Int64
    let sha256FullHex: String
    let startedAt: Date
}

enum ChunkUploadError: LocalizedError, Equatable {
    case sessionNotFound
    case offsetMismatch(expected: Int64, got: Int64)
    case sizeExceeded(total: Int64, attempted: Int64)
    case incompleteUpload(received: Int64, expected: Int64)
    case sha256Mismatch(expected: String, actual: String)
    case ioFailure(String)

    var errorDescription: String? {
        switch self {
        case .sessionNotFound:
            return "Resumable upload session was not found on disk."
        case let .offsetMismatch(expected, got):
            return "Chunk byte offset mismatch: expected \(expected), received \(got)."
        case let .sizeExceeded(total, attempted):
            return "Chunk exceeds declared file size of \(total) bytes (attempted \(attempted) bytes)."
        case let .incompleteUpload(received, expected):
            return "Upload is incomplete: received \(received) of \(expected) bytes."
        case let .sha256Mismatch(expected, actual):
            return "SHA-256 integrity check failed: expected \(expected), computed \(actual)."
        case let .ioFailure(detail):
            return "Disk I/O failure during chunked upload: \(detail)"
        }
    }
}

final class OpenChunkWriter {
    let totalFileBytes: Int64
    let sanitizedFilename: String
    let sessionStartedAt: Date
    private(set) var currentFileOffset: Int64

    private let fileHandle: FileHandle
    private let writerLock = NSLock()
    private var isClosed = false

    fileprivate init(
        fileHandle: FileHandle,
        totalFileBytes: Int64,
        sanitizedFilename: String,
        sessionStartedAt: Date,
        initialOffset: Int64
    ) {
        self.fileHandle = fileHandle
        self.totalFileBytes = totalFileBytes
        self.sanitizedFilename = sanitizedFilename
        self.sessionStartedAt = sessionStartedAt
        self.currentFileOffset = initialOffset
    }

    deinit {
        writerLock.lock()
        let shouldClose = !isClosed
        isClosed = true
        writerLock.unlock()
        if shouldClose {
            try? fileHandle.close()
        }
    }

    func write(_ data: Data) throws {
        guard !data.isEmpty else { return }
        writerLock.lock()
        defer { writerLock.unlock() }

        guard !isClosed else {
            throw ChunkUploadError.ioFailure("Attempted to write to a closed chunk writer.")
        }

        let count = Int64(data.count)
        let (nextOffset, overflow) = currentFileOffset.addingReportingOverflow(count)
        if overflow || nextOffset > totalFileBytes {
            let attempted = overflow ? Int64.max : nextOffset
            throw ChunkUploadError.sizeExceeded(total: totalFileBytes, attempted: attempted)
        }

        do {
            try fileHandle.write(contentsOf: data)
            currentFileOffset = nextOffset
        } catch {
            throw ChunkUploadError.ioFailure("Failed writing chunk data: \(error.localizedDescription)")
        }
    }

    func finishChunk() throws -> Int64 {
        writerLock.lock()
        defer { writerLock.unlock() }

        guard !isClosed else {
            return currentFileOffset
        }

        do {
            try fileHandle.synchronize()
            try fileHandle.close()
            isClosed = true
            return currentFileOffset
        } catch {
            isClosed = true
            try? fileHandle.close()
            throw ChunkUploadError.ioFailure("Failed flushing chunk to disk: \(error.localizedDescription)")
        }
    }

    func abortChunk(rollbackToOffset: Int64) {
        writerLock.lock()
        defer { writerLock.unlock() }

        guard !isClosed else { return }
        let safeOffset = max(0, min(totalFileBytes, rollbackToOffset))
        try? fileHandle.truncate(atOffset: UInt64(safeOffset))
        try? fileHandle.synchronize()
        currentFileOffset = safeOffset
        isClosed = true
        try? fileHandle.close()
    }
}

final class ChunkedUploadManager {
    static let stagingDirectoryName = ".enclaveresume"
    static let defaultChunkSize: Int64 = 16 * 1_048_576 // 16 MB
    static let defaultStaleSessionAge: TimeInterval = 24 * 60 * 60 // 24 hours

    let recommendedChunkSize: Int64
    let staleSessionMaxAge: TimeInterval

    private let lock = NSLock()

    private struct ChunkSessionMetadata: Codable {
        let uploadId: String
        let sanitizedFilename: String
        let totalBytes: Int64
        let clientFileKey: String
        let createdAt: Date
        var updatedAt: Date
    }

    init(
        recommendedChunkSize: Int64 = ChunkedUploadManager.defaultChunkSize,
        staleSessionMaxAge: TimeInterval = ChunkedUploadManager.defaultStaleSessionAge
    ) {
        self.recommendedChunkSize = max(65_536, recommendedChunkSize)
        self.staleSessionMaxAge = max(1, staleSessionMaxAge)
    }

    static func deterministicUploadId(
        sanitizedFilename: String,
        totalBytes: Int64,
        clientFileKey: String
    ) -> String {
        let fingerprint = "\(sanitizedFilename)|\(totalBytes)|\(clientFileKey)"
        let digest = SHA256.hash(data: Data(fingerprint.utf8))
        let fullHex = digest.map { String(format: "%02x", $0) }.joined()
        return String(fullHex.prefix(32))
    }

    func beginOrResume(
        filename: String,
        totalBytes: Int64,
        clientFileKey: String,
        destinationDirectory: URL
    ) throws -> ResumableUploadStatus {
        guard totalBytes >= 0 else {
            throw ChunkUploadError.ioFailure("Negative file size (\(totalBytes)) is invalid.")
        }

        lock.lock()
        defer { lock.unlock() }

        purgeStaleSessionsLocked(in: destinationDirectory, olderThan: staleSessionMaxAge)

        let stagingDir = try ensureStagingDirectoryLocked(in: destinationDirectory)
        let sanitized = NetworkUtils.sanitizeFilename(filename)
        let uploadId = Self.deterministicUploadId(
            sanitizedFilename: sanitized,
            totalBytes: totalBytes,
            clientFileKey: clientFileKey
        )

        let partURL = stagingDir.appendingPathComponent("\(uploadId).part", isDirectory: false)
        let metaURL = stagingDir.appendingPathComponent("\(uploadId).json", isDirectory: false)
        let fm = FileManager.default
        let now = Date()

        if fm.fileExists(atPath: partURL.path),
           fm.fileExists(atPath: metaURL.path),
           let existingMeta = readMetadataLocked(at: metaURL),
           existingMeta.totalBytes == totalBytes {
            var diskBytes = try fileSizeOnDiskLocked(at: partURL)
            if diskBytes > totalBytes {
                let handle = try openUpdatingHandleLocked(at: partURL)
                do {
                    try handle.truncate(atOffset: UInt64(totalBytes))
                    try handle.synchronize()
                    try handle.close()
                } catch {
                    try? handle.close()
                    throw ChunkUploadError.ioFailure("Failed truncating oversized partial file: \(error.localizedDescription)")
                }
                diskBytes = totalBytes
            }
            let clampedReceived = max(0, min(totalBytes, diskBytes))
            var refreshedMeta = existingMeta
            refreshedMeta.updatedAt = now
            try writeMetadataLocked(refreshedMeta, to: metaURL)

            return ResumableUploadStatus(
                uploadId: uploadId,
                sanitizedFilename: existingMeta.sanitizedFilename,
                totalBytes: totalBytes,
                receivedBytes: clampedReceived,
                recommendedChunkSize: recommendedChunkSize
            )
        }

        // Start a clean session on disk.
        try? fm.removeItem(at: partURL)
        try? fm.removeItem(at: metaURL)

        let created = fm.createFile(
            atPath: partURL.path,
            contents: Data(),
            attributes: [.posixPermissions: NSNumber(value: Int16(0o600))]
        )
        guard created else {
            throw ChunkUploadError.ioFailure("Could not create partial upload file at \(partURL.lastPathComponent).")
        }

        let metadata = ChunkSessionMetadata(
            uploadId: uploadId,
            sanitizedFilename: sanitized,
            totalBytes: totalBytes,
            clientFileKey: clientFileKey,
            createdAt: now,
            updatedAt: now
        )
        try writeMetadataLocked(metadata, to: metaURL)

        return ResumableUploadStatus(
            uploadId: uploadId,
            sanitizedFilename: sanitized,
            totalBytes: totalBytes,
            receivedBytes: 0,
            recommendedChunkSize: recommendedChunkSize
        )
    }

    func openChunkWriter(
        uploadId: String,
        expectedOffset: Int64,
        chunkLength: Int64,
        destinationDirectory: URL
    ) throws -> OpenChunkWriter {
        lock.lock()
        defer { lock.unlock() }

        guard Self.isSafeUploadId(uploadId) else {
            throw ChunkUploadError.sessionNotFound
        }

        let stagingDir = stagingDirectoryURL(in: destinationDirectory)
        let partURL = stagingDir.appendingPathComponent("\(uploadId).part", isDirectory: false)
        let metaURL = stagingDir.appendingPathComponent("\(uploadId).json", isDirectory: false)
        let fm = FileManager.default

        guard fm.fileExists(atPath: partURL.path),
              fm.fileExists(atPath: metaURL.path),
              var metadata = readMetadataLocked(at: metaURL) else {
            throw ChunkUploadError.sessionNotFound
        }

        let currentSize = try fileSizeOnDiskLocked(at: partURL)
        guard expectedOffset == currentSize else {
            throw ChunkUploadError.offsetMismatch(expected: currentSize, got: expectedOffset)
        }

        guard chunkLength >= 0 else {
            throw ChunkUploadError.ioFailure("Chunk length cannot be negative (\(chunkLength)).")
        }

        let (endOffset, overflow) = expectedOffset.addingReportingOverflow(chunkLength)
        if overflow || endOffset > metadata.totalBytes {
            let attempted = overflow ? Int64.max : endOffset
            throw ChunkUploadError.sizeExceeded(total: metadata.totalBytes, attempted: attempted)
        }

        let handle = try openUpdatingHandleLocked(at: partURL)
        do {
            try handle.seek(toOffset: UInt64(expectedOffset))
        } catch {
            try? handle.close()
            throw ChunkUploadError.ioFailure("Failed seeking partial file to offset \(expectedOffset): \(error.localizedDescription)")
        }

        metadata.updatedAt = Date()
        try? writeMetadataLocked(metadata, to: metaURL)

        return OpenChunkWriter(
            fileHandle: handle,
            totalFileBytes: metadata.totalBytes,
            sanitizedFilename: metadata.sanitizedFilename,
            sessionStartedAt: metadata.createdAt,
            initialOffset: expectedOffset
        )
    }

    func finalize(
        uploadId: String,
        expectedSHA256: String?,
        destinationDirectory: URL
    ) throws -> FinalizedChunkUpload {
        let partURL: URL
        let metaURL: URL
        let stagingDir: URL
        let metadata: ChunkSessionMetadata

        lock.lock()
        do {
            guard Self.isSafeUploadId(uploadId) else {
                lock.unlock()
                throw ChunkUploadError.sessionNotFound
            }

            stagingDir = stagingDirectoryURL(in: destinationDirectory)
            partURL = stagingDir.appendingPathComponent("\(uploadId).part", isDirectory: false)
            metaURL = stagingDir.appendingPathComponent("\(uploadId).json", isDirectory: false)
            let fm = FileManager.default

            guard fm.fileExists(atPath: partURL.path),
                  fm.fileExists(atPath: metaURL.path),
                  let loadedMeta = readMetadataLocked(at: metaURL) else {
                lock.unlock()
                throw ChunkUploadError.sessionNotFound
            }
            metadata = loadedMeta

            let finalDiskBytes = try fileSizeOnDiskLocked(at: partURL)
            if finalDiskBytes < metadata.totalBytes {
                lock.unlock()
                throw ChunkUploadError.incompleteUpload(received: finalDiskBytes, expected: metadata.totalBytes)
            }
            if finalDiskBytes > metadata.totalBytes {
                lock.unlock()
                throw ChunkUploadError.sizeExceeded(total: metadata.totalBytes, attempted: finalDiskBytes)
            }
            lock.unlock()
        } catch {
            throw error
        }

        // Compute streaming full-file SHA-256 outside the lock so concurrent transfers continue smoothly.
        let computedHex: String
        do {
            computedHex = try NetworkUtils.sha256Hex(of: partURL)
        } catch {
            throw ChunkUploadError.ioFailure("Failed computing SHA-256 of completed upload: \(error.localizedDescription)")
        }

        if let trimmedExpected = expectedSHA256?.trimmingCharacters(in: .whitespacesAndNewlines),
           !trimmedExpected.isEmpty {
            if trimmedExpected.lowercased() != computedHex.lowercased() {
                throw ChunkUploadError.sha256Mismatch(
                    expected: trimmedExpected.lowercased(),
                    actual: computedHex.lowercased()
                )
            }
        }

        lock.lock()
        defer { lock.unlock() }

        let fm = FileManager.default
        guard fm.fileExists(atPath: partURL.path) else {
            throw ChunkUploadError.sessionNotFound
        }

        try? fm.removeItem(at: metaURL)
        removeStagingDirectoryIfEmptyLocked(stagingDir)

        return FinalizedChunkUpload(
            tempDataFileURL: partURL,
            sanitizedFilename: metadata.sanitizedFilename,
            totalBytes: metadata.totalBytes,
            sha256FullHex: computedHex,
            startedAt: metadata.createdAt
        )
    }

    func cancelUpload(uploadId: String, destinationDirectory: URL) {
        lock.lock()
        defer { lock.unlock() }

        guard Self.isSafeUploadId(uploadId) else { return }
        let stagingDir = stagingDirectoryURL(in: destinationDirectory)
        let partURL = stagingDir.appendingPathComponent("\(uploadId).part", isDirectory: false)
        let metaURL = stagingDir.appendingPathComponent("\(uploadId).json", isDirectory: false)
        let fm = FileManager.default

        try? fm.removeItem(at: partURL)
        try? fm.removeItem(at: metaURL)
        removeStagingDirectoryIfEmptyLocked(stagingDir)
    }

    func purgeStaleSessions(
        in destinationDirectory: URL,
        olderThan maxAgeSeconds: TimeInterval = ChunkedUploadManager.defaultStaleSessionAge
    ) {
        lock.lock()
        defer { lock.unlock() }
        purgeStaleSessionsLocked(in: destinationDirectory, olderThan: maxAgeSeconds)
    }

    func cleanupStagingDirectoryIfEmpty(in destinationDirectory: URL) {
        lock.lock()
        defer { lock.unlock() }
        let stagingDir = stagingDirectoryURL(in: destinationDirectory)
        removeStagingDirectoryIfEmptyLocked(stagingDir)
    }

    // MARK: - Private Helpers

    private static func isSafeUploadId(_ uploadId: String) -> Bool {
        guard (16...64).contains(uploadId.count) else { return false }
        for scalar in uploadId.unicodeScalars {
            let v = scalar.value
            let isDigit = (v >= 0x30 && v <= 0x39)
            let isLowerHex = (v >= 0x61 && v <= 0x66)
            let isUpperHex = (v >= 0x41 && v <= 0x46)
            if !(isDigit || isLowerHex || isUpperHex) {
                return false
            }
        }
        return true
    }

    private func stagingDirectoryURL(in destinationDirectory: URL) -> URL {
        destinationDirectory.appendingPathComponent(Self.stagingDirectoryName, isDirectory: true)
    }

    private func ensureStagingDirectoryLocked(in destinationDirectory: URL) throws -> URL {
        let fm = FileManager.default
        let stagingDir = stagingDirectoryURL(in: destinationDirectory)
        do {
            if !fm.fileExists(atPath: destinationDirectory.path) {
                try fm.createDirectory(at: destinationDirectory, withIntermediateDirectories: true)
            }
            if !fm.fileExists(atPath: stagingDir.path) {
                try fm.createDirectory(
                    at: stagingDir,
                    withIntermediateDirectories: true,
                    attributes: [.posixPermissions: NSNumber(value: Int16(0o700))]
                )
            } else {
                try? fm.setAttributes(
                    [.posixPermissions: NSNumber(value: Int16(0o700))],
                    ofItemAtPath: stagingDir.path
                )
            }
            let noIndexURL = stagingDir.appendingPathComponent(".metadata_never_index")
            if !fm.fileExists(atPath: noIndexURL.path) {
                fm.createFile(
                    atPath: noIndexURL.path,
                    contents: Data(),
                    attributes: [.posixPermissions: NSNumber(value: Int16(0o600))]
                )
            }
            return stagingDir
        } catch {
            throw ChunkUploadError.ioFailure("Unable to prepare staging folder: \(error.localizedDescription)")
        }
    }

    private func fileSizeOnDiskLocked(at url: URL) throws -> Int64 {
        do {
            let attrs = try FileManager.default.attributesOfItem(atPath: url.path)
            if let num = attrs[.size] as? NSNumber {
                return num.int64Value
            }
            if let size = attrs[.size] as? UInt64 {
                return Int64(clamping: size)
            }
            return 0
        } catch {
            throw ChunkUploadError.ioFailure("Unable to inspect partial upload size: \(error.localizedDescription)")
        }
    }

    private func openUpdatingHandleLocked(at url: URL) throws -> FileHandle {
        do {
            return try FileHandle(forUpdating: url)
        } catch {
            throw ChunkUploadError.ioFailure("Unable to open partial upload for writing: \(error.localizedDescription)")
        }
    }

    private func readMetadataLocked(at url: URL) -> ChunkSessionMetadata? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(ChunkSessionMetadata.self, from: data)
    }

    private func writeMetadataLocked(_ metadata: ChunkSessionMetadata, to url: URL) throws {
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(metadata)
            try data.write(to: url, options: .atomic)
            try? FileManager.default.setAttributes(
                [.posixPermissions: NSNumber(value: Int16(0o600))],
                ofItemAtPath: url.path
            )
        } catch {
            throw ChunkUploadError.ioFailure("Unable to persist session metadata: \(error.localizedDescription)")
        }
    }

    private func purgeStaleSessionsLocked(in destinationDirectory: URL, olderThan maxAgeSeconds: TimeInterval) {
        let fm = FileManager.default
        let stagingDir = stagingDirectoryURL(in: destinationDirectory)
        guard fm.fileExists(atPath: stagingDir.path) else { return }

        guard let entries = try? fm.contentsOfDirectory(
            at: stagingDir,
            includingPropertiesForKeys: [.contentModificationDateKey, .creationDateKey],
            options: []
        ) else {
            return
        }

        let cutoff = Date().addingTimeInterval(-maxAgeSeconds)
        var latestActivityById: [String: Date] = [:]
        var urlsById: [String: [URL]] = [:]
        var otherURLs: [URL] = []

        for entryURL in entries {
            let ext = entryURL.pathExtension.lowercased()
            let modDate = itemTimestamp(for: entryURL) ?? .distantPast
            if ext == "part" || ext == "json" {
                let baseId = entryURL.deletingPathExtension().lastPathComponent
                urlsById[baseId, default: []].append(entryURL)
                if let existing = latestActivityById[baseId] {
                    if modDate > existing {
                        latestActivityById[baseId] = modDate
                    }
                } else {
                    latestActivityById[baseId] = modDate
                }
            } else {
                otherURLs.append(entryURL)
            }
        }

        for (baseId, lastModified) in latestActivityById where lastModified < cutoff {
            for url in urlsById[baseId] ?? [] {
                try? fm.removeItem(at: url)
            }
        }

        for strayURL in otherURLs {
            let modDate = itemTimestamp(for: strayURL) ?? .distantPast
            if modDate < cutoff {
                try? fm.removeItem(at: strayURL)
            }
        }

        removeStagingDirectoryIfEmptyLocked(stagingDir)
    }

    private func itemTimestamp(for url: URL) -> Date? {
        if let values = try? url.resourceValues(forKeys: [.contentModificationDateKey, .creationDateKey]) {
            return values.contentModificationDate ?? values.creationDate
        }
        if let attrs = try? FileManager.default.attributesOfItem(atPath: url.path) {
            return (attrs[.modificationDate] as? Date) ?? (attrs[.creationDate] as? Date)
        }
        return nil
    }

    private func removeStagingDirectoryIfEmptyLocked(_ stagingDir: URL) {
        let fm = FileManager.default
        guard fm.fileExists(atPath: stagingDir.path) else { return }
        if let remaining = try? fm.contentsOfDirectory(atPath: stagingDir.path) {
            let nonMarker = remaining.filter { $0 != ".metadata_never_index" }
            if nonMarker.isEmpty {
                try? fm.removeItem(at: stagingDir)
            }
        }
    }
}
