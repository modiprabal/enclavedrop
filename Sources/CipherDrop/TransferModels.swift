import Foundation

enum TransferDirection: String, Codable {
    case phoneToMac = "Phone -> Mac"
    case macToPhone = "Mac -> Phone"
}

struct SharedMacFile: Identifiable, Equatable, Codable {
    let id: String
    let name: String
    let size: Int64
    let mimeType: String
    let localURL: URL
    let addedAt: Date
    let isPackagedFolderZip: Bool

    init(
        id: String,
        name: String,
        size: Int64,
        mimeType: String,
        localURL: URL,
        addedAt: Date,
        isPackagedFolderZip: Bool = false
    ) {
        self.id = id
        self.name = name
        self.size = size
        self.mimeType = mimeType
        self.localURL = localURL
        self.addedAt = addedAt
        self.isPackagedFolderZip = isPackagedFolderZip
    }
}

struct CompletedTransferItem: Identifiable, Equatable {
    let id: UUID
    let filename: String
    let subfolderLabel: String
    let sizeBytes: Int64
    let direction: TransferDirection
    let sha256Short: String
    let savedURL: URL?
    let timestamp: Date
    let averageSpeedMBps: Double
    let isDuplicateSkipped: Bool

    init(
        id: UUID = UUID(),
        filename: String,
        subfolderLabel: String = "",
        sizeBytes: Int64,
        direction: TransferDirection,
        sha256Short: String,
        savedURL: URL?,
        timestamp: Date = Date(),
        averageSpeedMBps: Double,
        isDuplicateSkipped: Bool = false
    ) {
        self.id = id
        self.filename = filename
        self.subfolderLabel = subfolderLabel
        self.sizeBytes = sizeBytes
        self.direction = direction
        self.sha256Short = sha256Short
        self.savedURL = savedURL
        self.timestamp = timestamp
        self.averageSpeedMBps = averageSpeedMBps
        self.isDuplicateSkipped = isDuplicateSkipped
    }
}

struct ActiveTransferProgress: Equatable {
    let id: String
    let filename: String
    let direction: TransferDirection
    var bytesTransferred: Int64
    let totalBytes: Int64
    var speedMBps: Double

    var fractionCompleted: Double {
        guard totalBytes > 0 else { return 0 }
        return min(1.0, max(0.0, Double(bytesTransferred) / Double(totalBytes)))
    }
}

struct PendingPairingRequest: Equatable {
    let candidateId: String
    let deviceLabel: String
    let clientIP: String
    let verificationCode: String
    let requestedAt: Date
}

struct PairedDeviceSession: Equatable {
    let deviceLabel: String
    let clientIP: String
    let verificationCode: String
    let pairedAt: Date
}
