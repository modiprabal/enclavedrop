import SwiftUI
import UniformTypeIdentifiers

struct MainWindowView: View {
    @ObservedObject var vm: TransferViewModel

    var body: some View {
        VStack(spacing: 0) {
            topHeaderBar
            Divider()

            if let pending = vm.pendingPairing {
                pairingApprovalBanner(pending)
                Divider()
            }

            if let active = vm.activeTransfer {
                activeTransferBanner(active)
                Divider()
            }

            HSplitView {
                leftConnectionColumn
                    .frame(minWidth: 320, idealWidth: 350, maxWidth: 390)

                rightWorkspaceColumn
                    .frame(minWidth: 480, idealWidth: 560)
            }
        }
        .frame(minWidth: 840, minHeight: 620)
        .onAppear {
            if vm.serverState == .stopped {
                vm.startSession()
            }
        }
    }

    // MARK: - Top Bar

    private var topHeaderBar: some View {
        HStack(spacing: 14) {
            if let appIcon = NSApp.applicationIconImage {
                Image(nsImage: appIcon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 38, height: 38)
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(LinearGradient(colors: [.cyan, .blue], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 36, height: 36)
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text("EnclaveDrop")
                        .font(.headline)
                    Text("100% Offline")
                        .font(.caption2.weight(.semibold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.blue.opacity(0.14), in: Capsule())
                        .foregroundStyle(.blue)
                    if vm.signedByPrivateCA {
                        Text("Trusted CA")
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.green.opacity(0.16), in: Capsule())
                            .foregroundStyle(.green)
                    }
                }
                Text(statusSubtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if !vm.interfaces.isEmpty {
                Picker("Network", selection: $vm.selectedInterface) {
                    ForEach(vm.interfaces) { iface in
                        Text(iface.displayName).tag(Optional(iface))
                    }
                }
                .pickerStyle(.menu)
                .frame(maxWidth: 220)
                .onChange(of: vm.selectedInterface) { _, _ in
                    if case .listening = vm.serverState {
                        vm.startSession()
                    }
                }
            }

            Button {
                vm.refreshNetworkInterfaces()
            } label: {
                Image(systemName: "arrow.clockwise")
            }
            .help("Refresh network interfaces")

            switch vm.serverState {
            case .stopped, .error:
                Button("Start Secure Session") {
                    vm.startSession()
                }
                .buttonStyle(.borderedProminent)
            case .starting:
                ProgressView()
                    .controlSize(.small)
            case .listening:
                Button("Stop Server") {
                    vm.stopSession()
                }
                .buttonStyle(.bordered)
                .tint(.red)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(.bar)
    }

    private var statusSubtitle: String {
        switch vm.serverState {
        case .stopped:
            return "Offline (Zero open ports on your Mac)"
        case .starting:
            return "Generating ephemeral in-memory TLS identity..."
        case .listening(let port):
            if let paired = vm.pairedSession {
                return "Paired & Encrypted with \(paired.deviceLabel) (\(paired.clientIP)) on port \(port)"
            }
            return "Listening over TLS 1.3 on port \(port) - Waiting for QR scan (Zero internet calls)"
        case .error(let msg):
            return msg
        }
    }

    // MARK: - Approval Prompt Banner

    private func pairingApprovalBanner(_ req: PendingPairingRequest) -> some View {
        HStack(spacing: 16) {
            Image(systemName: "checkmark.shield.fill")
                .font(.system(size: 28))
                .foregroundStyle(.orange)

            VStack(alignment: .leading, spacing: 3) {
                Text("Approve \(req.deviceLabel) (\(req.clientIP))?")
                    .font(.headline)
                Text("Verify that your device displays matching code:")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Text(req.verificationCode)
                .font(.system(size: 22, weight: .bold, design: .monospaced))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.orange.opacity(0.15), in: RoundedRectangle(cornerRadius: 8))

            Spacer()

            Button("Block", role: .destructive) {
                vm.rejectPairing()
            }
            .buttonStyle(.bordered)

            Button("Approve") {
                vm.approvePairing()
            }
            .buttonStyle(.borderedProminent)
            .tint(.green)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(Color.orange.opacity(0.08))
    }

    // MARK: - Active Streaming Transfer Banner

    private func activeTransferBanner(_ active: ActiveTransferProgress) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label(active.direction.rawValue, systemImage: active.direction == .phoneToMac ? "arrow.down.circle.fill" : "arrow.up.circle.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.blue)
                Text(active.filename)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)
                Spacer()
                Text(String(format: "%.1f MB/s", active.speedMBps))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                Text("\(Int(active.fractionCompleted * 100))%")
                    .font(.caption.weight(.bold).monospacedDigit())
            }

            ProgressView(value: active.fractionCompleted)
                .progressViewStyle(.linear)

            Text("\(NetworkUtils.formatBytes(active.bytesTransferred)) of \(NetworkUtils.formatBytes(active.totalBytes))")
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .background(Color.blue.opacity(0.06))
    }

    // MARK: - Left Column (Pairing, Media Rules & Private CA Security)

    private var leftConnectionColumn: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let paired = vm.pairedSession {
                    pairedDeviceCard(paired)
                } else {
                    qrPairingCard
                }

                destinationAndMediaRulesCard
                privateCASecurityCard
            }
            .padding(16)
        }
    }

    private var qrPairingCard: some View {
        VStack(spacing: 11) {
            Text("Scan with Phone Camera")
                .font(.headline)

            if let img = vm.qrImage {
                Image(nsImage: img)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 186, height: 186)
                    .padding(11)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 14))
                    .shadow(color: .black.opacity(0.08), radius: 6, y: 2)

                Button {
                    vm.rotateNewQRSession()
                } label: {
                    Label("Rotate One-Time QR", systemImage: "key.radiowaves.forward")
                }
                .controlSize(.small)

                if vm.signedByPrivateCA {
                    Text("Signed by your Personal Root CA. Phones with your CA installed connect with zero TLS warnings.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                } else {
                    Text("First scan per session: tap Advanced -> Proceed in Chrome/Samsung Internet, or enable Personal CA below for zero warnings.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            } else if case .stopped = vm.serverState {
                VStack(spacing: 10) {
                    Image(systemName: "power.circle")
                        .font(.system(size: 38))
                        .foregroundStyle(.secondary)
                    Text("Server is turned off.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Button("Start Secure Session") {
                        vm.startSession()
                    }
                    .buttonStyle(.borderedProminent)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
            } else if case .error(let err) = vm.serverState {
                VStack(spacing: 8) {
                    Image(systemName: "wifi.exclamationmark")
                        .font(.system(size: 30))
                        .foregroundStyle(.red)
                    Text(err)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }
                .padding(.vertical, 14)
            } else {
                ProgressView()
                    .padding(.vertical, 36)
            }
        }
        .padding(15)
        .frame(maxWidth: .infinity)
        .background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 14))
    }

    private func pairedDeviceCard(_ session: PairedDeviceSession) -> some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack {
                Image(systemName: "iphone.gen3")
                    .font(.title2)
                    .foregroundStyle(.green)
                VStack(alignment: .leading, spacing: 2) {
                    Text(session.deviceLabel)
                        .font(.headline)
                    Text("IP: \(session.clientIP) - Code \(session.verificationCode)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }

            Label("Single-device session lock active. QR token burned.", systemImage: "lock.fill")
                .font(.caption)
                .foregroundStyle(.green)

            Button(role: .destructive) {
                vm.rotateNewQRSession()
            } label: {
                Label("Disconnect & New QR", systemImage: "xmark.shield")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
        .padding(15)
        .background(Color.green.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.green.opacity(0.25), lineWidth: 1)
        )
    }

    private var destinationAndMediaRulesCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Incoming Storage & Media Smarts", systemImage: "folder.fill.badge.gearshape")
                .font(.subheadline.weight(.semibold))

            Text(vm.destinationFolder.path)
                .font(.caption.monospaced())
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .truncationMode(.middle)

            HStack(spacing: 8) {
                Button("Change...") {
                    vm.chooseDestinationFolder()
                }
                .controlSize(.small)

                Button("Open in Finder") {
                    vm.openDestinationInFinder()
                }
                .controlSize(.small)
            }

            Divider()

            VStack(alignment: .leading, spacing: 4) {
                Text("Auto-Organize Incoming Files:")
                    .font(.caption.weight(.medium))
                Picker("Auto-Sort", selection: $vm.autoFolderMode) {
                    ForEach(AutoFolderMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
            }

            Toggle("Skip duplicate files (SHA-256)", isOn: $vm.skipDuplicates)
                .font(.caption)

            Toggle("Block Spotlight indexing (.metadata_never_index)", isOn: $vm.blockSpotlightIndexing)
                .font(.caption)

            Toggle("Privacy-redacted macOS notifications", isOn: $vm.notificationsEnabled)
                .font(.caption)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 12))
    }

    private var privateCASecurityCard: some View {
        VStack(alignment: .leading, spacing: 9) {
            Label("Zero-Warning TLS & Security", systemImage: "checkmark.seal.text.page.fill")
                .font(.subheadline.weight(.semibold))

            if vm.privateCAStatus.isInstalled {
                Text("Personal Root CA Active (\(vm.privateCAStatus.fingerprintSHA256.prefix(14))...)")
                    .font(.caption)
                    .foregroundStyle(.green)

                Text("Once paired, open 'Zero TLS Warnings Setup' on your phone to install EnclaveDrop-Personal-CA.crt once.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)

                HStack(spacing: 8) {
                    Button("Reveal .crt") {
                        vm.revealPersonalCACertificate()
                    }
                    .controlSize(.small)

                    Button("Rotate CA") {
                        vm.enableOrRotatePersonalCA()
                    }
                    .controlSize(.small)

                    Button("Remove", role: .destructive) {
                        vm.disablePersonalCA()
                    }
                    .controlSize(.small)
                }
            } else {
                Text("Generate your private Mac CA once (restricted strictly to private LAN IPs) so mobile browsers trust future sessions with zero warnings.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)

                Button {
                    vm.enableOrRotatePersonalCA()
                } label: {
                    Label("Generate Personal Local CA", systemImage: "key.fill")
                }
                .controlSize(.small)
            }

            if let caErr = vm.caErrorMessage {
                Text(caErr)
                    .font(.caption2)
                    .foregroundStyle(.red)
            }

            Divider()

            Toggle("Auto-stop server after 15m idle", isOn: $vm.autoStopOnIdle)
                .font(.caption)

            if !vm.tlsFingerprint.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Session TLS SHA-256 (first 16B):")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text(vm.tlsFingerprint)
                        .font(.system(size: 10, design: .monospaced))
                        .textSelection(.enabled)
                }
            }

            Text("100% Offline Guarantee: EnclaveDrop never connects to the internet, cloud servers, or telemetry endpoints.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Right Column (Outgoing Files/Folders, RAM Clipboard & Completed History)

    private var rightWorkspaceColumn: some View {
        VStack(alignment: .leading, spacing: 14) {
            outgoingDropZoneSection
            Divider()
            encryptedClipboardSection
            Divider()
            completedHistorySection
        }
        .padding(16)
    }

    private var outgoingDropZoneSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Send from Mac to Device", systemImage: "tray.and.arrow.up.fill")
                    .font(.headline)
                if vm.isPackagingFolder {
                    ProgressView()
                        .controlSize(.small)
                    Text("Zipping folder...")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if !vm.outgoingFiles.isEmpty {
                    Button("Clear") {
                        vm.clearOutgoingFiles()
                    }
                    .controlSize(.small)
                }
                Button {
                    vm.pickOutgoingFiles()
                } label: {
                    Label("Add Files or Folders...", systemImage: "plus")
                }
                .controlSize(.small)
                .buttonStyle(.borderedProminent)
            }

            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(
                        vm.isDropTargeted ? Color.accentColor : Color.secondary.opacity(0.3),
                        style: StrokeStyle(lineWidth: vm.isDropTargeted ? 2.5 : 1.5, dash: [6, 4])
                    )
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(vm.isDropTargeted ? Color.accentColor.opacity(0.08) : Color.clear)
                    )

                if vm.outgoingFiles.isEmpty {
                    VStack(spacing: 5) {
                        Image(systemName: "arrow.up.doc.on.clipboard")
                            .font(.title3)
                            .foregroundStyle(.secondary)
                        Text("Drag & drop Mac files or entire folders here (or onto the Dock icon)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                        Text("Folders are automatically zipped; 2+ files get a 'Save All as ZIP' button on your phone.")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                    .padding(12)
                } else {
                    List {
                        ForEach(vm.outgoingFiles) { item in
                            HStack {
                                Image(systemName: item.isPackagedFolderZip ? "doc.zipper" : "doc.fill")
                                    .foregroundStyle(.blue)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(item.name)
                                        .font(.subheadline.weight(.medium))
                                        .lineLimit(1)
                                    Text(NetworkUtils.formatBytes(item.size) + (item.isPackagedFolderZip ? " (Packaged Folder)" : ""))
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button {
                                    vm.removeOutgoingFile(item.id)
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundStyle(.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .listStyle(.plain)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }
            .frame(minHeight: 125, maxHeight: 155)
            .onDrop(of: [.fileURL], isTargeted: $vm.isDropTargeted) { providers in
                handleFileDrop(providers)
            }

            if let folderErr = vm.folderDropErrorMessage {
                Text(folderErr)
                    .font(.caption2)
                    .foregroundStyle(.red)
            }
        }
    }

    private var encryptedClipboardSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Encrypted Session Clipboard (RAM Only)", systemImage: "doc.on.clipboard.fill")
                    .font(.headline)
                Spacer()
                Button {
                    vm.sendCurrentMacPasteboard()
                } label: {
                    Label("Beam Mac Clipboard", systemImage: "paperplane")
                }
                .controlSize(.small)

                if !vm.clipboardMessages.isEmpty {
                    Button("Clear") {
                        vm.clearAllClipboard()
                    }
                    .controlSize(.small)
                }
            }

            HStack(spacing: 8) {
                TextField("Paste a URL, note, or snippet to beam to your paired device...", text: $vm.clipboardDraft)
                    .textFieldStyle(.roundedBorder)
                    .autocorrectionDisabled(true)
                    .onSubmit {
                        vm.sendClipboardDraft()
                    }

                Button("Send") {
                    vm.sendClipboardDraft()
                }
                .disabled(vm.clipboardDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }

            if !vm.clipboardMessages.isEmpty {
                List(vm.clipboardMessages) { msg in
                    HStack(spacing: 8) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(msg.text)
                                .font(.caption)
                                .lineLimit(2)
                                .textSelection(.enabled)
                            Text("From \(msg.sender) at \(msg.formattedTime)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("Copy") {
                            vm.copyMessageToMacPasteboard(msg.text)
                        }
                        .controlSize(.mini)

                        Button {
                            vm.deleteClipboardMessage(msg.id)
                        } label: {
                            Image(systemName: "xmark.circle")
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .listStyle(.plain)
                .frame(minHeight: 72, maxHeight: 110)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
    }

    private var completedHistorySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Verified Session Transfers", systemImage: "checkmark.seal.fill")
                    .font(.headline)
                Spacer()
                Text("\(vm.completedTransfers.count) processed")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if vm.completedTransfers.isEmpty {
                VStack(spacing: 6) {
                    Spacer()
                    Text("No files transferred yet in this session.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.quaternary.opacity(0.2), in: RoundedRectangle(cornerRadius: 12))
            } else {
                List(vm.completedTransfers) { item in
                    HStack(spacing: 10) {
                        Image(systemName: item.isDuplicateSkipped
                              ? "arrow.triangle.2.circlepath.circle.fill"
                              : (item.direction == .phoneToMac ? "arrow.down.circle.fill" : "arrow.up.circle.fill"))
                            .foregroundStyle(item.isDuplicateSkipped ? .orange : (item.direction == .phoneToMac ? .green : .blue))
                            .font(.title3)

                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text((item.subfolderLabel.isEmpty ? "" : "\(item.subfolderLabel)/") + item.filename)
                                    .font(.subheadline.weight(.medium))
                                    .lineLimit(1)
                                if item.isDuplicateSkipped {
                                    Text("Duplicate Skipped")
                                        .font(.caption2.weight(.semibold))
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 1)
                                        .background(Color.orange.opacity(0.15), in: Capsule())
                                        .foregroundStyle(.orange)
                                }
                            }
                            Text("\(item.direction.rawValue) - \(NetworkUtils.formatBytes(item.sizeBytes)) - \(String(format: "%.1f MB/s", item.averageSpeedMBps)) - SHA-256: \(item.sha256Short)")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        if let url = item.savedURL {
                            Button {
                                vm.revealFileInFinder(url)
                            } label: {
                                Image(systemName: "magnifyingglass.circle")
                            }
                            .buttonStyle(.borderless)
                            .help("Reveal in Finder")
                        }
                    }
                    .padding(.vertical, 2)
                }
                .listStyle(.inset)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
        .frame(maxHeight: .infinity)
    }

    private func handleFileDrop(_ providers: [NSItemProvider]) -> Bool {
        var accepted = false
        for provider in providers {
            if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
                accepted = true
                provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                    let resolvedURL: URL?
                    if let data = item as? Data {
                        resolvedURL = URL(dataRepresentation: data, relativeTo: nil)
                    } else if let url = item as? URL {
                        resolvedURL = url
                    } else {
                        resolvedURL = nil
                    }
                    if let url = resolvedURL {
                        Task { @MainActor in
                            vm.addOutgoingFileURLs([url])
                        }
                    }
                }
            }
        }
        return accepted
    }
}
