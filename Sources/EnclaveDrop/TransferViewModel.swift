import Foundation
import AppKit
import Combine

@MainActor
final class TransferViewModel: ObservableObject {
    enum ServerState: Equatable {
        case stopped
        case starting
        case listening(port: UInt16)
        case error(String)
    }

    @Published var interfaces: [NetworkInterfaceInfo] = []
    @Published var selectedInterface: NetworkInterfaceInfo?
    @Published var serverState: ServerState = .stopped
    @Published var tlsFingerprint: String = ""
    @Published var signedByPrivateCA: Bool = false
    @Published var privateCAStatus: PrivateCAStatus
    @Published var caErrorMessage: String?

    @Published var pairingURL: String = ""
    @Published var qrImage: NSImage?

    @Published var pendingPairing: PendingPairingRequest?
    @Published var pairedSession: PairedDeviceSession?

    @Published var destinationFolder: URL
    @Published var autoFolderMode: AutoFolderMode {
        didSet {
            UserDefaults.standard.set(autoFolderMode.rawValue, forKey: "EnclaveDropAutoFolderMode")
            syncMediaPreferences()
        }
    }
    @Published var skipDuplicates: Bool {
        didSet {
            UserDefaults.standard.set(skipDuplicates, forKey: "EnclaveDropSkipDuplicates")
            syncMediaPreferences()
        }
    }
    @Published var notificationsEnabled: Bool {
        didSet {
            UserDefaults.standard.set(notificationsEnabled, forKey: "EnclaveDropNotificationsEnabled")
        }
    }
    @Published var blockSpotlightIndexing: Bool {
        didSet {
            UserDefaults.standard.set(blockSpotlightIndexing, forKey: "EnclaveDropBlockSpotlight")
            syncMediaPreferences()
        }
    }
    @Published var folderDropErrorMessage: String?

    @Published var outgoingFiles: [SharedMacFile] = []
    @Published var isPackagingFolder: Bool = false
    @Published var isDropTargeted: Bool = false

    @Published var clipboardMessages: [ClipboardMessage] = []
    @Published var clipboardDraft: String = ""

    @Published var activeTransfer: ActiveTransferProgress?
    @Published var completedTransfers: [CompletedTransferItem] = []

    @Published var autoStopOnIdle: Bool = true

    private var server: HTTPStreamServer?
    private var delegateBridge: ServerDelegateBridge?
    private var currentQRSecret: String = ""
    private var idleTimer: Timer?
    private var lastActivityAt: Date = Date()
    private let idleTimeoutSeconds: TimeInterval = 15 * 60

    // Notification batching so multi-photo bursts emit one clean macOS banner
    private var pendingNotificationCount: Int = 0
    private var pendingNotificationDuplicateCount: Int = 0
    private var latestNotificationFilename: String = ""
    private var latestNotificationURL: URL?
    private var notificationDebounceWorkItem: DispatchWorkItem?

    init() {
        let downloads = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Downloads")
        let defaultDest = downloads.appendingPathComponent("EnclaveDrop", isDirectory: true)
        if let savedPath = UserDefaults.standard.string(forKey: "EnclaveDropDestinationPath"), !savedPath.isEmpty {
            self.destinationFolder = URL(fileURLWithPath: savedPath, isDirectory: true)
        } else {
            self.destinationFolder = defaultDest
        }

        if let savedModeRaw = UserDefaults.standard.string(forKey: "EnclaveDropAutoFolderMode"),
           let parsedMode = AutoFolderMode(rawValue: savedModeRaw) {
            self.autoFolderMode = parsedMode
        } else {
            self.autoFolderMode = .byType
        }

        if UserDefaults.standard.object(forKey: "EnclaveDropSkipDuplicates") != nil {
            self.skipDuplicates = UserDefaults.standard.bool(forKey: "EnclaveDropSkipDuplicates")
        } else {
            self.skipDuplicates = true
        }

        if UserDefaults.standard.object(forKey: "EnclaveDropNotificationsEnabled") != nil {
            self.notificationsEnabled = UserDefaults.standard.bool(forKey: "EnclaveDropNotificationsEnabled")
        } else {
            self.notificationsEnabled = true
        }

        if UserDefaults.standard.object(forKey: "EnclaveDropBlockSpotlight") != nil {
            self.blockSpotlightIndexing = UserDefaults.standard.bool(forKey: "EnclaveDropBlockSpotlight")
        } else {
            self.blockSpotlightIndexing = true
        }

        self.privateCAStatus = PrivateRootCAManager.status()

        MacNotificationService.shared.configureIfBundledApp()
        refreshNetworkInterfaces()
        startIdleWatchdog()
    }

    private func syncMediaPreferences() {
        server?.updateMediaPreferences(
            autoFolderMode: autoFolderMode,
            skipDuplicates: skipDuplicates,
            blockSpotlightIndexing: blockSpotlightIndexing
        )
    }

    func refreshNetworkInterfaces() {
        let found = NetworkUtils.activeIPv4Interfaces()
        interfaces = found
        if let current = selectedInterface, found.contains(current) {
            // Keep existing selection
        } else {
            selectedInterface = found.first
        }
        if case .listening(let port) = serverState {
            rebuildPairingQR(port: port)
        }
    }

    func startSession() {
        refreshNetworkInterfaces()
        guard let iface = selectedInterface else {
            serverState = .error("No active Wi-Fi or Hotspot IPv4 address found. Connect your Mac to local Wi-Fi or your phone's Personal Hotspot.")
            return
        }

        stopSession()
        serverState = .starting
        lastActivityAt = Date()
        privateCAStatus = PrivateRootCAManager.status()

        try? FileManager.default.createDirectory(at: destinationFolder, withIntermediateDirectories: true)
        currentQRSecret = NetworkUtils.randomURLSafeToken(byteCount: 32)

        let srv = HTTPStreamServer(
            destinationDirectory: destinationFolder,
            qrPairingSecret: currentQRSecret,
            mobileHTMLTemplate: MobileWebUI.htmlTemplate
        )
        let bridge = ServerDelegateBridge(viewModel: self)
        self.delegateBridge = bridge
        srv.delegate = bridge
        srv.updateMediaPreferences(
            autoFolderMode: autoFolderMode,
            skipDuplicates: skipDuplicates,
            blockSpotlightIndexing: blockSpotlightIndexing
        )
        srv.updateOutgoingFiles(outgoingFiles)
        self.server = srv
        srv.start(bindIPAddress: iface.address)
    }

    func stopSession() {
        server?.stop()
        server = nil
        delegateBridge = nil
        serverState = .stopped
        tlsFingerprint = ""
        signedByPrivateCA = false
        pairingURL = ""
        qrImage = nil
        pendingPairing = nil
        pairedSession = nil
        activeTransfer = nil
        clipboardMessages = []
    }

    func cleanupOnQuit() {
        stopSession()
        ZipArchiveService.shared.cleanupAllScratchArchives()
    }

    func rotateNewQRSession() {
        lastActivityAt = Date()
        pendingPairing = nil
        pairedSession = nil
        clipboardMessages = []
        currentQRSecret = NetworkUtils.randomURLSafeToken(byteCount: 32)
        server?.rotatePairingSecret(currentQRSecret)
        if case .listening(let port) = serverState {
            rebuildPairingQR(port: port)
        } else {
            startSession()
        }
    }

    func approvePairing() {
        guard let req = pendingPairing, let srv = server else { return }
        lastActivityAt = Date()
        if let session = srv.approvePendingPairing(candidateId: req.candidateId) {
            pairedSession = session
            pendingPairing = nil
            qrImage = nil
            pairingURL = ""
        }
    }

    func rejectPairing() {
        guard let req = pendingPairing else { return }
        server?.rejectPendingPairing(candidateId: req.candidateId)
        pendingPairing = nil
    }

    // MARK: - Personal Local Root CA Management

    func enableOrRotatePersonalCA() {
        caErrorMessage = nil
        do {
            privateCAStatus = try PrivateRootCAManager.generateOrRotateCA()
            if case .listening = serverState {
                startSession()
            }
        } catch {
            caErrorMessage = error.localizedDescription
        }
    }

    func disablePersonalCA() {
        caErrorMessage = nil
        do {
            try PrivateRootCAManager.removeCA()
            privateCAStatus = PrivateRootCAManager.status()
            if case .listening = serverState {
                startSession()
            }
        } catch {
            caErrorMessage = error.localizedDescription
        }
    }

    func revealPersonalCACertificate() {
        if let url = privateCAStatus.crtFileURL {
            revealFileInFinder(url)
        }
    }

    // MARK: - Two-Way Encrypted RAM Clipboard

    func sendClipboardDraft() {
        let trimmed = clipboardDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        lastActivityAt = Date()
        if let srv = server {
            clipboardMessages = srv.postMacClipboard(text: trimmed)
        }
        clipboardDraft = ""
    }

    func sendCurrentMacPasteboard() {
        guard let content = ClipboardVault.readFromMacClipboard() else { return }
        lastActivityAt = Date()
        if let srv = server {
            clipboardMessages = srv.postMacClipboard(text: content)
        }
    }

    func copyMessageToMacPasteboard(_ text: String) {
        ClipboardVault.copyToMacClipboard(text)
    }

    func deleteClipboardMessage(_ id: String) {
        if let srv = server {
            clipboardMessages = srv.deleteClipboardItem(id: id)
        } else {
            clipboardMessages.removeAll { $0.id == id }
        }
    }

    func clearAllClipboard() {
        server?.clearClipboard()
        clipboardMessages = []
    }

    // MARK: - Destination & Outgoing Files / Folder Packaging

    func chooseDestinationFolder() {
        let panel = NSOpenPanel()
        panel.title = "Choose Destination Folder for Incoming Files"
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        panel.directoryURL = destinationFolder

        if panel.runModal() == .OK, let url = panel.url {
            destinationFolder = url
            UserDefaults.standard.set(url.path, forKey: "EnclaveDropDestinationPath")
            try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            server?.updateDestinationDirectory(url)
        }
    }

    func openDestinationInFinder() {
        try? FileManager.default.createDirectory(at: destinationFolder, withIntermediateDirectories: true)
        NSWorkspace.shared.open(destinationFolder)
    }

    func revealFileInFinder(_ url: URL) {
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    func pickOutgoingFiles() {
        let panel = NSOpenPanel()
        panel.title = "Select Mac Files or Folders to Share"
        panel.canChooseDirectories = true
        panel.canChooseFiles = true
        panel.allowsMultipleSelection = true

        if panel.runModal() == .OK {
            addOutgoingFileURLs(panel.urls)
        }
    }

    func addOutgoingFileURLs(_ urls: [URL]) {
        lastActivityAt = Date()
        let fm = FileManager.default
        var directFiles: [URL] = []
        var directoriesToZip: [URL] = []

        for url in urls {
            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: url.path, isDirectory: &isDir) else { continue }
            if isDir.boolValue {
                directoriesToZip.append(url)
            } else {
                directFiles.append(url)
            }
        }

        if !directFiles.isEmpty {
            appendSharedItems(from: directFiles, packagedFolderZip: false)
        }

        if !directoriesToZip.isEmpty {
            isPackagingFolder = true
            folderDropErrorMessage = nil
            Task { [weak self] in
                let outcome: ([URL], String?) = await Task.detached(priority: .userInitiated) {
                    var results: [URL] = []
                    var errText: String?
                    for folderURL in directoriesToZip {
                        do {
                            let zipURL = try ZipArchiveService.shared.packageFolderForSharing(folderURL: folderURL)
                            results.append(zipURL)
                        } catch {
                            errText = error.localizedDescription
                        }
                    }
                    return (results, errText)
                }.value

                guard let self else { return }
                self.isPackagingFolder = false
                self.folderDropErrorMessage = outcome.1
                if !outcome.0.isEmpty {
                    self.appendSharedItems(from: outcome.0, packagedFolderZip: true)
                }
            }
        }
    }

    private func appendSharedItems(from urls: [URL], packagedFolderZip: Bool) {
        let fm = FileManager.default
        var updated = outgoingFiles

        for url in urls {
            if updated.contains(where: { $0.localURL == url }) {
                continue
            }
            let size = (try? fm.attributesOfItem(atPath: url.path)[.size] as? NSNumber)?.int64Value ?? 0
            let name = url.lastPathComponent
            let item = SharedMacFile(
                id: UUID().uuidString,
                name: name,
                size: size,
                mimeType: NetworkUtils.mimeType(for: name),
                localURL: url,
                addedAt: Date(),
                isPackagedFolderZip: packagedFolderZip
            )
            updated.append(item)
        }

        outgoingFiles = updated
        server?.updateOutgoingFiles(updated)
    }

    func removeOutgoingFile(_ id: String) {
        outgoingFiles.removeAll { $0.id == id }
        server?.updateOutgoingFiles(outgoingFiles)
    }

    func clearOutgoingFiles() {
        outgoingFiles.removeAll()
        server?.updateOutgoingFiles([])
        ZipArchiveService.shared.cleanupAllScratchArchives()
    }

    private func rebuildPairingQR(port: UInt16) {
        guard let iface = selectedInterface else { return }
        let urlString = "https://\(iface.address):\(port)/#pair=\(currentQRSecret)"
        pairingURL = urlString
        qrImage = QRCodeGenerator.makeImage(from: urlString, scale: 9)
    }

    private func startIdleWatchdog() {
        idleTimer?.invalidate()
        idleTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                guard self.autoStopOnIdle,
                      case .listening = self.serverState,
                      self.activeTransfer == nil else {
                    return
                }
                if Date().timeIntervalSince(self.lastActivityAt) >= self.idleTimeoutSeconds {
                    self.stopSession()
                }
            }
        }
    }

    // MARK: - Callbacks from Server

    fileprivate func handleServerStarted(port: UInt16, fingerprint: String, signedByPrivateCA: Bool) {
        serverState = .listening(port: port)
        tlsFingerprint = fingerprint
        self.signedByPrivateCA = signedByPrivateCA
        rebuildPairingQR(port: port)
    }

    fileprivate func handleServerFailed(_ message: String) {
        serverState = .error(message)
        qrImage = nil
    }

    fileprivate func handleServerStopped() {
        if case .error = serverState { return }
        serverState = .stopped
    }

    fileprivate func handlePairingRequest(_ request: PendingPairingRequest) {
        lastActivityAt = Date()
        pendingPairing = request
        NSSound(named: NSSound.Name("Glass"))?.play()
        NSApp.activate(ignoringOtherApps: true)
    }

    fileprivate func handleDeviceDisconnected() {
        lastActivityAt = Date()
        pendingPairing = nil
        pairedSession = nil
        clipboardMessages = []
        rotateNewQRSession()
    }

    fileprivate func handleActiveTransfer(_ progress: ActiveTransferProgress?) {
        lastActivityAt = Date()
        activeTransfer = progress
    }

    fileprivate func handleCompletedTransfer(_ item: CompletedTransferItem) {
        lastActivityAt = Date()
        completedTransfers.insert(item, at: 0)

        guard notificationsEnabled, item.direction == .phoneToMac else { return }
        if item.isDuplicateSkipped {
            pendingNotificationDuplicateCount += 1
        } else {
            pendingNotificationCount += 1
        }
        latestNotificationFilename = item.filename
        if let url = item.savedURL {
            latestNotificationURL = url
        }

        notificationDebounceWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            Task { @MainActor in
                guard let self else { return }
                if self.pendingNotificationCount > 0 {
                    MacNotificationService.shared.notifyTransferCompleted(
                        filename: self.latestNotificationFilename,
                        count: self.pendingNotificationCount,
                        savedURL: self.latestNotificationURL,
                        isDuplicateSkipped: false
                    )
                } else if self.pendingNotificationDuplicateCount > 0 {
                    MacNotificationService.shared.notifyTransferCompleted(
                        filename: self.latestNotificationFilename,
                        count: self.pendingNotificationDuplicateCount,
                        savedURL: self.latestNotificationURL,
                        isDuplicateSkipped: true
                    )
                }
                self.pendingNotificationCount = 0
                self.pendingNotificationDuplicateCount = 0
            }
        }
        notificationDebounceWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2, execute: work)
    }

    fileprivate func handleClipboardUpdated(_ messages: [ClipboardMessage]) {
        lastActivityAt = Date()
        clipboardMessages = messages
    }
}

private final class ServerDelegateBridge: HTTPStreamServerDelegate {
    private weak var viewModel: TransferViewModel?

    init(viewModel: TransferViewModel) {
        self.viewModel = viewModel
    }

    func serverDidStart(port: UInt16, fingerprint: String, signedByPrivateCA: Bool) {
        Task { @MainActor [weak viewModel] in
            viewModel?.handleServerStarted(port: port, fingerprint: fingerprint, signedByPrivateCA: signedByPrivateCA)
        }
    }

    func serverDidFail(error: String) {
        Task { @MainActor [weak viewModel] in
            viewModel?.handleServerFailed(error)
        }
    }

    func serverDidStop() {
        Task { @MainActor [weak viewModel] in
            viewModel?.handleServerStopped()
        }
    }

    func serverDidReceivePairingRequest(_ request: PendingPairingRequest) {
        Task { @MainActor [weak viewModel] in
            viewModel?.handlePairingRequest(request)
        }
    }

    func serverDidDisconnectDevice() {
        Task { @MainActor [weak viewModel] in
            viewModel?.handleDeviceDisconnected()
        }
    }

    func serverDidUpdateActiveTransfer(_ progress: ActiveTransferProgress?) {
        Task { @MainActor [weak viewModel] in
            viewModel?.handleActiveTransfer(progress)
        }
    }

    func serverDidCompleteTransfer(_ item: CompletedTransferItem) {
        Task { @MainActor [weak viewModel] in
            viewModel?.handleCompletedTransfer(item)
        }
    }

    func serverDidUpdateClipboard(_ messages: [ClipboardMessage]) {
        Task { @MainActor [weak viewModel] in
            viewModel?.handleClipboardUpdated(messages)
        }
    }
}
