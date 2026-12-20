# Changelog

All notable changes to **EnclaveDrop** will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-12-20

### Added
- **Pure Native SwiftUI macOS App & Menu Bar Extra (`~1.1 MB`):** Zero external dependencies, single-interface TLS 1.3 listener, live transfer speed indicators, 15-minute idle auto-stop watchdog, and Drag-to-Dock / Finder `Open With` integration.
- **Zero-Trust QR Pairing & Mutual 6-Digit Verification:** Single-use 256-bit pairing token passed via URL `#pair` fragment (scrubbed immediately from browser history), mutual 6-digit approval code on both devices, permanent QR token burn upon approval, and 5-strike brute-force IP lockout (`429`).
- **RFC-1918 Constrained Personal Local Root CA:** One-click private Mac CA generator embedding critical X.509 `nameConstraints` restricted exclusively to private local subnets (`192.168.0.0/16`, `10.0.0.0/8`, `172.16.0.0/12`, `127.0.0.0/8`, and `.enclavedrop.local`) for zero-warning mobile HTTPS connections.
- **16 MB Resumable Chunked Streaming:** Constant-memory streaming uploads and HTTP `206 Partial Content` (`Range`) downloads for multi-gigabyte 4K/8K videos, automatic Wi-Fi blip retries, disk-backed offset resume, full-file SHA-256 verification, and mobile Web `WakeLock` support.
- **Camera-Roll & Media Smarts:** Lazy size-first SHA-256 duplicate skipping, configurable auto-folder sorting (`Photos/`, `Videos/`, `RAW/`, `Audio/`, `Archives/`, `Documents/`, or `YYYY-MM/`), live 160px JPEG thumbnails, and native mobile Share Sheet integration (`navigator.share`).
- **Folder Drop & Single-ZIP Batch Downloads:** Automatic symlink-audited `.zip` packaging when dropping Finder folders, plus one-tap **Save All as ZIP** (`/api/download-all.zip`) when multiple files are queued.
- **RAM-Only Bidirectional Encrypted Clipboard:** Ephemeral session text/URL pad with predictive keyboard caching disabled and automatic memory wipe + `Clear-Site-Data` on disconnect.
- **Classified Data Hygiene & 25-Vector Security Suite:** Strict `0600` file and `0700` directory permissions, `.metadata_never_index` Spotlight suppression, filename-redacted macOS completion notifications, DNS-rebinding `Host`/`Origin` validation (`421`), `X-EnclaveDrop-CSRF` + `?dl=` capability enforcement, HTTP request-smuggling blocking (`400`), and `scripts/verify_server.swift` automated verification harness.
