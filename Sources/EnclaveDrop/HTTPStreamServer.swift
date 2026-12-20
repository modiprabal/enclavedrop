import Foundation
import Network
import CryptoKit

protocol HTTPStreamServerDelegate: AnyObject {
    func serverDidStart(port: UInt16, fingerprint: String, signedByPrivateCA: Bool)
    func serverDidFail(error: String)
    func serverDidStop()
    func serverDidReceivePairingRequest(_ request: PendingPairingRequest)
    func serverDidDisconnectDevice()
    func serverDidUpdateActiveTransfer(_ progress: ActiveTransferProgress?)
    func serverDidCompleteTransfer(_ item: CompletedTransferItem)
    func serverDidUpdateClipboard(_ messages: [ClipboardMessage])
}

extension HTTPStreamServerDelegate {
    func serverDidUpdateClipboard(_ messages: [ClipboardMessage]) {}
}

final class HTTPStreamServer {
    private let queue = DispatchQueue(label: "com.enclavedrop.https-server", qos: .userInitiated)
    private let heavyWorkQueue = DispatchQueue(label: "com.enclavedrop.heavy-io", qos: .userInitiated, attributes: .concurrent)
    private var listener: NWListener?
    private var activeConnections: [ObjectIdentifier: NWConnection] = [:]

    private let maxConcurrentConnections = 24
    private let maxFailedAuthAttemptsPerIP = 5
    private let headerReadTimeoutSeconds: TimeInterval = 15.0
    private let maxSingleUploadBytes: Int64 = 64 * 1_073_741_824 // 64 GB
    private let maxSingleChunkBytes: Int64 = 64 * 1_048_576      // 64 MB

    weak var delegate: HTTPStreamServerDelegate?

    private var destinationDirectory: URL
    private var qrPairingSecret: String
    private var sharedOutgoingFiles: [SharedMacFile] = []
    private var autoFolderMode: AutoFolderMode = .flat
    private var skipDuplicates: Bool = true
    private var blockSpotlightIndexing: Bool = true

    private var boundIPAddress: String = ""
    private var boundPort: UInt16 = 0
    private var expectedHostHeader: String = ""
    private var expectedOriginHeader: String = ""

    let clipboardVault = ClipboardVault()
    private let duplicateIndex = DestinationDuplicateIndex()
    private let thumbnailCache = ThumbnailCacheService()
    private let chunkManager: ChunkedUploadManager

    // Security state (accessed exclusively on `queue`)
    private struct PendingCandidate {
        let candidateId: String
        let sessionCookieSecret: String
        let clientIP: String
        let deviceLabel: String
        let verificationCode: String
        let requestedAt: Date
    }

    private var pendingCandidate: PendingCandidate?
    private var approvedSessionSecret: String?
    private var approvedCSRFToken: String?
    private var approvedDownloadCapability: String?
    private var approvedClientIP: String?
    private var approvedDeviceLabel: String?
    private var pairingLocked: Bool = false
    private var failedAttemptsByIP: [String: Int] = [:]

    private let mobileHTMLTemplate: String
    private var lastActivityTime: Date = Date()

    init(
        destinationDirectory: URL,
        qrPairingSecret: String,
        mobileHTMLTemplate: String,
        recommendedChunkSize: Int64 = ChunkedUploadManager.defaultChunkSize
    ) {
        self.destinationDirectory = destinationDirectory
        self.qrPairingSecret = qrPairingSecret
        self.mobileHTMLTemplate = mobileHTMLTemplate
        self.chunkManager = ChunkedUploadManager(recommendedChunkSize: recommendedChunkSize)
    }

    func start(bindIPAddress: String) {
        queue.async { [weak self] in
            guard let self else { return }
            self.stopInternal(notify: false)

            let trimmedIP = bindIPAddress.trimmingCharacters(in: .whitespacesAndNewlines)
            self.boundIPAddress = trimmedIP
            self.prepareDestinationVaultSecurity(at: self.destinationDirectory, preventSpotlight: self.blockSpotlightIndexing)

            do {
                let identity = try TLSIdentityProvider.generateInMemoryIdentity(ipAddress: trimmedIP)
                let params = TLSIdentityProvider.makeTLSParameters(identity: identity, bindIPAddress: trimmedIP)
                let nwListener = try NWListener(using: params)

                nwListener.stateUpdateHandler = { [weak self] state in
                    guard let self else { return }
                    switch state {
                    case .ready:
                        if let port = nwListener.port?.rawValue {
                            self.boundPort = port
                            self.expectedHostHeader = "\(trimmedIP):\(port)"
                            self.expectedOriginHeader = "https://\(trimmedIP):\(port)"
                            self.delegate?.serverDidStart(
                                port: port,
                                fingerprint: identity.fingerprintSHA256,
                                signedByPrivateCA: identity.signedByPrivateCA
                            )
                        }
                    case .failed(let error):
                        self.delegate?.serverDidFail(error: error.localizedDescription)
                        self.stopInternal(notify: true)
                    case .cancelled:
                        break
                    default:
                        break
                    }
                }

                nwListener.newConnectionHandler = { [weak self] connection in
                    self?.acceptConnection(connection)
                }

                self.listener = nwListener
                nwListener.start(queue: self.queue)
            } catch {
                self.delegate?.serverDidFail(error: error.localizedDescription)
            }
        }
    }

    func stop() {
        queue.async { [weak self] in
            self?.stopInternal(notify: true)
        }
    }

    func updateDestinationDirectory(_ url: URL) {
        queue.async { [weak self] in
            guard let self else { return }
            self.destinationDirectory = url
            self.duplicateIndex.invalidateCache()
            self.prepareDestinationVaultSecurity(at: url, preventSpotlight: self.blockSpotlightIndexing)
        }
    }

    func updateMediaPreferences(autoFolderMode: AutoFolderMode, skipDuplicates: Bool, blockSpotlightIndexing: Bool = true) {
        queue.async { [weak self] in
            guard let self else { return }
            self.autoFolderMode = autoFolderMode
            self.skipDuplicates = skipDuplicates
            self.blockSpotlightIndexing = blockSpotlightIndexing
            self.prepareDestinationVaultSecurity(at: self.destinationDirectory, preventSpotlight: blockSpotlightIndexing)
        }
    }

    func updateOutgoingFiles(_ files: [SharedMacFile]) {
        queue.async { [weak self] in
            self?.sharedOutgoingFiles = files
        }
    }

    @discardableResult
    func postMacClipboard(text: String) -> [ClipboardMessage] {
        _ = clipboardVault.post(text: text, sender: "Mac")
        let snapshot = clipboardVault.allMessages()
        delegate?.serverDidUpdateClipboard(snapshot)
        return snapshot
    }

    func deleteClipboardItem(id: String) -> [ClipboardMessage] {
        clipboardVault.delete(id: id)
        let snapshot = clipboardVault.allMessages()
        delegate?.serverDidUpdateClipboard(snapshot)
        return snapshot
    }

    func clearClipboard() {
        clipboardVault.clearAll()
        delegate?.serverDidUpdateClipboard([])
    }

    func rotatePairingSecret(_ newSecret: String) {
        queue.async { [weak self] in
            guard let self else { return }
            self.qrPairingSecret = newSecret
            self.pendingCandidate = nil
            self.approvedSessionSecret = nil
            self.approvedCSRFToken = nil
            self.approvedDownloadCapability = nil
            self.approvedClientIP = nil
            self.approvedDeviceLabel = nil
            self.pairingLocked = false
            self.failedAttemptsByIP.removeAll()
            self.clipboardVault.clearAll()
            self.delegate?.serverDidUpdateClipboard([])
        }
    }

    func approvePendingPairing(candidateId: String) -> PairedDeviceSession? {
        var result: PairedDeviceSession?
        queue.sync {
            guard let pending = pendingCandidate, pending.candidateId == candidateId else {
                return
            }
            approvedSessionSecret = pending.sessionCookieSecret
            approvedCSRFToken = NetworkUtils.randomURLSafeToken(byteCount: 32)
            approvedDownloadCapability = NetworkUtils.randomURLSafeToken(byteCount: 16)
            approvedClientIP = pending.clientIP
            approvedDeviceLabel = pending.deviceLabel
            pairingLocked = true
            pendingCandidate = nil
            failedAttemptsByIP[pending.clientIP] = 0
            // Burn the used QR secret immediately
            qrPairingSecret = NetworkUtils.randomURLSafeToken(byteCount: 32)
            result = PairedDeviceSession(
                deviceLabel: pending.deviceLabel,
                clientIP: pending.clientIP,
                verificationCode: pending.verificationCode,
                pairedAt: Date()
            )
        }
        return result
    }

    func rejectPendingPairing(candidateId: String) {
        queue.async { [weak self] in
            guard let self, let pending = self.pendingCandidate, pending.candidateId == candidateId else { return }
            self.recordFailedAttempt(for: pending.clientIP)
            self.pendingCandidate = nil
        }
    }

    private func prepareDestinationVaultSecurity(at dir: URL, preventSpotlight: Bool) {
        let fm = FileManager.default
        let perms: [FileAttributeKey: Any] = [.posixPermissions: NSNumber(value: Int16(0o700))]
        if !fm.fileExists(atPath: dir.path) {
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true, attributes: perms)
        } else {
            try? fm.setAttributes(perms, ofItemAtPath: dir.path)
        }

        let noIndexURL = dir.appendingPathComponent(".metadata_never_index")
        if preventSpotlight {
            if !fm.fileExists(atPath: noIndexURL.path) {
                fm.createFile(atPath: noIndexURL.path, contents: Data(), attributes: [.posixPermissions: NSNumber(value: Int16(0o600))])
            }
        } else if fm.fileExists(atPath: noIndexURL.path) {
            try? fm.removeItem(at: noIndexURL)
        }

        sweepOrphanSingleShotPartFiles(in: dir)
    }

    private func sweepOrphanSingleShotPartFiles(in dir: URL) {
        let fm = FileManager.default
        guard let items = try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil, options: []) else {
            return
        }
        for item in items where item.lastPathComponent.hasPrefix(".") && item.lastPathComponent.hasSuffix(".enclavepart") {
            try? fm.removeItem(at: item)
        }
    }

    private func stopInternal(notify: Bool) {
        listener?.cancel()
        listener = nil
        for (_, conn) in activeConnections {
            conn.cancel()
        }
        activeConnections.removeAll()
        pendingCandidate = nil
        approvedSessionSecret = nil
        approvedCSRFToken = nil
        approvedDownloadCapability = nil
        approvedClientIP = nil
        approvedDeviceLabel = nil
        pairingLocked = false
        failedAttemptsByIP.removeAll()
        clipboardVault.clearAll()
        thumbnailCache.clear()
        sweepOrphanSingleShotPartFiles(in: destinationDirectory)
        if notify {
            delegate?.serverDidUpdateClipboard([])
            delegate?.serverDidUpdateActiveTransfer(nil)
            delegate?.serverDidStop()
        }
    }

    private func acceptConnection(_ connection: NWConnection) {
        if activeConnections.count >= maxConcurrentConnections {
            connection.cancel()
            return
        }

        let key = ObjectIdentifier(connection)
        activeConnections[key] = connection
        let clientIP = extractIPAddress(from: connection.endpoint)

        connection.stateUpdateHandler = { [weak self] state in
            switch state {
            case .failed, .cancelled:
                self?.activeConnections.removeValue(forKey: key)
            default:
                break
            }
        }

        connection.start(queue: queue)
        readNextHTTPRequest(on: connection, clientIP: clientIP, carryOverBuffer: Data())
    }

    private func extractIPAddress(from endpoint: NWEndpoint) -> String {
        switch endpoint {
        case .hostPort(let host, _):
            let raw = "\(host)"
            if let percentIdx = raw.firstIndex(of: "%") {
                return String(raw[..<percentIdx])
            }
            return raw
        default:
            return "unknown"
        }
    }

    // MARK: - HTTP Request Reader & Hardened Parser

    private struct HTTPRequestHead {
        let method: String
        let target: String
        let path: String
        let query: [String: String]
        let headers: [String: String]
        let cookies: [String: String]
        let contentLength: Int64
    }

    private func readNextHTTPRequest(on connection: NWConnection, clientIP: String, carryOverBuffer: Data) {
        var headerBuffer = carryOverBuffer
        let delimiter = Data([0x0D, 0x0A, 0x0D, 0x0A]) // \r\n\r\n
        let maxHeaderBytes = 16_384

        var headerDeadline: DispatchWorkItem?
        let armDeadline = { [weak self, weak connection] in
            guard let self else { return }
            let item = DispatchWorkItem { [weak connection] in
                connection?.cancel()
            }
            headerDeadline = item
            self.queue.asyncAfter(deadline: .now() + self.headerReadTimeoutSeconds, execute: item)
        }

        func cancelDeadline() {
            headerDeadline?.cancel()
            headerDeadline = nil
        }

        func checkHeaderBuffer() -> Bool {
            if let range = headerBuffer.range(of: delimiter) {
                cancelDeadline()
                let headData = headerBuffer.subdata(in: 0..<range.lowerBound)
                let initialBody = headerBuffer.subdata(in: range.upperBound..<headerBuffer.count)
                guard let head = parseHTTPHead(from: headData) else {
                    sendSimpleResponse(
                        on: connection,
                        status: "400 Bad Request",
                        contentType: "application/json; charset=utf-8",
                        body: Data("{\"error\":\"Malformed or disallowed HTTP header\"}".utf8),
                        closeAfter: true
                    )
                    return true
                }
                routeRequest(head: head, initialBody: initialBody, on: connection, clientIP: clientIP)
                return true
            }
            if headerBuffer.count > maxHeaderBytes {
                cancelDeadline()
                sendSimpleResponse(
                    on: connection,
                    status: "431 Request Header Fields Too Large",
                    contentType: "application/json; charset=utf-8",
                    body: Data("{\"error\":\"Headers too large\"}".utf8),
                    closeAfter: true
                )
                return true
            }
            return false
        }

        if checkHeaderBuffer() { return }
        armDeadline()

        func receiveMoreHeaders() {
            connection.receive(minimumIncompleteLength: 1, maximumLength: 8_192) { [weak self] data, _, isComplete, error in
                guard self != nil else {
                    cancelDeadline()
                    return
                }
                if let data, !data.isEmpty {
                    headerBuffer.append(data)
                    if checkHeaderBuffer() {
                        return
                    }
                }
                if isComplete || error != nil {
                    cancelDeadline()
                    connection.cancel()
                    return
                }
                receiveMoreHeaders()
            }
        }

        receiveMoreHeaders()
    }

    private func parseHTTPHead(from data: Data) -> HTTPRequestHead? {
        guard let raw = String(data: data, encoding: .utf8) else { return nil }
        let lines = raw.components(separatedBy: "\r\n")
        guard let requestLine = lines.first else { return nil }
        let parts = requestLine.split(separator: " ", omittingEmptySubsequences: true)
        guard parts.count == 3, parts[2].hasPrefix("HTTP/1.") else { return nil }

        let method = String(parts[0]).uppercased()
        let target = String(parts[1])
        guard target.hasPrefix("/") else { return nil }

        let path: String
        var query: [String: String] = [:]
        if let qIdx = target.firstIndex(of: "?") {
            path = String(target[..<qIdx])
            let queryStr = String(target[target.index(after: qIdx)...])
            for item in queryStr.split(separator: "&") {
                let kv = item.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
                if kv.count == 2 {
                    let k = String(kv[0]).removingPercentEncoding ?? String(kv[0])
                    let v = String(kv[1]).removingPercentEncoding ?? String(kv[1])
                    query[k] = v
                }
            }
        } else {
            path = target
        }

        var headers: [String: String] = [:]
        var sawContentLength = false
        for line in lines.dropFirst() {
            guard !line.isEmpty else { continue }
            guard let colon = line.firstIndex(of: ":") else { return nil }
            let key = line[..<colon].trimmingCharacters(in: .whitespaces).lowercased()
            let val = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)

            // Block Transfer-Encoding to eliminate HTTP request smuggling completely
            if key == "transfer-encoding" {
                return nil
            }
            // Reject duplicate Content-Length headers
            if key == "content-length" {
                if sawContentLength { return nil }
                sawContentLength = true
            }
            headers[key] = val
        }

        let contentLength: Int64
        if let clRaw = headers["content-length"] {
            guard !clRaw.isEmpty, clRaw.allSatisfy({ $0.isASCII && $0.isNumber }),
                  let parsed = Int64(clRaw), parsed >= 0 else {
                return nil
            }
            contentLength = parsed
        } else {
            contentLength = 0
        }

        var cookies: [String: String] = [:]
        if let cookieHeader = headers["cookie"] {
            for pair in cookieHeader.split(separator: ";") {
                let kv = pair.split(separator: "=", maxSplits: 1)
                if kv.count == 2 {
                    let k = kv[0].trimmingCharacters(in: .whitespaces)
                    let v = kv[1].trimmingCharacters(in: .whitespaces)
                    cookies[k] = v
                }
            }
        }

        return HTTPRequestHead(
            method: method,
            target: target,
            path: path,
            query: query,
            headers: headers,
            cookies: cookies,
            contentLength: contentLength
        )
    }

    // MARK: - Host, Origin, Fetch Metadata, Rate Limit & CSRF Checks

    private func isIPBanned(_ clientIP: String) -> Bool {
        return (failedAttemptsByIP[clientIP] ?? 0) >= maxFailedAuthAttemptsPerIP
    }

    private func recordFailedAttempt(for clientIP: String) {
        failedAttemptsByIP[clientIP, default: 0] += 1
    }

    private func passesHostAndOriginValidation(_ head: HTTPRequestHead) -> Bool {
        guard !expectedHostHeader.isEmpty else { return false }
        guard let host = head.headers["host"]?.lowercased(),
              host == expectedHostHeader.lowercased() else {
            return false
        }
        if head.method == "POST", let origin = head.headers["origin"]?.lowercased() {
            if origin != expectedOriginHeader.lowercased() {
                return false
            }
        }
        return true
    }

    private func passesFetchMetadataIsolation(_ head: HTTPRequestHead) -> Bool {
        guard let site = head.headers["sec-fetch-site"]?.lowercased() else {
            return true
        }
        if site == "same-origin" || site == "none" {
            return true
        }
        if site == "cross-site" && head.method == "GET" && head.path == "/" {
            let mode = head.headers["sec-fetch-mode"]?.lowercased() ?? ""
            if mode == "navigate" { return true }
        }
        return false
    }

    private func isAuthorizedSession(_ head: HTTPRequestHead, clientIP: String) -> Bool {
        guard let expectedSecret = approvedSessionSecret,
              let expectedIP = approvedClientIP else {
            return false
        }
        guard clientIP == expectedIP else {
            return false
        }
        guard let cookieVal = head.cookies["__Host-enclavedrop_session"] else {
            return false
        }
        return constantTimeEquals(cookieVal, expectedSecret)
    }

    private func isAuthorizedMutation(_ head: HTTPRequestHead, clientIP: String) -> Bool {
        guard isAuthorizedSession(head, clientIP: clientIP),
              let expectedCSRF = approvedCSRFToken,
              let submittedCSRF = head.headers["x-enclavedrop-csrf"] else {
            return false
        }
        return constantTimeEquals(submittedCSRF, expectedCSRF)
    }

    private func isAuthorizedDownload(_ head: HTTPRequestHead, clientIP: String) -> Bool {
        guard isAuthorizedSession(head, clientIP: clientIP),
              let expectedCap = approvedDownloadCapability else {
            return false
        }
        if let queryCap = head.query["dl"], constantTimeEquals(queryCap, expectedCap) {
            return true
        }
        if let expectedCSRF = approvedCSRFToken,
           let headerCSRF = head.headers["x-enclavedrop-csrf"],
           constantTimeEquals(headerCSRF, expectedCSRF) {
            return true
        }
        return false
    }

    private func isPendingSession(_ head: HTTPRequestHead, clientIP: String) -> Bool {
        guard let pending = pendingCandidate, pending.clientIP == clientIP,
              let cookieVal = head.cookies["__Host-enclavedrop_session"] else {
            return false
        }
        return constantTimeEquals(cookieVal, pending.sessionCookieSecret)
    }

    private func rejectUnauthorized(on connection: NWConnection, clientIP: String, message: String) {
        recordFailedAttempt(for: clientIP)
        sendJSON(on: connection, status: "403 Forbidden", payload: ["error": message], closeAfter: true)
    }

    private func routeRequest(head: HTTPRequestHead, initialBody: Data, on connection: NWConnection, clientIP: String) {
        lastActivityTime = Date()

        if isIPBanned(clientIP) {
            sendJSON(
                on: connection,
                status: "429 Too Many Requests",
                payload: ["error": "IP address locked out for this session after repeated failed authorization attempts"],
                closeAfter: true
            )
            return
        }

        guard passesHostAndOriginValidation(head) else {
            recordFailedAttempt(for: clientIP)
            sendJSON(
                on: connection,
                status: "421 Misdirected Request",
                payload: ["error": "Host or Origin header mismatch blocked (DNS rebinding / cross-origin defense)"],
                closeAfter: true
            )
            return
        }

        guard passesFetchMetadataIsolation(head) else {
            recordFailedAttempt(for: clientIP)
            sendJSON(on: connection, status: "403 Forbidden", payload: ["error": "Cross-site request blocked by Fetch Metadata policy"], closeAfter: true)
            return
        }

        switch (head.method, head.path) {
        case ("GET", "/"):
            serveMobileAppHTML(on: connection)

        case ("GET", "/favicon.ico"):
            sendSimpleResponse(on: connection, status: "204 No Content", contentType: "text/plain", body: Data(), closeAfter: false) { [weak self] in
                self?.readNextHTTPRequest(on: connection, clientIP: clientIP, carryOverBuffer: Data())
            }

        case ("GET", "/icon.svg"):
            sendSimpleResponse(
                on: connection,
                status: "200 OK",
                contentType: "image/svg+xml; charset=utf-8",
                extraHeaders: ["Cross-Origin-Resource-Policy": "same-origin"],
                body: Data(MobileWebUI.iconSVG.utf8),
                closeAfter: false
            ) { [weak self] in
                self?.readNextHTTPRequest(on: connection, clientIP: clientIP, carryOverBuffer: Data())
            }

        case ("GET", "/api/ca.crt"):
            handlePersonalCADownload(head: head, on: connection, clientIP: clientIP)

        case ("POST", "/api/pair"):
            handlePairRequest(head: head, initialBody: initialBody, on: connection, clientIP: clientIP)

        case ("GET", "/api/status"):
            handleStatusRequest(head: head, on: connection, clientIP: clientIP)

        case ("POST", "/api/disconnect"):
            handleDisconnectRequest(head: head, initialBody: initialBody, on: connection, clientIP: clientIP)

        case ("POST", "/api/clipboard"):
            handlePostClipboard(head: head, initialBody: initialBody, on: connection, clientIP: clientIP)

        case ("POST", "/api/clipboard/clear"):
            handleClearClipboard(head: head, initialBody: initialBody, on: connection, clientIP: clientIP)

        case ("POST", "/api/check-duplicate"):
            handlePreCheckDuplicate(head: head, initialBody: initialBody, on: connection, clientIP: clientIP)

        case ("POST", "/api/upload"):
            handleStreamingUpload(head: head, initialBody: initialBody, on: connection, clientIP: clientIP)

        case ("POST", "/api/upload/init"):
            handleChunkUploadInit(head: head, initialBody: initialBody, on: connection, clientIP: clientIP)

        case ("POST", "/api/upload/chunk"):
            handleChunkUploadAppend(head: head, initialBody: initialBody, on: connection, clientIP: clientIP)

        case ("POST", "/api/upload/complete"):
            handleChunkUploadComplete(head: head, initialBody: initialBody, on: connection, clientIP: clientIP)

        case ("POST", "/api/upload/cancel"):
            handleChunkUploadCancel(head: head, initialBody: initialBody, on: connection, clientIP: clientIP)

        case ("GET", "/api/download-all.zip"):
            handleBatchZipDownload(head: head, on: connection, clientIP: clientIP)

        default:
            if head.method == "GET" && head.path.hasPrefix("/api/download/") {
                let rawId = String(head.path.dropFirst("/api/download/".count))
                let fileId = rawId.removingPercentEncoding ?? rawId
                handleStreamingDownload(fileId: fileId, head: head, on: connection, clientIP: clientIP)
            } else if head.method == "GET" && head.path.hasPrefix("/api/thumbnail/") {
                let rawId = String(head.path.dropFirst("/api/thumbnail/".count))
                let fileId = rawId.removingPercentEncoding ?? rawId
                handleThumbnailRequest(fileId: fileId, head: head, on: connection, clientIP: clientIP)
            } else {
                sendJSON(on: connection, status: "404 Not Found", payload: ["error": "Endpoint not found"], closeAfter: true)
            }
        }
    }

    // MARK: - HTML & Personal CA Certificate Endpoints

    private func serveMobileAppHTML(on connection: NWConnection) {
        let nonce = NetworkUtils.randomURLSafeToken(byteCount: 16)
        let renderedHTML = mobileHTMLTemplate.replacingOccurrences(of: "__CSP_NONCE__", with: nonce)
        let body = Data(renderedHTML.utf8)

        let csp = [
            "default-src 'self'",
            "script-src 'nonce-\(nonce)' 'strict-dynamic'",
            "style-src 'self' 'nonce-\(nonce)'",
            "img-src 'self' data: blob:",
            "connect-src 'self'",
            "object-src 'none'",
            "base-uri 'none'",
            "frame-ancestors 'none'",
            "form-action 'self'"
        ].joined(separator: "; ")

        let extraHeaders = [
            "Content-Security-Policy": csp,
            "Cross-Origin-Opener-Policy": "same-origin",
            "Cross-Origin-Resource-Policy": "same-origin"
        ]

        sendSimpleResponse(
            on: connection,
            status: "200 OK",
            contentType: "text/html; charset=utf-8",
            extraHeaders: extraHeaders,
            body: body,
            closeAfter: true
        )
    }

    private func handlePersonalCADownload(head: HTTPRequestHead, on connection: NWConnection, clientIP: String) {
        guard isAuthorizedDownload(head, clientIP: clientIP) || isPendingSession(head, clientIP: clientIP) else {
            rejectUnauthorized(on: connection, clientIP: clientIP, message: "Pair via QR code first to download your Personal CA certificate")
            return
        }

        guard let derData = PrivateRootCAManager.caCertificateDER() else {
            sendJSON(on: connection, status: "404 Not Found", payload: ["error": "Personal Root CA is not enabled on your Mac yet"], closeAfter: true)
            return
        }

        sendSimpleResponse(
            on: connection,
            status: "200 OK",
            contentType: "application/x-x509-ca-cert",
            extraHeaders: [
                "Content-Disposition": "attachment; filename=\"EnclaveDrop-Personal-CA.crt\""
            ],
            body: derData,
            closeAfter: false
        ) { [weak self] in
            self?.readNextHTTPRequest(on: connection, clientIP: clientIP, carryOverBuffer: Data())
        }
    }

    // MARK: - Small JSON Body Reader

    private func readSmallJSONBody(
        head: HTTPRequestHead,
        initialBody: Data,
        maxBytes: Int = 524_288,
        on connection: NWConnection,
        completion: @escaping (Data?, Data) -> Void
    ) {
        let needed = Int(head.contentLength)
        if needed > maxBytes {
            sendJSON(on: connection, status: "413 Content Too Large", payload: ["error": "JSON payload too large"], closeAfter: true)
            return
        }
        if needed == 0 {
            completion(Data(), initialBody)
            return
        }

        var buffer = initialBody
        if buffer.count >= needed {
            let body = buffer.subdata(in: 0..<needed)
            let leftover = buffer.subdata(in: needed..<buffer.count)
            completion(body, leftover)
            return
        }

        func receiveRest() {
            let remaining = needed - buffer.count
            connection.receive(minimumIncompleteLength: 1, maximumLength: min(32_768, remaining)) { data, _, isComplete, error in
                if let data, !data.isEmpty {
                    buffer.append(data)
                    if buffer.count >= needed {
                        let body = buffer.subdata(in: 0..<needed)
                        let leftover = buffer.subdata(in: needed..<buffer.count)
                        completion(body, leftover)
                        return
                    }
                }
                if isComplete || error != nil {
                    completion(nil, Data())
                    return
                }
                receiveRest()
            }
        }
        receiveRest()
    }

    // MARK: - Pairing, Status & Disconnect

    private func handlePairRequest(head: HTTPRequestHead, initialBody: Data, on connection: NWConnection, clientIP: String) {
        readSmallJSONBody(head: head, initialBody: initialBody, on: connection) { [weak self] bodyData, leftover in
            guard let self, let bodyData else {
                connection.cancel()
                return
            }

            if self.isAuthorizedSession(head, clientIP: clientIP) {
                self.sendJSON(
                    on: connection,
                    status: "200 OK",
                    payload: [
                        "state": "paired",
                        "deviceLabel": self.approvedDeviceLabel ?? "Mobile Device",
                        "csrfToken": self.approvedCSRFToken ?? "",
                        "dlToken": self.approvedDownloadCapability ?? ""
                    ],
                    closeAfter: false
                ) {
                    self.readNextHTTPRequest(on: connection, clientIP: clientIP, carryOverBuffer: leftover)
                }
                return
            }

            if self.pairingLocked || self.approvedSessionSecret != nil {
                self.rejectUnauthorized(
                    on: connection,
                    clientIP: clientIP,
                    message: "This session is already locked to an approved device. Rotate session on your Mac to pair again."
                )
                return
            }

            // Exclusive pending slot: block a second IP from hijacking or overwriting a pending approval prompt
            if let existingPending = self.pendingCandidate, existingPending.clientIP != clientIP {
                self.rejectUnauthorized(
                    on: connection,
                    clientIP: clientIP,
                    message: "Another device is already awaiting approval on your Mac."
                )
                return
            }

            guard let json = try? JSONSerialization.jsonObject(with: bodyData) as? [String: Any],
                  let submittedToken = json["pairToken"] as? String,
                  !submittedToken.isEmpty else {
                self.recordFailedAttempt(for: clientIP)
                self.sendJSON(on: connection, status: "400 Bad Request", payload: ["error": "Missing QR pairing token"], closeAfter: true)
                return
            }

            guard self.constantTimeEquals(submittedToken, self.qrPairingSecret) else {
                self.rejectUnauthorized(
                    on: connection,
                    clientIP: clientIP,
                    message: "Invalid or expired QR pairing token. Scan the current QR code on your Mac."
                )
                return
            }

            let rawLabel = (json["deviceLabel"] as? String) ?? "Android Device"
            let cleanLabel = String(rawLabel.prefix(64)).filter { !$0.isNewline && !$0.isASCII || ($0.asciiValue ?? 32) >= 32 }

            if let existing = self.pendingCandidate, existing.clientIP == clientIP {
                let setCookie = "__Host-enclavedrop_session=\(existing.sessionCookieSecret); Path=/; Secure; HttpOnly; SameSite=Strict"
                self.sendJSON(
                    on: connection,
                    status: "200 OK",
                    extraHeaders: ["Set-Cookie": setCookie],
                    payload: [
                        "state": "pending_approval",
                        "verificationCode": existing.verificationCode,
                        "caAvailable": PrivateRootCAManager.status().isInstalled
                    ],
                    closeAfter: false
                ) {
                    self.readNextHTTPRequest(on: connection, clientIP: clientIP, carryOverBuffer: leftover)
                }
                return
            }

            let candidateId = UUID().uuidString
            let cookieSecret = NetworkUtils.randomURLSafeToken(byteCount: 32)
            let code = NetworkUtils.randomVerificationCode()
            let now = Date()

            let candidate = PendingCandidate(
                candidateId: candidateId,
                sessionCookieSecret: cookieSecret,
                clientIP: clientIP,
                deviceLabel: cleanLabel,
                verificationCode: code,
                requestedAt: now
            )
            self.pendingCandidate = candidate

            let uiRequest = PendingPairingRequest(
                candidateId: candidateId,
                deviceLabel: cleanLabel,
                clientIP: clientIP,
                verificationCode: code,
                requestedAt: now
            )
            self.delegate?.serverDidReceivePairingRequest(uiRequest)

            let setCookie = "__Host-enclavedrop_session=\(cookieSecret); Path=/; Secure; HttpOnly; SameSite=Strict"
            self.sendJSON(
                on: connection,
                status: "200 OK",
                extraHeaders: ["Set-Cookie": setCookie],
                payload: [
                    "state": "pending_approval",
                    "verificationCode": code,
                    "caAvailable": PrivateRootCAManager.status().isInstalled
                ],
                closeAfter: false
            ) {
                self.readNextHTTPRequest(on: connection, clientIP: clientIP, carryOverBuffer: leftover)
            }
        }
    }

    private func handleStatusRequest(head: HTTPRequestHead, on connection: NWConnection, clientIP: String) {
        let caStatus = PrivateRootCAManager.status()

        if isAuthorizedSession(head, clientIP: clientIP) {
            let filesPayload: [[String: Any]] = sharedOutgoingFiles.map { file in
                [
                    "id": file.id,
                    "name": file.name,
                    "size": file.size,
                    "formattedSize": NetworkUtils.formatBytes(file.size),
                    "mimeType": file.mimeType,
                    "hasThumbnail": MediaIntelligenceService.supportsThumbnail(filename: file.name),
                    "isFolderZip": file.isPackagedFolderZip
                ]
            }
            sendJSON(
                on: connection,
                status: "200 OK",
                payload: [
                    "state": "paired",
                    "csrfToken": approvedCSRFToken ?? "",
                    "dlToken": approvedDownloadCapability ?? "",
                    "outgoingFiles": filesPayload,
                    "clipboardMessages": clipboardVault.toJSONPayload(),
                    "caAvailable": caStatus.isInstalled,
                    "caFingerprint": caStatus.fingerprintSHA256,
                    "autoFolderMode": autoFolderMode.rawValue,
                    "skipDuplicates": skipDuplicates,
                    "chunkSize": chunkManager.recommendedChunkSize
                ],
                closeAfter: false
            ) { [weak self] in
                self?.readNextHTTPRequest(on: connection, clientIP: clientIP, carryOverBuffer: Data())
            }
            return
        }

        if let pending = pendingCandidate, isPendingSession(head, clientIP: clientIP) {
            sendJSON(
                on: connection,
                status: "200 OK",
                payload: [
                    "state": "pending_approval",
                    "verificationCode": pending.verificationCode,
                    "caAvailable": caStatus.isInstalled
                ],
                closeAfter: false
            ) { [weak self] in
                self?.readNextHTTPRequest(on: connection, clientIP: clientIP, carryOverBuffer: Data())
            }
            return
        }

        sendJSON(
            on: connection,
            status: "200 OK",
            payload: [
                "state": pairingLocked ? "locked_other_device" : "unpaired"
            ],
            closeAfter: true
        )
    }

    private func handleDisconnectRequest(head: HTTPRequestHead, initialBody: Data, on connection: NWConnection, clientIP: String) {
        readSmallJSONBody(head: head, initialBody: initialBody, on: connection) { [weak self] _, _ in
            guard let self else { return }
            let isPaired = self.isAuthorizedMutation(head, clientIP: clientIP)
            let isPending = self.isPendingSession(head, clientIP: clientIP)

            if isPaired || isPending {
                self.pendingCandidate = nil
                self.approvedSessionSecret = nil
                self.approvedCSRFToken = nil
                self.approvedDownloadCapability = nil
                self.approvedClientIP = nil
                self.approvedDeviceLabel = nil
                self.pairingLocked = false
                self.clipboardVault.clearAll()
                self.delegate?.serverDidUpdateClipboard([])
                self.delegate?.serverDidDisconnectDevice()
            } else if self.isAuthorizedSession(head, clientIP: clientIP) {
                // Missing X-EnclaveDrop-CSRF on paired disconnect attempt -> reject cross-origin/cross-port CSRF
                self.rejectUnauthorized(on: connection, clientIP: clientIP, message: "Missing X-EnclaveDrop-CSRF header")
                return
            }

            let headers = [
                "Clear-Site-Data": "\"cookies\", \"storage\", \"cache\"",
                "Set-Cookie": "__Host-enclavedrop_session=; Path=/; Max-Age=0; Secure; HttpOnly; SameSite=Strict"
            ]
            self.sendJSON(
                on: connection,
                status: "200 OK",
                extraHeaders: headers,
                payload: ["ok": true],
                closeAfter: true
            )
        }
    }

    // MARK: - Two-Way Encrypted RAM Clipboard

    private func handlePostClipboard(head: HTTPRequestHead, initialBody: Data, on connection: NWConnection, clientIP: String) {
        guard isAuthorizedMutation(head, clientIP: clientIP) else {
            rejectUnauthorized(on: connection, clientIP: clientIP, message: "Unauthorized clipboard session or missing CSRF token")
            return
        }

        readSmallJSONBody(head: head, initialBody: initialBody, maxBytes: 300_000, on: connection) { [weak self] bodyData, leftover in
            guard let self, let bodyData else {
                connection.cancel()
                return
            }
            guard let json = try? JSONSerialization.jsonObject(with: bodyData) as? [String: Any],
                  let text = json["text"] as? String else {
                self.sendJSON(on: connection, status: "400 Bad Request", payload: ["error": "Missing text field"], closeAfter: true)
                return
            }

            guard self.clipboardVault.post(text: text, sender: self.approvedDeviceLabel ?? "Phone") != nil else {
                self.sendJSON(on: connection, status: "400 Bad Request", payload: ["error": "Clipboard text cannot be empty"], closeAfter: false) {
                    self.readNextHTTPRequest(on: connection, clientIP: clientIP, carryOverBuffer: leftover)
                }
                return
            }

            let messages = self.clipboardVault.allMessages()
            self.delegate?.serverDidUpdateClipboard(messages)

            self.sendJSON(
                on: connection,
                status: "200 OK",
                payload: [
                    "ok": true,
                    "clipboardMessages": self.clipboardVault.toJSONPayload()
                ],
                closeAfter: false
            ) {
                self.readNextHTTPRequest(on: connection, clientIP: clientIP, carryOverBuffer: leftover)
            }
        }
    }

    private func handleClearClipboard(head: HTTPRequestHead, initialBody: Data, on connection: NWConnection, clientIP: String) {
        guard isAuthorizedMutation(head, clientIP: clientIP) else {
            rejectUnauthorized(on: connection, clientIP: clientIP, message: "Unauthorized clipboard session or missing CSRF token")
            return
        }

        readSmallJSONBody(head: head, initialBody: initialBody, on: connection) { [weak self] bodyData, leftover in
            guard let self, let bodyData else {
                connection.cancel()
                return
            }
            if let json = try? JSONSerialization.jsonObject(with: bodyData) as? [String: Any],
               let itemId = json["id"] as? String, !itemId.isEmpty {
                self.clipboardVault.delete(id: itemId)
            } else {
                self.clipboardVault.clearAll()
            }
            self.delegate?.serverDidUpdateClipboard(self.clipboardVault.allMessages())

            self.sendJSON(
                on: connection,
                status: "200 OK",
                payload: [
                    "ok": true,
                    "clipboardMessages": self.clipboardVault.toJSONPayload()
                ],
                closeAfter: false
            ) {
                self.readNextHTTPRequest(on: connection, clientIP: clientIP, carryOverBuffer: leftover)
            }
        }
    }

    // MARK: - Duplicate Pre-Check & Owner-Only Placement Helper

    private func handlePreCheckDuplicate(head: HTTPRequestHead, initialBody: Data, on connection: NWConnection, clientIP: String) {
        guard isAuthorizedMutation(head, clientIP: clientIP) else {
            rejectUnauthorized(on: connection, clientIP: clientIP, message: "Unauthorized session or missing CSRF token")
            return
        }

        readSmallJSONBody(head: head, initialBody: initialBody, on: connection) { [weak self] bodyData, leftover in
            guard let self, let bodyData else {
                connection.cancel()
                return
            }
            guard let json = try? JSONSerialization.jsonObject(with: bodyData) as? [String: Any],
                  let sizeNum = json["size"] as? NSNumber,
                  let sha256Hex = json["sha256"] as? String else {
                self.sendJSON(on: connection, status: "400 Bad Request", payload: ["error": "Missing size or sha256"], closeAfter: true)
                return
            }

            let baseDir = self.destinationDirectory
            let shouldSkip = self.skipDuplicates
            self.heavyWorkQueue.async { [weak self] in
                guard let self else { return }
                let duplicateURL = shouldSkip
                    ? self.duplicateIndex.findExistingDuplicate(in: baseDir, sizeBytes: sizeNum.int64Value, sha256Hex: sha256Hex)
                    : nil
                self.queue.async { [weak self] in
                    guard let self else { return }
                    self.sendJSON(
                        on: connection,
                        status: "200 OK",
                        payload: [
                            "isDuplicate": duplicateURL != nil,
                            "existingName": duplicateURL?.lastPathComponent ?? ""
                        ],
                        closeAfter: false
                    ) { [weak self] in
                        self?.readNextHTTPRequest(on: connection, clientIP: clientIP, carryOverBuffer: leftover)
                    }
                }
            }
        }
    }

    /// Deduplicates (if enabled) or places a finalized temp file into the target auto-folder atomically with strict 0o600 owner-only permissions.
    private func placeOrDeduplicateTempFile(
        tempURL: URL,
        preferredFilename: String,
        sizeBytes: Int64,
        sha256Full: String,
        startedAt: Date,
        baseDir: URL,
        folderMode: AutoFolderMode,
        shouldSkipDuplicates: Bool
    ) throws -> (CompletedTransferItem, [String: Any]) {
        let fm = FileManager.default
        let elapsed = max(0.001, Date().timeIntervalSince(startedAt))
        let avgMBps = (Double(sizeBytes) / 1_048_576.0) / elapsed

        if shouldSkipDuplicates,
           let existingURL = duplicateIndex.findExistingDuplicate(in: baseDir, sizeBytes: sizeBytes, sha256Hex: sha256Full) {
            try? fm.removeItem(at: tempURL)
            let parentName = existingURL.deletingLastPathComponent().standardizedFileURL == baseDir.standardizedFileURL
                ? ""
                : existingURL.deletingLastPathComponent().lastPathComponent

            let skippedItem = CompletedTransferItem(
                filename: existingURL.lastPathComponent,
                subfolderLabel: parentName,
                sizeBytes: sizeBytes,
                direction: .phoneToMac,
                sha256Short: String(sha256Full.prefix(16)),
                savedURL: existingURL,
                averageSpeedMBps: avgMBps,
                isDuplicateSkipped: true
            )
            let payload: [String: Any] = [
                "ok": true,
                "duplicateSkipped": true,
                "name": existingURL.lastPathComponent,
                "subfolder": parentName,
                "size": sizeBytes,
                "sha256": sha256Full
            ]
            return (skippedItem, payload)
        }

        let targetDir = MediaIntelligenceService.targetDirectory(
            baseDirectory: baseDir,
            filename: preferredFilename,
            mode: folderMode
        )
        try? fm.setAttributes([.posixPermissions: NSNumber(value: Int16(0o700))], ofItemAtPath: targetDir.path)

        let verifiedFinalURL = NetworkUtils.uniqueDestinationURL(in: targetDir, preferredName: preferredFilename)
        try fm.moveItem(at: tempURL, to: verifiedFinalURL)
        // Classified hygiene: strict 0o600 owner-only permissions (zero group/world read bits)
        try fm.setAttributes([.posixPermissions: NSNumber(value: Int16(0o600))], ofItemAtPath: verifiedFinalURL.path)

        duplicateIndex.recordSavedFile(url: verifiedFinalURL, sizeBytes: sizeBytes, sha256Hex: sha256Full)

        let subfolderName = targetDir.standardizedFileURL == baseDir.standardizedFileURL
            ? ""
            : targetDir.lastPathComponent

        let completed = CompletedTransferItem(
            filename: verifiedFinalURL.lastPathComponent,
            subfolderLabel: subfolderName,
            sizeBytes: sizeBytes,
            direction: .phoneToMac,
            sha256Short: String(sha256Full.prefix(16)),
            savedURL: verifiedFinalURL,
            averageSpeedMBps: avgMBps,
            isDuplicateSkipped: false
        )
        let payload: [String: Any] = [
            "ok": true,
            "duplicateSkipped": false,
            "name": verifiedFinalURL.lastPathComponent,
            "subfolder": subfolderName,
            "size": sizeBytes,
            "sha256": sha256Full
        ]
        return (completed, payload)
    }

    // MARK: - Single-Shot Streaming Upload

    private func handleStreamingUpload(head: HTTPRequestHead, initialBody: Data, on connection: NWConnection, clientIP: String) {
        guard isAuthorizedMutation(head, clientIP: clientIP) else {
            rejectUnauthorized(on: connection, clientIP: clientIP, message: "Unauthorized transfer session or missing CSRF token")
            return
        }

        let totalBytes = head.contentLength
        guard totalBytes >= 0 && totalBytes <= maxSingleUploadBytes else {
            sendJSON(on: connection, status: "413 Content Too Large", payload: ["error": "Invalid or excessive Content-Length"], closeAfter: true)
            return
        }

        let rawFilename = head.headers["x-file-name"] ?? "EnclaveDrop-Upload.bin"
        let cleanFilename = NetworkUtils.sanitizeFilename(rawFilename)
        let baseDir = destinationDirectory
        let currentFolderMode = autoFolderMode
        let currentSkipDuplicates = skipDuplicates

        let fm = FileManager.default
        do {
            try fm.createDirectory(at: baseDir, withIntermediateDirectories: true, attributes: [.posixPermissions: NSNumber(value: Int16(0o700))])
        } catch {
            sendJSON(on: connection, status: "500 Internal Server Error", payload: ["error": "Cannot access destination folder on Mac"], closeAfter: true)
            return
        }

        let tempPartURL = baseDir.appendingPathComponent(".\(UUID().uuidString).enclavepart")
        fm.createFile(atPath: tempPartURL.path, contents: nil, attributes: [.posixPermissions: NSNumber(value: Int16(0o600))])
        guard let fileHandle = try? FileHandle(forWritingTo: tempPartURL) else {
            try? fm.removeItem(at: tempPartURL)
            sendJSON(on: connection, status: "500 Internal Server Error", payload: ["error": "Could not create destination file"], closeAfter: true)
            return
        }

        if head.headers["expect"]?.lowercased() == "100-continue" {
            let continueResp = Data("HTTP/1.1 100 Continue\r\n\r\n".utf8)
            connection.send(content: continueResp, completion: .contentProcessed { _ in })
        }

        let transferId = UUID().uuidString
        let startTime = Date()
        var lastUIUpdate = Date.distantPast
        var hasher = SHA256()
        var bytesWritten: Int64 = 0
        var leftoverForNextRequest = Data()

        func abortUpload(_ reason: String, sendErrorStatus: String? = nil) {
            try? fileHandle.close()
            try? fm.removeItem(at: tempPartURL)
            delegate?.serverDidUpdateActiveTransfer(nil)
            if let status = sendErrorStatus {
                sendJSON(on: connection, status: status, payload: ["error": reason], closeAfter: true)
            } else {
                connection.cancel()
            }
        }

        func finishUpload() {
            do {
                try fileHandle.synchronize()
                try fileHandle.close()
            } catch {
                abortUpload("Failed to flush file on Mac: \(error.localizedDescription)", sendErrorStatus: "500 Internal Server Error")
                return
            }

            let digest = hasher.finalize()
            let sha256Full = digest.map { String(format: "%02x", $0) }.joined()

            if let expectedHash = head.headers["x-file-sha256"]?.lowercased(),
               !expectedHash.isEmpty,
               expectedHash != sha256Full {
                try? fm.removeItem(at: tempPartURL)
                delegate?.serverDidUpdateActiveTransfer(nil)
                sendJSON(on: connection, status: "422 Unprocessable Content", payload: ["error": "SHA-256 integrity mismatch"], closeAfter: true)
                return
            }

            let capturedLeftover = leftoverForNextRequest
            let capturedBytes = bytesWritten

            heavyWorkQueue.async { [weak self] in
                guard let self else { return }
                do {
                    let (completed, payload) = try self.placeOrDeduplicateTempFile(
                        tempURL: tempPartURL,
                        preferredFilename: cleanFilename,
                        sizeBytes: capturedBytes,
                        sha256Full: sha256Full,
                        startedAt: startTime,
                        baseDir: baseDir,
                        folderMode: currentFolderMode,
                        shouldSkipDuplicates: currentSkipDuplicates
                    )
                    self.queue.async { [weak self] in
                        guard let self else { return }
                        self.delegate?.serverDidUpdateActiveTransfer(nil)
                        self.delegate?.serverDidCompleteTransfer(completed)
                        self.sendJSON(
                            on: connection,
                            status: "200 OK",
                            payload: payload,
                            closeAfter: false
                        ) { [weak self] in
                            self?.readNextHTTPRequest(on: connection, clientIP: clientIP, carryOverBuffer: capturedLeftover)
                        }
                    }
                } catch {
                    try? fm.removeItem(at: tempPartURL)
                    self.queue.async { [weak self] in
                        guard let self else { return }
                        self.delegate?.serverDidUpdateActiveTransfer(nil)
                        self.sendJSON(
                            on: connection,
                            status: "500 Internal Server Error",
                            payload: ["error": "Failed to save file: \(error.localizedDescription)"],
                            closeAfter: true
                        )
                    }
                }
            }
        }

        func writeBodyChunk(_ chunk: Data) -> Bool {
            let remainingNeeded = Int(totalBytes - bytesWritten)
            if chunk.count > remainingNeeded {
                let exactSlice = chunk.subdata(in: 0..<remainingNeeded)
                leftoverForNextRequest = chunk.subdata(in: remainingNeeded..<chunk.count)
                do {
                    try fileHandle.write(contentsOf: exactSlice)
                } catch {
                    abortUpload("Disk write failed", sendErrorStatus: "500 Internal Server Error")
                    return false
                }
                hasher.update(data: exactSlice)
                bytesWritten += Int64(exactSlice.count)
            } else {
                do {
                    try fileHandle.write(contentsOf: chunk)
                } catch {
                    abortUpload("Disk write failed", sendErrorStatus: "500 Internal Server Error")
                    return false
                }
                hasher.update(data: chunk)
                bytesWritten += Int64(chunk.count)
            }

            let now = Date()
            if now.timeIntervalSince(lastUIUpdate) >= 0.08 || bytesWritten == totalBytes {
                lastUIUpdate = now
                let elapsed = max(0.05, now.timeIntervalSince(startTime))
                let speed = (Double(bytesWritten) / 1_048_576.0) / elapsed
                delegate?.serverDidUpdateActiveTransfer(
                    ActiveTransferProgress(
                        id: transferId,
                        filename: cleanFilename,
                        direction: .phoneToMac,
                        bytesTransferred: bytesWritten,
                        totalBytes: totalBytes,
                        speedMBps: speed
                    )
                )
            }
            return true
        }

        if !initialBody.isEmpty {
            guard writeBodyChunk(initialBody) else { return }
        }

        if bytesWritten >= totalBytes {
            finishUpload()
            return
        }

        func pumpChunks() {
            let remaining = totalBytes - bytesWritten
            let maxRead = Int(min(262_144, remaining))
            connection.receive(minimumIncompleteLength: 1, maximumLength: maxRead) { data, _, isComplete, error in
                if let data, !data.isEmpty {
                    guard writeBodyChunk(data) else { return }
                    if bytesWritten >= totalBytes {
                        finishUpload()
                        return
                    }
                }
                if isComplete || error != nil {
                    abortUpload("Connection interrupted during upload")
                    return
                }
                pumpChunks()
            }
        }

        pumpChunks()
    }

    // MARK: - Resumable Chunked Upload Endpoints

    private func handleChunkUploadInit(head: HTTPRequestHead, initialBody: Data, on connection: NWConnection, clientIP: String) {
        guard isAuthorizedMutation(head, clientIP: clientIP) else {
            rejectUnauthorized(on: connection, clientIP: clientIP, message: "Unauthorized transfer session or missing CSRF token")
            return
        }

        readSmallJSONBody(head: head, initialBody: initialBody, on: connection) { [weak self] bodyData, leftover in
            guard let self, let bodyData else {
                connection.cancel()
                return
            }

            guard let json = try? JSONSerialization.jsonObject(with: bodyData) as? [String: Any],
                  let filename = json["filename"] as? String,
                  let sizeNumber = json["totalBytes"] as? NSNumber else {
                self.sendJSON(on: connection, status: "400 Bad Request", payload: ["error": "Missing filename or totalBytes"], closeAfter: true)
                return
            }

            let totalBytes = sizeNumber.int64Value
            guard totalBytes >= 0 && totalBytes <= self.maxSingleUploadBytes else {
                self.sendJSON(on: connection, status: "413 Content Too Large", payload: ["error": "Invalid or excessive file size"], closeAfter: true)
                return
            }

            let clientKey = String(((json["clientKey"] as? String) ?? "default").prefix(128))
            do {
                let status = try self.chunkManager.beginOrResume(
                    filename: filename,
                    totalBytes: totalBytes,
                    clientFileKey: clientKey,
                    destinationDirectory: self.destinationDirectory
                )
                self.sendJSON(
                    on: connection,
                    status: "200 OK",
                    payload: [
                        "ok": true,
                        "uploadId": status.uploadId,
                        "sanitizedFilename": status.sanitizedFilename,
                        "totalBytes": status.totalBytes,
                        "receivedBytes": status.receivedBytes,
                        "chunkSize": status.recommendedChunkSize
                    ],
                    closeAfter: false
                ) { [weak self] in
                    self?.readNextHTTPRequest(on: connection, clientIP: clientIP, carryOverBuffer: leftover)
                }
            } catch {
                self.sendJSON(on: connection, status: "500 Internal Server Error", payload: ["error": error.localizedDescription], closeAfter: true)
            }
        }
    }

    private func handleChunkUploadAppend(head: HTTPRequestHead, initialBody: Data, on connection: NWConnection, clientIP: String) {
        guard isAuthorizedMutation(head, clientIP: clientIP) else {
            rejectUnauthorized(on: connection, clientIP: clientIP, message: "Unauthorized transfer session or missing CSRF token")
            return
        }

        guard let uploadId = head.headers["x-upload-id"],
              let offsetStr = head.headers["x-chunk-offset"],
              let expectedOffset = Int64(offsetStr) else {
            sendJSON(on: connection, status: "400 Bad Request", payload: ["error": "Missing X-Upload-Id or X-Chunk-Offset"], closeAfter: true)
            return
        }

        let chunkLength = head.contentLength
        guard chunkLength >= 0 && chunkLength <= maxSingleChunkBytes else {
            sendJSON(on: connection, status: "413 Content Too Large", payload: ["error": "Chunk exceeds maximum allowed size"], closeAfter: true)
            return
        }

        let writer: OpenChunkWriter
        do {
            writer = try chunkManager.openChunkWriter(
                uploadId: uploadId,
                expectedOffset: expectedOffset,
                chunkLength: chunkLength,
                destinationDirectory: destinationDirectory
            )
        } catch let chunkErr as ChunkUploadError {
            switch chunkErr {
            case .offsetMismatch(let expected, _):
                sendJSON(
                    on: connection,
                    status: "409 Conflict",
                    payload: ["error": chunkErr.localizedDescription, "expectedOffset": expected],
                    closeAfter: true
                )
            case .sessionNotFound:
                sendJSON(on: connection, status: "404 Not Found", payload: ["error": chunkErr.localizedDescription], closeAfter: true)
            default:
                sendJSON(on: connection, status: "400 Bad Request", payload: ["error": chunkErr.localizedDescription], closeAfter: true)
            }
            return
        } catch {
            sendJSON(on: connection, status: "500 Internal Server Error", payload: ["error": error.localizedDescription], closeAfter: true)
            return
        }

        if head.headers["expect"]?.lowercased() == "100-continue" {
            let continueResp = Data("HTTP/1.1 100 Continue\r\n\r\n".utf8)
            connection.send(content: continueResp, completion: .contentProcessed { _ in })
        }

        let chunkStartTime = Date()
        var lastUIUpdate = Date.distantPast
        var chunkBytesWritten: Int64 = 0
        var leftoverForNextRequest = Data()

        func abortChunkStream(_ reason: String, status: String? = nil) {
            writer.abortChunk(rollbackToOffset: expectedOffset)
            delegate?.serverDidUpdateActiveTransfer(nil)
            if let status {
                sendJSON(on: connection, status: status, payload: ["error": reason], closeAfter: true)
            } else {
                connection.cancel()
            }
        }

        func finishChunkStream() {
            do {
                let committedOffset = try writer.finishChunk()
                sendJSON(
                    on: connection,
                    status: "200 OK",
                    payload: [
                        "ok": true,
                        "receivedBytes": committedOffset
                    ],
                    closeAfter: false
                ) { [weak self] in
                    self?.readNextHTTPRequest(on: connection, clientIP: clientIP, carryOverBuffer: leftoverForNextRequest)
                }
            } catch {
                abortChunkStream(error.localizedDescription, status: "500 Internal Server Error")
            }
        }

        func consumeChunkSlice(_ data: Data) -> Bool {
            let remainingInChunk = Int(chunkLength - chunkBytesWritten)
            let sliceToWrite: Data
            if data.count > remainingInChunk {
                sliceToWrite = data.subdata(in: 0..<remainingInChunk)
                leftoverForNextRequest = data.subdata(in: remainingInChunk..<data.count)
            } else {
                sliceToWrite = data
            }

            do {
                try writer.write(sliceToWrite)
                chunkBytesWritten += Int64(sliceToWrite.count)
            } catch {
                abortChunkStream(error.localizedDescription, status: "500 Internal Server Error")
                return false
            }

            let now = Date()
            if now.timeIntervalSince(lastUIUpdate) >= 0.08 || chunkBytesWritten == chunkLength {
                lastUIUpdate = now
                let chunkElapsed = max(0.03, now.timeIntervalSince(chunkStartTime))
                let speed = (Double(chunkBytesWritten) / 1_048_576.0) / chunkElapsed
                delegate?.serverDidUpdateActiveTransfer(
                    ActiveTransferProgress(
                        id: uploadId,
                        filename: writer.sanitizedFilename,
                        direction: .phoneToMac,
                        bytesTransferred: writer.currentFileOffset,
                        totalBytes: writer.totalFileBytes,
                        speedMBps: speed
                    )
                )
            }
            return true
        }

        if !initialBody.isEmpty {
            guard consumeChunkSlice(initialBody) else { return }
        }

        if chunkBytesWritten >= chunkLength {
            finishChunkStream()
            return
        }

        func pumpChunkNetwork() {
            let remaining = chunkLength - chunkBytesWritten
            let maxRead = Int(min(262_144, remaining))
            connection.receive(minimumIncompleteLength: 1, maximumLength: maxRead) { data, _, isComplete, error in
                if let data, !data.isEmpty {
                    guard consumeChunkSlice(data) else { return }
                    if chunkBytesWritten >= chunkLength {
                        finishChunkStream()
                        return
                    }
                }
                if isComplete || error != nil {
                    abortChunkStream("Connection lost mid-chunk; rolled back cleanly to \(expectedOffset)")
                    return
                }
                pumpChunkNetwork()
            }
        }

        pumpChunkNetwork()
    }

    private func handleChunkUploadComplete(head: HTTPRequestHead, initialBody: Data, on connection: NWConnection, clientIP: String) {
        guard isAuthorizedMutation(head, clientIP: clientIP) else {
            rejectUnauthorized(on: connection, clientIP: clientIP, message: "Unauthorized transfer session or missing CSRF token")
            return
        }

        readSmallJSONBody(head: head, initialBody: initialBody, on: connection) { [weak self] bodyData, leftover in
            guard let self, let bodyData else {
                connection.cancel()
                return
            }

            guard let json = try? JSONSerialization.jsonObject(with: bodyData) as? [String: Any],
                  let uploadId = json["uploadId"] as? String else {
                self.sendJSON(on: connection, status: "400 Bad Request", payload: ["error": "Missing uploadId"], closeAfter: true)
                return
            }

            let expectedSHA256 = json["sha256"] as? String
            let baseDir = self.destinationDirectory
            let currentFolderMode = self.autoFolderMode
            let currentSkipDuplicates = self.skipDuplicates

            self.heavyWorkQueue.async { [weak self] in
                guard let self else { return }
                do {
                    let finalized = try self.chunkManager.finalize(
                        uploadId: uploadId,
                        expectedSHA256: expectedSHA256,
                        destinationDirectory: baseDir
                    )
                    let (completed, payload) = try self.placeOrDeduplicateTempFile(
                        tempURL: finalized.tempDataFileURL,
                        preferredFilename: finalized.sanitizedFilename,
                        sizeBytes: finalized.totalBytes,
                        sha256Full: finalized.sha256FullHex,
                        startedAt: finalized.startedAt,
                        baseDir: baseDir,
                        folderMode: currentFolderMode,
                        shouldSkipDuplicates: currentSkipDuplicates
                    )
                    self.queue.async { [weak self] in
                        guard let self else { return }
                        self.delegate?.serverDidUpdateActiveTransfer(nil)
                        self.delegate?.serverDidCompleteTransfer(completed)
                        self.sendJSON(
                            on: connection,
                            status: "200 OK",
                            payload: payload,
                            closeAfter: false
                        ) { [weak self] in
                            self?.readNextHTTPRequest(on: connection, clientIP: clientIP, carryOverBuffer: leftover)
                        }
                    }
                } catch let chunkErr as ChunkUploadError {
                    self.queue.async { [weak self] in
                        guard let self else { return }
                        self.delegate?.serverDidUpdateActiveTransfer(nil)
                        let status: String
                        switch chunkErr {
                        case .sha256Mismatch: status = "422 Unprocessable Content"
                        case .sessionNotFound: status = "404 Not Found"
                        default: status = "400 Bad Request"
                        }
                        self.sendJSON(on: connection, status: status, payload: ["error": chunkErr.localizedDescription], closeAfter: true)
                    }
                } catch {
                    self.queue.async { [weak self] in
                        guard let self else { return }
                        self.delegate?.serverDidUpdateActiveTransfer(nil)
                        self.sendJSON(on: connection, status: "500 Internal Server Error", payload: ["error": error.localizedDescription], closeAfter: true)
                    }
                }
            }
        }
    }

    private func handleChunkUploadCancel(head: HTTPRequestHead, initialBody: Data, on connection: NWConnection, clientIP: String) {
        guard isAuthorizedMutation(head, clientIP: clientIP) else {
            rejectUnauthorized(on: connection, clientIP: clientIP, message: "Unauthorized transfer session or missing CSRF token")
            return
        }

        readSmallJSONBody(head: head, initialBody: initialBody, on: connection) { [weak self] bodyData, leftover in
            guard let self, let bodyData else {
                connection.cancel()
                return
            }
            if let json = try? JSONSerialization.jsonObject(with: bodyData) as? [String: Any],
               let uploadId = json["uploadId"] as? String {
                self.chunkManager.cancelUpload(uploadId: uploadId, destinationDirectory: self.destinationDirectory)
                self.delegate?.serverDidUpdateActiveTransfer(nil)
            }
            self.sendJSON(on: connection, status: "200 OK", payload: ["ok": true], closeAfter: false) { [weak self] in
                self?.readNextHTTPRequest(on: connection, clientIP: clientIP, carryOverBuffer: leftover)
            }
        }
    }

    // MARK: - Thumbnail, Single File & Batch ZIP Streaming Downloads (Capability-Protected)

    private func handleThumbnailRequest(fileId: String, head: HTTPRequestHead, on connection: NWConnection, clientIP: String) {
        guard isAuthorizedDownload(head, clientIP: clientIP) else {
            rejectUnauthorized(on: connection, clientIP: clientIP, message: "Unauthorized thumbnail request or invalid capability token")
            return
        }

        guard let sharedFile = sharedOutgoingFiles.first(where: { $0.id == fileId }) else {
            sendJSON(on: connection, status: "404 Not Found", payload: ["error": "File not found"], closeAfter: true)
            return
        }

        heavyWorkQueue.async { [weak self] in
            guard let self else { return }
            let jpeg = self.thumbnailCache.jpegThumbnail(for: sharedFile, maxPixelSize: 160)
            self.queue.async { [weak self] in
                guard let self else { return }
                guard let jpeg else {
                    self.sendSimpleResponse(on: connection, status: "404 Not Found", contentType: "text/plain", body: Data(), closeAfter: false) { [weak self] in
                        self?.readNextHTTPRequest(on: connection, clientIP: clientIP, carryOverBuffer: Data())
                    }
                    return
                }
                self.sendSimpleResponse(
                    on: connection,
                    status: "200 OK",
                    contentType: "image/jpeg",
                    extraHeaders: ["Cross-Origin-Resource-Policy": "same-origin"],
                    body: jpeg,
                    closeAfter: false
                ) { [weak self] in
                    self?.readNextHTTPRequest(on: connection, clientIP: clientIP, carryOverBuffer: Data())
                }
            }
        }
    }

    private func handleBatchZipDownload(head: HTTPRequestHead, on connection: NWConnection, clientIP: String) {
        guard isAuthorizedDownload(head, clientIP: clientIP) else {
            rejectUnauthorized(on: connection, clientIP: clientIP, message: "Unauthorized download session or invalid capability token")
            return
        }

        let filesSnapshot = sharedOutgoingFiles
        guard !filesSnapshot.isEmpty else {
            sendJSON(on: connection, status: "404 Not Found", payload: ["error": "No shared Mac files to bundle"], closeAfter: true)
            return
        }

        heavyWorkQueue.async { [weak self] in
            guard let self else { return }
            do {
                let zipURL = try ZipArchiveService.shared.buildBatchBundleZip(files: filesSnapshot)
                self.queue.async {
                    self.streamLocalFileToClient(
                        localURL: zipURL,
                        downloadName: zipURL.lastPathComponent,
                        mimeType: "application/zip",
                        head: head,
                        on: connection,
                        clientIP: clientIP
                    )
                }
            } catch {
                self.queue.async {
                    self.sendJSON(
                        on: connection,
                        status: "500 Internal Server Error",
                        payload: ["error": error.localizedDescription],
                        closeAfter: true
                    )
                }
            }
        }
    }

    private func handleStreamingDownload(fileId: String, head: HTTPRequestHead, on connection: NWConnection, clientIP: String) {
        guard isAuthorizedDownload(head, clientIP: clientIP) else {
            rejectUnauthorized(on: connection, clientIP: clientIP, message: "Unauthorized download session or invalid capability token")
            return
        }

        guard let sharedFile = sharedOutgoingFiles.first(where: { $0.id == fileId }) else {
            sendJSON(on: connection, status: "404 Not Found", payload: ["error": "Shared file is no longer in the queue"], closeAfter: true)
            return
        }

        streamLocalFileToClient(
            localURL: sharedFile.localURL,
            downloadName: sharedFile.name,
            mimeType: sharedFile.mimeType,
            head: head,
            on: connection,
            clientIP: clientIP
        )
    }

    private func streamLocalFileToClient(
        localURL: URL,
        downloadName: String,
        mimeType: String,
        head: HTTPRequestHead,
        on connection: NWConnection,
        clientIP: String
    ) {
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: localURL.path),
              let fileSizeNumber = attrs[.size] as? NSNumber else {
            sendJSON(on: connection, status: "404 Not Found", payload: ["error": "File could not be read on Mac"], closeAfter: true)
            return
        }

        let totalSize = fileSizeNumber.int64Value
        var rangeStart: Int64 = 0
        var rangeEnd: Int64 = max(0, totalSize - 1)
        var isPartial = false

        if let rangeHeader = head.headers["range"], rangeHeader.lowercased().hasPrefix("bytes=") && totalSize > 0 {
            let spec = rangeHeader.dropFirst("bytes=".count).split(separator: ",", maxSplits: 1).first ?? ""
            let bounds = spec.split(separator: "-", maxSplits: 1, omittingEmptySubsequences: false)
            if bounds.count == 2 {
                let startStr = String(bounds[0]).trimmingCharacters(in: .whitespaces)
                let endStr = String(bounds[1]).trimmingCharacters(in: .whitespaces)
                if let s = Int64(startStr), s >= 0, s < totalSize {
                    rangeStart = s
                    if let e = Int64(endStr), e >= s {
                        rangeEnd = min(totalSize - 1, e)
                    }
                    isPartial = true
                } else if startStr.isEmpty, let suffixLen = Int64(endStr), suffixLen > 0 {
                    rangeStart = max(0, totalSize - suffixLen)
                    rangeEnd = totalSize - 1
                    isPartial = true
                } else {
                    sendSimpleResponse(
                        on: connection,
                        status: "416 Range Not Satisfiable",
                        contentType: "text/plain",
                        extraHeaders: ["Content-Range": "bytes */\(totalSize)"],
                        body: Data(),
                        closeAfter: true
                    )
                    return
                }
            }
        }

        guard let fileHandle = try? FileHandle(forReadingFrom: localURL) else {
            sendJSON(on: connection, status: "500 Internal Server Error", payload: ["error": "Cannot open file handle"], closeAfter: true)
            return
        }

        if rangeStart > 0 {
            try? fileHandle.seek(toOffset: UInt64(rangeStart))
        }

        let bytesToSend: Int64 = totalSize == 0 ? 0 : (rangeEnd - rangeStart + 1)
        let asciiFallback = downloadName.unicodeScalars
            .map { $0.isASCII && $0 != "\"" && $0 != "\\" ? Character($0) : "_" }
        let asciiName = String(asciiFallback)
        let encodedUTF8 = downloadName.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? asciiName

        var responseLines: [String] = []
        responseLines.append(isPartial ? "HTTP/1.1 206 Partial Content" : "HTTP/1.1 200 OK")
        responseLines.append("Content-Type: \(mimeType)")
        responseLines.append("Content-Length: \(bytesToSend)")
        responseLines.append("Accept-Ranges: bytes")
        if isPartial {
            responseLines.append("Content-Range: bytes \(rangeStart)-\(rangeEnd)/\(totalSize)")
        }
        responseLines.append("Content-Disposition: attachment; filename=\"\(asciiName)\"; filename*=UTF-8''\(encodedUTF8)")
        responseLines.append("X-Content-Type-Options: nosniff")
        responseLines.append("Cross-Origin-Resource-Policy: same-origin")
        responseLines.append("Cache-Control: no-store, no-cache, must-revalidate, private")
        responseLines.append("Pragma: no-cache")
        responseLines.append("Connection: keep-alive")
        responseLines.append("\r\n")

        let headerData = Data(responseLines.joined(separator: "\r\n").utf8)
        let transferId = UUID().uuidString
        let startTime = Date()
        var lastUIUpdate = Date.distantPast
        var sentCount: Int64 = 0
        var hasher = SHA256()

        connection.send(content: headerData, completion: .contentProcessed { [weak self] err in
            guard let self else {
                try? fileHandle.close()
                return
            }
            if err != nil {
                try? fileHandle.close()
                connection.cancel()
                return
            }

            if bytesToSend == 0 {
                try? fileHandle.close()
                self.readNextHTTPRequest(on: connection, clientIP: clientIP, carryOverBuffer: Data())
                return
            }

            func sendNextChunk() {
                let remaining = bytesToSend - sentCount
                if remaining <= 0 {
                    try? fileHandle.close()
                    self.delegate?.serverDidUpdateActiveTransfer(nil)
                    if !isPartial || (rangeStart == 0 && rangeEnd == totalSize - 1) {
                        let digestHex = hasher.finalize().map { String(format: "%02x", $0) }.joined()
                        let elapsed = max(0.001, Date().timeIntervalSince(startTime))
                        let speed = (Double(sentCount) / 1_048_576.0) / elapsed
                        self.delegate?.serverDidCompleteTransfer(
                            CompletedTransferItem(
                                filename: downloadName,
                                sizeBytes: sentCount,
                                direction: .macToPhone,
                                sha256Short: String(digestHex.prefix(16)),
                                savedURL: localURL,
                                averageSpeedMBps: speed
                            )
                        )
                    }
                    self.readNextHTTPRequest(on: connection, clientIP: clientIP, carryOverBuffer: Data())
                    return
                }

                let readLen = Int(min(262_144, remaining))
                guard let chunk = try? fileHandle.read(upToCount: readLen), !chunk.isEmpty else {
                    try? fileHandle.close()
                    self.delegate?.serverDidUpdateActiveTransfer(nil)
                    connection.cancel()
                    return
                }

                hasher.update(data: chunk)
                sentCount += Int64(chunk.count)

                let now = Date()
                if now.timeIntervalSince(lastUIUpdate) >= 0.08 || sentCount == bytesToSend {
                    lastUIUpdate = now
                    let elapsed = max(0.05, now.timeIntervalSince(startTime))
                    let speed = (Double(sentCount) / 1_048_576.0) / elapsed
                    self.delegate?.serverDidUpdateActiveTransfer(
                        ActiveTransferProgress(
                            id: transferId,
                            filename: downloadName,
                            direction: .macToPhone,
                            bytesTransferred: rangeStart + sentCount,
                            totalBytes: totalSize,
                            speedMBps: speed
                        )
                    )
                }

                connection.send(content: chunk, completion: .contentProcessed { sendErr in
                    if sendErr != nil {
                        try? fileHandle.close()
                        self.delegate?.serverDidUpdateActiveTransfer(nil)
                        connection.cancel()
                        return
                    }
                    sendNextChunk()
                })
            }

            sendNextChunk()
        })
    }

    // MARK: - HTTP Response Helpers

    private func sendJSON(
        on connection: NWConnection,
        status: String,
        extraHeaders: [String: String] = [:],
        payload: [String: Any],
        closeAfter: Bool,
        onSent: (() -> Void)? = nil
    ) {
        let data = (try? JSONSerialization.data(withJSONObject: payload)) ?? Data("{}".utf8)
        sendSimpleResponse(
            on: connection,
            status: status,
            contentType: "application/json; charset=utf-8",
            extraHeaders: extraHeaders,
            body: data,
            closeAfter: closeAfter,
            onSent: onSent
        )
    }

    private func sendSimpleResponse(
        on connection: NWConnection,
        status: String,
        contentType: String,
        extraHeaders: [String: String] = [:],
        body: Data,
        closeAfter: Bool,
        onSent: (() -> Void)? = nil
    ) {
        var lines: [String] = [
            "HTTP/1.1 \(status)",
            "Content-Type: \(contentType)",
            "Content-Length: \(body.count)",
            "X-Content-Type-Options: nosniff",
            "X-Frame-Options: DENY",
            "Referrer-Policy: no-referrer",
            "Permissions-Policy: camera=(), geolocation=(), microphone=()",
            "Vary: Sec-Fetch-Dest, Sec-Fetch-Mode, Sec-Fetch-Site",
            "Cache-Control: no-store, no-cache, must-revalidate, private",
            "Pragma: no-cache",
            "Connection: \(closeAfter ? "close" : "keep-alive")"
        ]
        for (k, v) in extraHeaders {
            lines.append("\(k): \(v)")
        }
        lines.append("\r\n")

        var packet = Data(lines.joined(separator: "\r\n").utf8)
        packet.append(body)

        connection.send(content: packet, completion: .contentProcessed { _ in
            if closeAfter {
                connection.cancel()
            } else {
                onSent?()
            }
        })
    }

    private func constantTimeEquals(_ a: String, _ b: String) -> Bool {
        let aBytes = Array(a.utf8)
        let bBytes = Array(b.utf8)
        guard aBytes.count == bBytes.count else { return false }
        var diff: UInt8 = 0
        for i in 0..<aBytes.count {
            diff |= (aBytes[i] ^ bBytes[i])
        }
        return diff == 0
    }
}
