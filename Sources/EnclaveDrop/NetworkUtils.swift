import Foundation
import CryptoKit
import Security
import Darwin

struct NetworkInterfaceInfo: Identifiable, Equatable, Hashable {
    var id: String { "\(name):\(address)" }
    let name: String
    let displayName: String
    let address: String
}

enum NetworkUtils {
    /// Discovers active private IPv4 interfaces on the Mac (Wi-Fi, Hotspot, Bridge).
    static func activeIPv4Interfaces() -> [NetworkInterfaceInfo] {
        var results: [NetworkInterfaceInfo] = []
        var ifaddrPtr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddrPtr) == 0, let firstAddr = ifaddrPtr else {
            return results
        }
        defer { freeifaddrs(ifaddrPtr) }

        var ptr: UnsafeMutablePointer<ifaddrs>? = firstAddr
        while let current = ptr {
            let interface = current.pointee
            let flags = Int32(interface.ifa_flags)
            let isUp = (flags & IFF_UP) == IFF_UP
            let isLoopback = (flags & IFF_LOOPBACK) == IFF_LOOPBACK

            if isUp && !isLoopback, let addr = interface.ifa_addr, addr.pointee.sa_family == UInt8(AF_INET) {
                let name = String(cString: interface.ifa_name)
                if !name.hasPrefix("utun") && !name.hasPrefix("llw") && !name.hasPrefix("awdl") {
                    var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                    let res = getnameinfo(
                        addr,
                        socklen_t(addr.pointee.sa_len),
                        &hostname,
                        socklen_t(hostname.count),
                        nil,
                        0,
                        NI_NUMERICHOST
                    )
                    if res == 0 {
                        let ip = String(cString: hostname)
                        if !ip.hasPrefix("169.254.") {
                            let label: String
                            if name == "en0" {
                                label = "Wi-Fi (\(ip))"
                            } else if name.hasPrefix("bridge") {
                                label = "Mac Hotspot (\(ip))"
                            } else {
                                label = "\(name) (\(ip))"
                            }
                            let info = NetworkInterfaceInfo(name: name, displayName: label, address: ip)
                            if !results.contains(info) {
                                results.append(info)
                            }
                        }
                    }
                }
            }
            ptr = interface.ifa_next
        }

        return results.sorted { lhs, rhs in
            if lhs.name == "en0" { return true }
            if rhs.name == "en0" { return false }
            return lhs.name < rhs.name
        }
    }

    static func randomURLSafeToken(byteCount: Int = 32) -> String {
        var bytes = [UInt8](repeating: 0, count: byteCount)
        _ = SecRandomCopyBytes(kSecRandomDefault, byteCount, &bytes)
        return Data(bytes)
            .base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    static func randomVerificationCode() -> String {
        var value: UInt32 = 0
        _ = SecRandomCopyBytes(kSecRandomDefault, MemoryLayout<UInt32>.size, &value)
        let sixDigits = Int(value % 900_000) + 100_000
        let str = String(sixDigits)
        let prefix = str.prefix(3)
        let suffix = str.suffix(3)
        return "\(prefix)-\(suffix)"
    }

    static func sanitizeFilename(_ raw: String) -> String {
        let decoded = raw.removingPercentEncoding ?? raw
        let lastComponent = (decoded as NSString).lastPathComponent
        let forbiddenBidirectionalAndZeroWidth: Set<UInt32> = [
            0x200B, 0x200C, 0x200D, 0x200E, 0x200F,
            0x202A, 0x202B, 0x202C, 0x202D, 0x202E,
            0x2060, 0x2066, 0x2067, 0x2068, 0x2069,
            0xFEFF
        ]
        let cleanedScalars = lastComponent.unicodeScalars.filter { scalar in
            if CharacterSet.controlCharacters.contains(scalar) { return false }
            if forbiddenBidirectionalAndZeroWidth.contains(scalar.value) { return false }
            if scalar == "/" || scalar == "\\" || scalar == ":" || scalar == "\0" { return false }
            return true
        }
        var cleaned = String(String.UnicodeScalarView(cleanedScalars))
            .trimmingCharacters(in: .whitespacesAndNewlines)
        while cleaned.hasPrefix(".") {
            cleaned.removeFirst()
        }
        if cleaned.isEmpty || cleaned == "." || cleaned == ".." {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.dateFormat = "yyyyMMdd-HHmmss"
            return "EnclaveDrop-File-\(formatter.string(from: Date())).bin"
        }
        // Cap UTF-8 byte length to 180 bytes (preserving extension) to stay safely under APFS 255-byte NAME_MAX
        if cleaned.utf8.count > 180 {
            let ext = (cleaned as NSString).pathExtension
            let base = (cleaned as NSString).deletingPathExtension
            let maxBaseBytes = max(32, 175 - ext.utf8.count)
            var truncatedBase = ""
            var used = 0
            for ch in base {
                let b = String(ch).utf8.count
                if used + b > maxBaseBytes { break }
                truncatedBase.append(ch)
                used += b
            }
            cleaned = ext.isEmpty ? truncatedBase : "\(truncatedBase).\(ext)"
        }
        return cleaned
    }

    static func uniqueDestinationURL(in directory: URL, preferredName: String) -> URL {
        let fm = FileManager.default
        let safeName = sanitizeFilename(preferredName)
        let candidate = directory.appendingPathComponent(safeName)
        if !fm.fileExists(atPath: candidate.path) {
            return candidate
        }

        let ext = candidate.pathExtension
        let base = candidate.deletingPathExtension().lastPathComponent
        var counter = 1
        while true {
            let numberedName = ext.isEmpty ? "\(base) (\(counter))" : "\(base) (\(counter)).\(ext)"
            let nextURL = directory.appendingPathComponent(numberedName)
            if !fm.fileExists(atPath: nextURL.path) {
                return nextURL
            }
            counter += 1
        }
    }

    static func sha256Hex(of fileURL: URL) throws -> String {
        let handle = try FileHandle(forReadingFrom: fileURL)
        defer { try? handle.close() }
        var hasher = SHA256()
        while autoreleasepool(invoking: {
            guard let chunk = try? handle.read(upToCount: 262_144), !chunk.isEmpty else {
                return false
            }
            hasher.update(data: chunk)
            return true
        }) {}
        let digest = hasher.finalize()
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    static func formatBytes(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useBytes, .useKB, .useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: bytes)
    }

    static func mimeType(for filename: String) -> String {
        let ext = (filename as NSString).pathExtension.lowercased()
        switch ext {
        case "jpg", "jpeg": return "image/jpeg"
        case "png": return "image/png"
        case "gif": return "image/gif"
        case "webp": return "image/webp"
        case "heic": return "image/heic"
        case "mp4": return "video/mp4"
        case "mov": return "video/quicktime"
        case "mkv": return "video/x-matroska"
        case "webm": return "video/webm"
        case "mp3": return "audio/mpeg"
        case "m4a": return "audio/mp4"
        case "wav": return "audio/wav"
        case "pdf": return "application/pdf"
        case "zip": return "application/zip"
        case "txt": return "text/plain; charset=utf-8"
        case "json": return "application/json; charset=utf-8"
        default: return "application/octet-stream"
        }
    }
}
