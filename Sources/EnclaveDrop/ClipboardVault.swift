import Foundation
import AppKit

struct ClipboardMessage: Identifiable, Equatable, Codable, Sendable {
    let id: String
    let text: String
    let sender: String
    let createdAt: Date

    var formattedTime: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: createdAt)
    }
}

/// Thread-safe, strictly in-memory two-way session text/link/clipboard vault.
/// Never persists clipboard contents to disk.
final class ClipboardVault: @unchecked Sendable {
    static let maxBytesPerItem: Int = 262_144
    static let maxMessageCount: Int = 25

    private let lock = NSLock()
    private var messages: [ClipboardMessage] = []

    init() {}

    @discardableResult
    func post(text: String, sender: String) -> ClipboardMessage? {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }

        let boundedText = Self.truncateUTF8(text, maxBytes: Self.maxBytesPerItem)
        guard !boundedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }

        let resolvedSender = sender.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "Mac"
            : sender

        let message = ClipboardMessage(
            id: UUID().uuidString,
            text: boundedText,
            sender: resolvedSender,
            createdAt: Date()
        )

        lock.lock()
        defer { lock.unlock() }

        messages.insert(message, at: 0)
        if messages.count > Self.maxMessageCount {
            messages.removeLast(messages.count - Self.maxMessageCount)
        }
        return message
    }

    func allMessages() -> [ClipboardMessage] {
        lock.lock()
        defer { lock.unlock() }
        return messages
    }

    func delete(id: String) {
        lock.lock()
        defer { lock.unlock() }
        messages.removeAll { $0.id == id }
    }

    func clearAll() {
        lock.lock()
        defer { lock.unlock() }
        messages.removeAll(keepingCapacity: false)
    }

    func toJSONPayload() -> [[String: Any]] {
        let snapshot = allMessages()
        return snapshot.map { message in
            [
                "id": message.id,
                "text": message.text,
                "sender": message.sender,
                "time": message.formattedTime
            ]
        }
    }

    static func copyToMacClipboard(_ text: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
    }

    static func readFromMacClipboard() -> String? {
        guard let content = NSPasteboard.general.string(forType: .string) else {
            return nil
        }
        guard !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }
        return content
    }

    private static func truncateUTF8(_ string: String, maxBytes: Int) -> String {
        if string.utf8.count <= maxBytes {
            return string
        }
        var usedBytes = 0
        var endIndex = string.startIndex
        for index in string.indices {
            let nextIndex = string.index(after: index)
            let charBytes = string[index..<nextIndex].utf8.count
            if usedBytes + charBytes > maxBytes {
                break
            }
            usedBytes += charBytes
            endIndex = nextIndex
        }
        return String(string[..<endIndex])
    }
}
