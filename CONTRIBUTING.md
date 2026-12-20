# Contributing to EnclaveDrop

Thank you for your interest in contributing to **EnclaveDrop**!

EnclaveDrop is built around a few strict engineering and security invariants. Please read these before opening an issue or pull request so your contribution lands smoothly.

## Core Design Principles (Non-Negotiables)

1. **100% Offline (Zero Outbound Internet Calls):**
   - EnclaveDrop must **never** initiate outbound connections to the internet.
   - Do not add analytics, telemetry, crash reporters, external fonts/CDNs, remote images, STUN/TURN servers, or automatic update checks.
   - Running `strings dist/EnclaveDrop.app/Contents/MacOS/EnclaveDrop | grep -E "https?://[a-zA-Z0-9]" | grep -v "w3.org/2000/svg"` must always output zero matches.

2. **Zero Third-Party Swift Package Dependencies:**
   - EnclaveDrop compiles exclusively against Apple's first-party system frameworks (`SwiftUI`, `AppKit`, `Network`, `Security`, `CryptoKit`, `AVFoundation`, `CoreImage`, `ImageIO`, `UserNotifications`) and standard macOS system tools (`/usr/bin/ditto`, `/usr/bin/iconutil`).
   - Keeping the dependency tree at zero prevents supply-chain attacks and keeps the native binary around ~1.1 MB.

3. **Zero Phone Setup / 100% Banking & UPI App Compatibility:**
   - Never require users to enable Android *Developer Options*, *USB Debugging*, or *ADB*.
   - Never require users to install custom CA `.crt` certificates on their phone (which trigger RASP anti-MITM blocks in banking and UPI apps), and never require a companion APK.

4. **Classified-Grade Security Invariants:**
   - Optical-Key 256-bit `ChaCha20-Poly1305` (RFC 8439 AEAD) end-to-end encryption with domain-separated AAD on all payloads; the master key must travel strictly via the optical QR `#` fragment and never over Wi-Fi.
   - Single-interface socket binding (`NWParameters.requiredLocalEndpoint`).
   - Mutual 6-digit verification + single-use QR token burn + `X-EnclaveDrop-CSRF` & `?dl=` capability enforcement.
   - Owner-only `0600` POSIX permissions on all saved incoming files and `0700` on vault directories.
   - Zero `innerHTML` / `outerHTML` / `eval` sinks in `MobileWebUI.swift`.

## Local Development Workflow

### Prerequisites
- macOS 15.0 or newer
- Apple Command Line Tools (`xcode-select --install`)

### 1. Build the Native App Bundle
```bash
./build_app.sh
```
Verify that compilation finishes with **zero warnings and zero errors**.

### 2. Run the 25-Vector Security & Streaming Verification Suite
Every pull request must pass all 25 vectors in `scripts/verify_server.swift`:
```bash
TMPBIN="$(mktemp)" && swiftc -O -parse-as-library \
  Sources/EnclaveDrop/NetworkUtils.swift \
  Sources/EnclaveDrop/OpticalKeyCipher.swift \
  Sources/EnclaveDrop/TransferModels.swift \
  Sources/EnclaveDrop/ClipboardVault.swift \
  Sources/EnclaveDrop/ZipArchiveService.swift \
  Sources/EnclaveDrop/MediaIntelligenceService.swift \
  Sources/EnclaveDrop/ChunkedUploadManager.swift \
  Sources/EnclaveDrop/MacNotificationService.swift \
  Sources/EnclaveDrop/MobileWebUI.swift \
  Sources/EnclaveDrop/HTTPStreamServer.swift \
  scripts/verify_server.swift \
  -o "$TMPBIN" && "$TMPBIN" && rm -f "$TMPBIN"
```

### 3. Build Release DMG / ZIP Artifacts (Optional)
```bash
chmod +x scripts/package_release.sh
./scripts/package_release.sh 1.0.0
```

## Reporting Security Issues

Please **do not** open a public GitHub issue for security vulnerabilities. Follow the private disclosure instructions in [SECURITY.md](./SECURITY.md) or use GitHub's *Report a vulnerability* tab.

## License

By submitting a contribution, you agree that your contribution is licensed under the project's [LICENSE](./LICENSE) (Apache License 2.0 with Commons Clause License Condition v1.0).
