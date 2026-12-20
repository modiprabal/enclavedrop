import AppKit
import AVFoundation
import CoreMedia
import Foundation
import ImageIO

enum AutoFolderMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case flat = "Single Folder"
    case byType = "By Type (Photos, Videos, RAW, Docs)"
    case byMonth = "By Month (YYYY-MM)"

    var id: String { rawValue }

    func targetDirectory(baseDirectory: URL, filename: String, now: Date = Date()) -> URL {
        MediaIntelligenceService.targetDirectory(
            baseDirectory: baseDirectory,
            filename: filename,
            mode: self,
            now: now
        )
    }

    static func targetDirectory(
        baseDirectory: URL,
        filename: String,
        mode: AutoFolderMode,
        now: Date = Date()
    ) -> URL {
        MediaIntelligenceService.targetDirectory(
            baseDirectory: baseDirectory,
            filename: filename,
            mode: mode,
            now: now
        )
    }
    static func categorize(filename: String) -> MediaCategory {
        MediaIntelligenceService.categorize(filename: filename)
    }

    static func supportsThumbnail(filename: String) -> Bool {
        MediaIntelligenceService.supportsThumbnail(filename: filename)
    }
}

enum MediaCategory: String, CaseIterable, Identifiable, Codable, Sendable {
    case photos = "Photos"
    case videos = "Videos"
    case raw = "RAW"
    case audio = "Audio"
    case archives = "Archives"
    case documents = "Documents"

    var id: String { rawValue }

    static func categorize(filename: String) -> MediaCategory {
        MediaIntelligenceService.categorize(filename: filename)
    }

    static func supportsThumbnail(filename: String) -> Bool {
        MediaIntelligenceService.supportsThumbnail(filename: filename)
    }
}

enum MediaIntelligenceService {
    private static let photoExtensions: Set<String> = [
        "jpg", "jpeg", "png", "heic", "heif", "webp", "gif", "avif"
    ]

    private static let videoExtensions: Set<String> = [
        "mp4", "mov", "mkv", "webm", "avi", "3gp", "m4v"
    ]

    private static let rawExtensions: Set<String> = [
        "dng", "arw", "cr2", "nef", "raf"
    ]

    private static let audioExtensions: Set<String> = [
        "mp3", "m4a", "wav", "flac", "aac", "ogg", "opus"
    ]

    private static let archiveExtensions: Set<String> = [
        "zip", "tar", "gz", "7z", "rar", "apk", "apkm", "xapk"
    ]

    private static let imageThumbnailExtensions: Set<String> = [
        "jpg", "jpeg", "png", "heic", "heif", "webp", "gif", "avif",
        "bmp", "tif", "tiff",
        "dng", "arw", "cr2", "nef", "raf"
    ]

    private static let videoThumbnailExtensions: Set<String> = [
        "mp4", "mov", "m4v"
    ]

    static func categorize(filename: String) -> MediaCategory {
        let ext = normalizedExtension(for: filename)
        if photoExtensions.contains(ext) {
            return .photos
        }
        if videoExtensions.contains(ext) {
            return .videos
        }
        if rawExtensions.contains(ext) {
            return .raw
        }
        if audioExtensions.contains(ext) {
            return .audio
        }
        if archiveExtensions.contains(ext) {
            return .archives
        }
        return .documents
    }

    static func targetDirectory(
        baseDirectory: URL,
        filename: String,
        mode: AutoFolderMode,
        now: Date = Date()
    ) -> URL {
        let resolvedDirectory: URL
        switch mode {
        case .flat:
            resolvedDirectory = baseDirectory
        case .byType:
            let category = categorize(filename: filename)
            resolvedDirectory = baseDirectory.appendingPathComponent(category.rawValue, isDirectory: true)
        case .byMonth:
            let monthFolder = monthFolderString(for: now)
            resolvedDirectory = baseDirectory.appendingPathComponent(monthFolder, isDirectory: true)
        }

        try? FileManager.default.createDirectory(
            at: resolvedDirectory,
            withIntermediateDirectories: true,
            attributes: [.posixPermissions: NSNumber(value: Int16(0o700))]
        )
        return resolvedDirectory
    }

    static func supportsThumbnail(filename: String) -> Bool {
        let ext = normalizedExtension(for: filename)
        return imageThumbnailExtensions.contains(ext) || videoThumbnailExtensions.contains(ext)
    }

    fileprivate static func isVideoThumbnailCandidate(filename: String) -> Bool {
        let ext = normalizedExtension(for: filename)
        return videoThumbnailExtensions.contains(ext)
    }

    fileprivate static func isImageThumbnailCandidate(filename: String) -> Bool {
        let ext = normalizedExtension(for: filename)
        return imageThumbnailExtensions.contains(ext)
    }

    private static func normalizedExtension(for filename: String) -> String {
        (filename as NSString).pathExtension.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private static func monthFolderString(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM"
        return formatter.string(from: date)
    }
}

final class DestinationDuplicateIndex: @unchecked Sendable {
    private struct CachedHashEntry {
        let modificationDate: Date?
        let sizeBytes: Int64
        let sha256Hex: String
    }

    private struct PendingRecordedFile {
        let recordedAt: Date
        let sizeBytes: Int64
        let url: URL
    }

    private let lock = NSLock()
    private let maxSubfolderDepth = 2
    private let scanTTL: TimeInterval = 2.0

    private var generation: UInt64 = 0
    private var indexedBasePath: String?
    private var lastScanDate: Date = .distantPast
    private var sizeIndex: [Int64: [URL]] = [:]
    private var hashCache: [URL: CachedHashEntry] = [:]
    private var pendingRecorded: [PendingRecordedFile] = []

    init() {}

    func findExistingDuplicate(in baseDirectory: URL, sizeBytes: Int64, sha256Hex: String) -> URL? {
        guard sizeBytes >= 0 else { return nil }
        let targetHash = sha256Hex.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !targetHash.isEmpty else { return nil }

        let standardizedBase = baseDirectory.standardizedFileURL
        let candidates = candidateURLs(in: standardizedBase, matchingSize: sizeBytes)
        guard !candidates.isEmpty else { return nil }

        let fm = FileManager.default
        for candidate in candidates {
            let standardizedCandidate = candidate.standardizedFileURL
            guard let attrs = try? fm.attributesOfItem(atPath: standardizedCandidate.path),
                  let fileType = attrs[.type] as? FileAttributeType,
                  fileType == .typeRegular,
                  let attrSize = (attrs[.size] as? NSNumber)?.int64Value,
                  attrSize == sizeBytes else {
                continue
            }

            let modDate = attrs[.modificationDate] as? Date

            if let cachedHash = lookupCachedHash(
                for: standardizedCandidate,
                expectedSize: sizeBytes,
                expectedModDate: modDate
            ) {
                if cachedHash == targetHash {
                    return standardizedCandidate
                }
                continue
            }

            guard let computedRawHash = try? NetworkUtils.sha256Hex(of: standardizedCandidate) else {
                continue
            }
            let computedHash = computedRawHash.lowercased()
            storeCachedHash(
                for: standardizedCandidate,
                sizeBytes: sizeBytes,
                modificationDate: modDate,
                sha256Hex: computedHash
            )

            if computedHash == targetHash, fm.fileExists(atPath: standardizedCandidate.path) {
                return standardizedCandidate
            }
        }

        return nil
    }

    func recordSavedFile(url: URL, sizeBytes: Int64, sha256Hex: String) {
        guard sizeBytes >= 0 else { return }
        let normalizedHash = sha256Hex.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !normalizedHash.isEmpty else { return }

        let standardizedURL = url.standardizedFileURL
        let name = standardizedURL.lastPathComponent
        guard !Self.shouldIgnoreEntryName(name) else { return }

        let modDate = (try? FileManager.default.attributesOfItem(atPath: standardizedURL.path))?[.modificationDate] as? Date

        lock.lock()
        defer { lock.unlock() }

        hashCache[standardizedURL] = CachedHashEntry(
            modificationDate: modDate,
            sizeBytes: sizeBytes,
            sha256Hex: normalizedHash
        )

        pendingRecorded.append(
            PendingRecordedFile(recordedAt: Date(), sizeBytes: sizeBytes, url: standardizedURL)
        )
        if let basePath = indexedBasePath, Self.isWithinBasePath(standardizedURL.path, basePath: basePath) {
            appendUnique(standardizedURL, to: &sizeIndex[sizeBytes])
        }
    }

    func invalidateCache() {
        lock.lock()
        defer { lock.unlock() }

        generation &+= 1
        indexedBasePath = nil
        lastScanDate = .distantPast
        sizeIndex.removeAll()
        hashCache.removeAll()
        pendingRecorded.removeAll()
    }

    private func candidateURLs(in baseDirectory: URL, matchingSize sizeBytes: Int64) -> [URL] {
        let basePath = baseDirectory.path
        let now = Date()

        lock.lock()
        let isFresh = (indexedBasePath == basePath) && (now.timeIntervalSince(lastScanDate) <= scanTTL)
        if isFresh {
            let matches = sizeIndex[sizeBytes] ?? []
            lock.unlock()
            return matches
        }
        let scanGeneration = generation
        lock.unlock()

        var scanned: [Int64: [URL]] = [:]
        scanDirectory(baseDirectory, currentDepth: 0, into: &scanned)

        lock.lock()
        defer { lock.unlock() }

        guard generation == scanGeneration else {
            return scanned[sizeBytes] ?? []
        }

        let cutoff = Date().addingTimeInterval(-10.0)
        pendingRecorded.removeAll { $0.recordedAt < cutoff }
        for item in pendingRecorded where Self.isWithinBasePath(item.url.path, basePath: basePath) {
            appendUnique(item.url, to: &scanned[item.sizeBytes])
        }

        indexedBasePath = basePath
        lastScanDate = Date()
        sizeIndex = scanned
        return scanned[sizeBytes] ?? []
    }

    private func scanDirectory(_ directory: URL, currentDepth: Int, into index: inout [Int64: [URL]]) {
        let fm = FileManager.default
        let resourceKeys: Set<URLResourceKey> = [
            .isRegularFileKey,
            .isDirectoryKey,
            .isSymbolicLinkKey,
            .fileSizeKey
        ]

        guard let entries = try? fm.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: Array(resourceKeys),
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else {
            return
        }

        for entry in entries {
            let name = entry.lastPathComponent
            if Self.shouldIgnoreEntryName(name) {
                continue
            }

            guard let values = try? entry.resourceValues(forKeys: resourceKeys) else {
                continue
            }
            if values.isSymbolicLink == true {
                continue
            }

            if values.isRegularFile == true {
                if let fileSize = values.fileSize {
                    let standardized = entry.standardizedFileURL
                    appendUnique(standardized, to: &index[Int64(fileSize)])
                }
            } else if values.isDirectory == true, currentDepth < maxSubfolderDepth {
                scanDirectory(entry, currentDepth: currentDepth + 1, into: &index)
            }
        }
    }

    private func lookupCachedHash(
        for url: URL,
        expectedSize: Int64,
        expectedModDate: Date?
    ) -> String? {
        lock.lock()
        defer { lock.unlock() }

        guard let entry = hashCache[url],
              entry.sizeBytes == expectedSize,
              entry.modificationDate == expectedModDate else {
            return nil
        }
        return entry.sha256Hex
    }

    private func storeCachedHash(
        for url: URL,
        sizeBytes: Int64,
        modificationDate: Date?,
        sha256Hex: String
    ) {
        lock.lock()
        defer { lock.unlock() }

        hashCache[url] = CachedHashEntry(
            modificationDate: modificationDate,
            sizeBytes: sizeBytes,
            sha256Hex: sha256Hex
        )
    }

    private func appendUnique(_ url: URL, to bucket: inout [URL]?) {
        if bucket == nil {
            bucket = [url]
        } else if bucket?.contains(url) == false {
            bucket?.append(url)
        }
    }

    private static func shouldIgnoreEntryName(_ name: String) -> Bool {
        if name.isEmpty || name.hasPrefix(".") {
            return true
        }
        let lower = name.lowercased()
        if lower.hasSuffix(".enclavepart") || lower.hasSuffix(".enclaveresume") {
            return true
        }
        return false
    }

    private static func isWithinBasePath(_ filePath: String, basePath: String) -> Bool {
        let normalizedBase = basePath.hasSuffix("/") ? basePath : (basePath + "/")
        return filePath.hasPrefix(normalizedBase)
    }
}

final class ThumbnailCacheService: @unchecked Sendable {
    private let lock = NSLock()
    private let maxCachedItems = 120
    private var cache: [String: Data] = [:]
    private var accessOrder: [String] = []

    init() {}

    func jpegThumbnail(for file: SharedMacFile, maxPixelSize: Int = 160) -> Data? {
        let clampedPixelSize = max(16, maxPixelSize)

        if let cached = cachedThumbnail(forKey: file.id) {
            return cached
        }

        let filename = file.name.isEmpty ? file.localURL.lastPathComponent : file.name
        guard MediaIntelligenceService.supportsThumbnail(filename: filename),
              FileManager.default.fileExists(atPath: file.localURL.path) else {
            return nil
        }

        let cgImage: CGImage?
        if MediaIntelligenceService.isVideoThumbnailCandidate(filename: filename) {
            cgImage = Self.makeVideoThumbnailCGImage(url: file.localURL, maxPixelSize: clampedPixelSize)
        } else if MediaIntelligenceService.isImageThumbnailCandidate(filename: filename) {
            cgImage = Self.makeImageThumbnailCGImage(url: file.localURL, maxPixelSize: clampedPixelSize)
        } else {
            cgImage = nil
        }

        guard let validCGImage = cgImage,
              let jpegData = Self.encodeJPEG(cgImage: validCGImage, compressionFactor: 0.72) else {
            return nil
        }

        storeThumbnail(jpegData, forKey: file.id)
        return jpegData
    }

    func clear() {
        lock.lock()
        defer { lock.unlock() }

        cache.removeAll()
        accessOrder.removeAll()
    }

    private func cachedThumbnail(forKey key: String) -> Data? {
        lock.lock()
        defer { lock.unlock() }

        guard let data = cache[key] else {
            return nil
        }
        if let index = accessOrder.firstIndex(of: key) {
            accessOrder.remove(at: index)
        }
        accessOrder.append(key)
        return data
    }

    private func storeThumbnail(_ data: Data, forKey key: String) {
        lock.lock()
        defer { lock.unlock() }

        if cache[key] != nil, let existingIndex = accessOrder.firstIndex(of: key) {
            accessOrder.remove(at: existingIndex)
        }
        cache[key] = data
        accessOrder.append(key)

        while cache.count > maxCachedItems, !accessOrder.isEmpty {
            let oldestKey = accessOrder.removeFirst()
            cache.removeValue(forKey: oldestKey)
        }
    }

    private static func makeImageThumbnailCGImage(url: URL, maxPixelSize: Int) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else {
            return nil
        }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    private static func makeVideoThumbnailCGImage(url: URL, maxPixelSize: Int) -> CGImage? {
        let asset = AVURLAsset(url: url)
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: CGFloat(maxPixelSize), height: CGFloat(maxPixelSize))

        let preferredTime = CMTime(seconds: 0.5, preferredTimescale: 600)
        if let frame = generateFrameSynchronously(using: generator, at: preferredTime) {
            return frame
        }
        return generateFrameSynchronously(using: generator, at: .zero)
    }

    private static func generateFrameSynchronously(
        using generator: AVAssetImageGenerator,
        at requestedTime: CMTime
    ) -> CGImage? {
        final class FrameBox: @unchecked Sendable {
            private let lock = NSLock()
            private var storedImage: CGImage?

            func set(_ image: CGImage?) {
                lock.lock()
                storedImage = image
                lock.unlock()
            }

            func get() -> CGImage? {
                lock.lock()
                defer { lock.unlock() }
                return storedImage
            }
        }

        let box = FrameBox()
        let semaphore = DispatchSemaphore(value: 0)
        generator.generateCGImageAsynchronously(for: requestedTime) { cgImage, _, _ in
            box.set(cgImage)
            semaphore.signal()
        }

        let waitResult = semaphore.wait(timeout: .now() + 5.0)
        if waitResult == .timedOut {
            generator.cancelAllCGImageGeneration()
            return nil
        }
        return box.get()
    }

    private static func encodeJPEG(cgImage: CGImage, compressionFactor: CGFloat) -> Data? {
        let bitmapRep = NSBitmapImageRep(cgImage: cgImage)
        return bitmapRep.representation(
            using: .jpeg,
            properties: [.compressionFactor: compressionFactor]
        )
    }
}
