import SwiftUI
import AppKit

@main
struct EnclaveDropApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var vm = TransferViewModel()
    @Environment(\.openWindow) private var openWindow

    var body: some Scene {
        Window("EnclaveDrop", id: "main") {
            MainWindowView(vm: vm)
                .onAppear {
                    appDelegate.bind(viewModel: vm)
                }
        }
        .defaultSize(width: 900, height: 670)

        MenuBarExtra {
            VStack(alignment: .leading, spacing: 6) {
                if let pending = vm.pendingPairing {
                    Text("Approve \(pending.deviceLabel)?")
                        .font(.headline)
                    Text("Code: \(pending.verificationCode)")
                    Button("Approve Connection") {
                        vm.approvePairing()
                    }
                    Button("Block", role: .destructive) {
                        vm.rejectPairing()
                    }
                    Divider()
                } else if let paired = vm.pairedSession {
                    Text("Paired: \(paired.deviceLabel)")
                    Button("Beam Mac Clipboard to Device") {
                        vm.sendCurrentMacPasteboard()
                    }
                    Button("Disconnect Device") {
                        vm.rotateNewQRSession()
                    }
                    Divider()
                } else if case .listening(let port) = vm.serverState {
                    Text("Ready for QR Scan (Port \(port))")
                    Divider()
                } else {
                    Text("Server Offline (0 Open Ports)")
                    Button("Start Secure Session") {
                        vm.startSession()
                        openWindow(id: "main")
                        NSApp.activate(ignoringOtherApps: true)
                    }
                    Divider()
                }

                Button("Open EnclaveDrop Window") {
                    openWindow(id: "main")
                    NSApp.activate(ignoringOtherApps: true)
                }

                Button("Add Files or Folders to Share...") {
                    openWindow(id: "main")
                    NSApp.activate(ignoringOtherApps: true)
                    vm.pickOutgoingFiles()
                }

                Button("Open Incoming Vault Folder") {
                    vm.openDestinationInFinder()
                }

                if case .listening = vm.serverState {
                    Button("Stop Server") {
                        vm.stopSession()
                    }
                }

                Divider()

                Button("Quit EnclaveDrop") {
                    vm.cleanupOnQuit()
                    NSApplication.shared.terminate(nil)
                }
                .keyboardShortcut("q")
            }
        } label: {
            Image(systemName: menuBarSymbolName)
        }
    }

    private var menuBarSymbolName: String {
        if vm.pendingPairing != nil {
            return "exclamationmark.shield.fill"
        }
        if vm.pairedSession != nil {
            return "checkmark.shield.fill"
        }
        if case .listening = vm.serverState {
            return "arrow.up.arrow.down.circle.fill"
        }
        return "arrow.up.arrow.down.circle"
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private weak var viewModel: TransferViewModel?
    private var pendingOpenedURLs: [URL] = []

    @MainActor
    func bind(viewModel: TransferViewModel) {
        self.viewModel = viewModel
        if !pendingOpenedURLs.isEmpty {
            let queued = pendingOpenedURLs
            pendingOpenedURLs.removeAll()
            viewModel.addOutgoingFileURLs(queued)
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        Task { @MainActor in
            if let vm = self.viewModel {
                if vm.serverState == .stopped {
                    vm.startSession()
                }
                vm.addOutgoingFileURLs(urls)
            } else {
                self.pendingOpenedURLs.append(contentsOf: urls)
            }
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        if Thread.isMainThread {
            MainActor.assumeIsolated {
                viewModel?.cleanupOnQuit()
            }
        } else {
            DispatchQueue.main.sync {
                MainActor.assumeIsolated {
                    viewModel?.cleanupOnQuit()
                }
            }
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return false
    }
}
