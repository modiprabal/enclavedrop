# Changelog

All notable changes to **EnclaveDrop** will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.1.0] - 2026-12-20

### Changed
- **Optical-Key `ChaCha20-Poly1305` End-to-End Encryption (100% UPI & Banking-App Safe):** Replaced self-signed HTTPS and Personal Local Root CA certificates with out-of-band Optical-Key RFC 8439 `ChaCha20-Poly1305` AEAD (`OpticalKeyCipher.swift` via `CryptoKit.ChaChaPoly` on macOS paired with an embedded pure-JS RFC 8439 engine in `MobileWebUI.swift`).
- **Zero Chrome Warnings & Zero Phone Certificates:** Mobile browsers now open instantaneously with zero *"Your connection is not private"* warning screens and zero `.crt` certificates installed in Android's user credential store, eliminating RASP certificate blocks in strict UPI and banking apps while keeping the 256-bit master key (`#okey`) completely off Wi-Fi.
- **4 MB AEAD Chunked Bidirectional Transfers:** Upgraded uploads, Mac-to-Phone chunked downloads (`/api/dl-chunk/...`), thumbnails, batch ZIP downloads, and RAM clipboard sync to domain-separated `ChaCha20-Poly1305` authenticated envelopes.

### Removed
- Removed `PrivateRootCAManager.swift` and `TLSIdentityProvider.swift` so zero certificates are ever generated on disk, in macOS Keychain, or on mobile devices.

## [1.0.0] - 2026-12-20

### Added
- **Pure Native SwiftUI macOS App & Menu Bar Extra (`~1.1 MB`):** Zero external dependencies, single-interface listener, live transfer speed indicators, 15-minute idle auto-stop watchdog, and Drag-to-Dock / Finder `Open With` integration.
- **Zero-Trust QR Pairing & Mutual 6-Digit Verification:** Single-use 256-bit pairing token passed via URL `#` fragment (scrubbed immediately from browser history), mutual 6-digit approval code on both devices, permanent QR token burn upon approval, and 5-strike brute-force IP lockout (`429`).
- **Resumable Chunked Streaming:** Bounded-memory streaming uploads and downloads for multi-gigabyte 4K/8K videos, automatic Wi-Fi blip retries, disk-backed offset resume, full-file SHA-256 verification, and mobile Web `WakeLock` support.
- **Camera-Roll & Media Smarts:** Lazy size-first SHA-256 duplicate skipping, configurable auto-folder sorting (`Photos/`, `Videos/`, `RAW/`, `Audio/`, `Archives/`, `Documents/`, or `YYYY-MM/`), live 160px JPEG thumbnails, and native mobile Share Sheet integration (`navigator.share`).
- **Folder Drop & Single-ZIP Batch Downloads:** Automatic symlink-audited `.zip` packaging when dropping Finder folders, plus one-tap **Save All as ZIP** when multiple files are queued.
- **RAM-Only Bidirectional Encrypted Clipboard:** Ephemeral session text/URL pad with predictive keyboard caching disabled and automatic memory wipe + `Clear-Site-Data` on disconnect.
- **Classified Data Hygiene & 25-Vector Security Suite:** Strict `0600` file and `0700` directory permissions, `.metadata_never_index` Spotlight suppression, filename-redacted macOS completion notifications, DNS-rebinding `Host`/`Origin` validation (`421`), `X-EnclaveDrop-CSRF` + `?dl=` capability enforcement, HTTP request-smuggling blocking (`400`), and `scripts/verify_server.swift` automated verification harness.
