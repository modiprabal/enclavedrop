import Foundation
import AppKit
import UserNotifications

final class MacNotificationService: NSObject, UNUserNotificationCenterDelegate {
    static let shared = MacNotificationService()

    private static let savedFilePathUserInfoKey = "savedFilePath"

    override init() {
        super.init()
    }

    func configureIfBundledApp() {
        guard Bundle.main.bundleIdentifier != nil,
              Bundle.main.bundleURL.pathExtension == "app" else {
            return
        }

        let center = UNUserNotificationCenter.current()
        center.delegate = self
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    func notifyTransferCompleted(
        filename: String,
        count: Int,
        savedURL: URL?,
        isDuplicateSkipped: Bool = false
    ) {
        guard Bundle.main.bundleIdentifier != nil,
              Bundle.main.bundleURL.pathExtension == "app" else {
            return
        }

        let content = UNMutableNotificationContent()
        // Classified privacy: never include sensitive filenames in macOS Notification Center banners or SQLite logs
        if isDuplicateSkipped {
            content.title = "EnclaveDrop - Duplicate Skipped"
            if count > 1 {
                content.body = "Skipped \(count) duplicate files already present in your encrypted destination folder."
            } else {
                content.body = "Skipped 1 duplicate file with an identical SHA-256 hash."
            }
        } else if count > 1 {
            content.title = "EnclaveDrop - Transfer Complete"
            content.body = "Verified and saved \(count) files to your private destination folder."
        } else {
            content.title = "EnclaveDrop - Transfer Complete"
            content.body = "Verified and saved 1 file to your private destination folder."
        }

        content.sound = .default
        if let savedURL = savedURL {
            content.userInfo[Self.savedFilePathUserInfoKey] = savedURL.path
        }

        let request = UNNotificationRequest(
            identifier: "enclavedrop.transfer.\(UUID().uuidString)",
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
    }

    // MARK: - UNUserNotificationCenterDelegate

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let userInfo = response.notification.request.content.userInfo
        if let savedPath = userInfo[Self.savedFilePathUserInfoKey] as? String,
           !savedPath.isEmpty {
            let targetURL = URL(fileURLWithPath: savedPath)
            let revealBlock = {
                Self.revealInFinder(targetURL)
            }
            if Thread.isMainThread {
                revealBlock()
            } else {
                DispatchQueue.main.async(execute: revealBlock)
            }
        }
        completionHandler()
    }

    private static func revealInFinder(_ url: URL) {
        let fm = FileManager.default
        var isDirectory: ObjCBool = false
        if fm.fileExists(atPath: url.path, isDirectory: &isDirectory) {
            if isDirectory.boolValue {
                NSWorkspace.shared.open(url)
            } else {
                NSWorkspace.shared.activateFileViewerSelecting([url])
            }
        } else {
            let parentFolder = url.deletingLastPathComponent()
            if fm.fileExists(atPath: parentFolder.path) {
                NSWorkspace.shared.open(parentFolder)
            }
        }
    }
}
