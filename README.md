<div align="center">

<img src="assets/app-icon-256.png" alt="EnclaveDrop macOS App Icon" width="144" height="144" />

# EnclaveDrop

### 100% Offline, Classified-Grade Two-Way File & Clipboard Transfer Between Mac and Android (`Mac <-> Android`)

**Bidirectional (`Phone <-> Mac`) &bull; Zero Phone App &bull; Zero Developer Options (Banking-App Safe) &bull; Strict TLS 1.3 &bull; ~1.1 MB Native Swift**

[![Platform](https://img.shields.io/badge/macOS-15.0%2B-0A3666?style=flat-square)](#installation--quick-start)
[![Language](https://img.shields.io/badge/Swift-Pure%20Native%20(~1.1%20MB)-0EA5E9?style=flat-square)](#project-structure)
[![Offline](https://img.shields.io/badge/Internet%20Calls-0%20(100%25%20Offline)-059669?style=flat-square)](#100-offline-guarantee)
[![Security](https://img.shields.io/badge/Security%20Audit-25%2F25%20Vectors%20Passing-10B981?style=flat-square)](./SECURITY.md)
[![Dependencies](https://img.shields.io/badge/3rd--Party%20Dependencies-0-6366F1?style=flat-square)](#contributing)
[![License](https://img.shields.io/badge/License-Apache%202.0%20%2B%20Commons%20Clause-334155?style=flat-square)](./LICENSE)

[**Why EnclaveDrop?**](#why-enclavedrop-exists) &bull;
[**Competitor Comparison**](#enclavedrop-vs-existing-alternatives) &bull;
[**Security & Offline Proof**](#100-offline-guarantee) &bull;
[**Features**](#key-features) &bull;
[**Quick Start**](#installation--quick-start) &bull;
[**FAQ**](#frequently-asked-questions)

<br />

<img src="assets/hero-banner.png" alt="EnclaveDrop Offline Bidirectional Encrypted Mac and Android Vault Illustration" width="840" />

</div>

---

## True Two-Way Transfer (`Android <-> Mac`)

Unlike one-way receivers or single-direction CLI tools, **EnclaveDrop** provides a full bidirectional workspace in a single session:

- **Android / Phone -> Mac:** Stream original-quality photos, RAW (`.dng`) files, documents, and multi-gigabyte 4K/8K videos straight to your Mac vault (`~/Downloads/EnclaveDrop`) with **16 MB resumable chunking**, **lazy SHA-256 duplicate skipping**, and **smart auto-folders** (`Photos/`, `Videos/`, `RAW/`, `Documents/`, or `YYYY-MM/`).
- **Mac -> Android / Phone:** Drag files or entire Finder folders onto the EnclaveDrop window (or straight onto the macOS Dock icon) to make them immediately downloadable on your phone with **live photo/video thumbnails**, one-tap **Save All as ZIP**, and native **Share Sheet** forwarding (`navigator.share`).
- **Mac <-> Android Clipboard:** Beam links, notes, or OTP codes in **both directions** inside an encrypted RAM-only scratchpad that wipes itself automatically on disconnect.

---

## Why EnclaveDrop Exists

Transferring large 4K/8K videos, RAW photos, folders, and confidential documents between a **Mac** and an **Android phone** (Samsung Galaxy S24/S25 Ultra, Google Pixel, OnePlus, Nothing, Xiaomi, Motorola) has remained broken for years.

Every existing category forces a frustrating compromise:

1. **The Banking-App Conflict (`ADB` Tools Break Mobile Banking):**  
   Fast ADB-based utilities require turning on Android **Developer Options** and *USB / Wireless Debugging*. Modern banking apps, UPI payment wallets, government ID apps, and corporate MDM profiles **block login whenever Developer Options is enabled**. Toggling Developer Options on and off every time you transfer a file is unworkable.
2. **The macOS USB `MTP` Nightmare:**  
   macOS has no native MTP driver, and Google officially discontinued *Android File Transfer*. MTP only permits **one USB claim at a time** (crashing whenever Google Drive, Photos, Preview, or Image Capture probes the port), stalls on `DCIM` folders with thousands of photos, and frequently drops halfway through 10+ GB 4K/8K video transfers.
3. **Cloud & WebRTC Privacy / Memory Limits:**  
   Uploading sensitive contracts or multi-gigabyte videos to cloud drives just to move them across your desk wastes bandwidth and exposes private files to third-party servers. Browser WebRTC drop tools (*Snapdrop*, *PairDrop*) rely on public cloud signaling servers by default and buffer data in browser RAM, crashing mobile tabs on large 8K video files.
4. **Paid Subscriptions & Heavy Runtimes:**  
   Commercial Mac and Android transfer apps lock two-way file transfers behind \$20 to \$40/year subscriptions (often restricting free tiers to one direction only), while cross-platform tools bundle 80 to 200 MB runtimes and require installing apps on **both** devices.

**EnclaveDrop** eliminates all four problems: a **~1.1 MB pure native SwiftUI macOS menu-bar and desktop app** with **zero third-party dependencies** that pairs via a **single-use cryptographic QR code** directly with your phone's built-in browser over **strict TLS 1.3**.

---

## EnclaveDrop vs. Existing Alternatives

Here is an honest, side-by-side comparison against the most widely used Mac and Android file transfer tools:

| Feature / Security Property | **EnclaveDrop** | **LocalSend** | **OpenMTP** | **NearDrop** | **PairDrop / Snapdrop** | **MacDroid** | **`qrcp`** |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **Connection Transport** | Local Wi-Fi or Hotspot (HTTPS) | Local Wi-Fi (HTTPS) | USB Cable (MTP / ADB) | Local Wi-Fi (Quick Share) | WebRTC + Signaling Server | USB / Wi-Fi (MTP / ADB) | Local Wi-Fi (CLI) |
| **App Required on Phone** | **None (Built-in Browser)** | Required on both | None | None (Built-in Quick Share) | None (Browser) | None | None (Browser) |
| **Banking-App Safe (Developer Options OFF)** | **Yes** | Yes | MTP: Yes / ADB: **No** | Yes | Yes | MTP: Yes / ADB: **No** | Yes |
| **100% Offline (`0` Internet / Signaling Calls)** | **Yes (Verified Binary)** | Yes | Yes (Telemetry opt-out) | Yes | **No** (Public signaling by default) | License / update checks | Yes |
| **Works on Air-Gapped Phone Hotspot (Data OFF)** | **Yes** | Yes | USB cable required | Often fails without LAN mDNS | **No** (Needs signaling) | USB cable | Yes |
| **Two-Way Transfer (Mac <-> Phone)** | **Yes (Full Workspace)** | Yes | Yes | **Partial** (Primarily Phone -> Mac) | Yes | Paid Pro only (Free is 1-way) | 1 direction per command |
| **Resumable 16 MB Chunking for 20+ GB 8K Video** | **Yes (Auto-Resume)** | Streaming (No disk resume) | MTP often drops | Yes | **No** (WebRTC RAM limits) | ADB mode only | No |
| **Strict TLS 1.3 Only + Constrained Local CA** | **Yes (RFC-1918 Locked CA)** | Self-signed TLS | USB plaintext | Quick Share encryption | DTLS + Public CA | Local connection | Optional self-signed TLS |
| **Single-Use QR Burn + Mutual 6-Digit Approval** | **Yes** | Optional PIN | No | Accept prompt | Room / Pair code | No | URL path token only |
| **SHA-256 Camera-Roll Duplicate Skipping** | **Yes (Lazy Size-First)** | No | No | No | No | No | No |
| **Folder Drop -> Auto-ZIP & "Save All as ZIP"** | **Yes** | Folder send (needs app) | Folder copy | Multiple files | Multiple files / ZIP | Yes (Paid) | Yes (`--zip`) |
| **Two-Way RAM-Only Encrypted Clipboard** | **Yes (Auto-Wiped)** | Text message send | No | Text/URL share | Text message | No | No |
| **Owner-Only `0600` Vault & Spotlight Block** | **Yes (Default)** | No (`0644`) | No (`0644`) | No (`0644`) | Browser Downloads | No (`0644`) | No (`0644`) |
| **Mac Footprint & Stack** | **~1.1 MB Native Swift** | ~85 MB Flutter | ~180 MB Electron | ~2 MB Native Swift | Browser Tab | ~45 MB Commercial | ~15 MB Go CLI |
| **Cost** | **Free** | Free | Free | Free | Free | **\$20+/yr Paid Pro** | Free |

### When to Choose EnclaveDrop vs. Another Tool

- **Choose EnclaveDrop** when you want **zero apps installed on your phone**, **100% compatibility with strict mobile banking apps** (Developer Options stays OFF), **classified-grade local TLS 1.3 security** (`0600` permissions, Spotlight suppression, single-interface binding, mutual 6-digit verification), and **bulletproof 4K/8K camera-roll backups** with SHA-256 duplicate skipping and auto-resumable 16 MB chunks.
- **Choose LocalSend** if you regularly share between Windows, Linux, Android, and iOS all together and don't mind installing a dedicated app on every single device.
- **Choose NearDrop** if you only ever send 1 or 2 quick photos one-way from Android's built-in Quick Share sheet to your Mac Downloads folder.
- **Choose a USB ADB CLI** if you don't use banking apps that check Developer Options and need raw shell access to `/sdcard/` over a USB 3 cable.

---

## 100% Offline Guarantee

EnclaveDrop is built for journalists, executives, engineers, lawyers, researchers, and privacy-conscious users transferring **highly confidential or classified files**:

- **Zero Outbound Internet Calls:** EnclaveDrop contains **no** analytics, telemetry, crash reporters, update checkers, external fonts/CDNs, or cloud signaling servers.
- **Zero Third-Party Dependencies:** Built 100% on Apple's native system frameworks (`SwiftUI`, `Network`, `Security`, `CryptoKit`, `AVFoundation`, `CoreImage`), eliminating third-party supply-chain risks.
- **Audit the Binary Yourself in 2 Seconds:**
  ```bash
  strings dist/EnclaveDrop.app/Contents/MacOS/EnclaveDrop | grep -E "https?://[a-zA-Z0-9]" | grep -v "w3.org/2000/svg"
  # Output: (empty - zero external internet URLs; only the standard W3C inline SVG XML namespace exists)
  ```
- **Zero Background Ports:** Clicking **Stop Server** (or quitting EnclaveDrop, or letting the 15-minute idle watchdog trigger) closes the socket completely (`0` open ports).

---

## Zero-Trust Local Pairing Architecture

Even on shared Wi-Fi, no other device on the network can inspect queued files, push uploads, or hijack your session without physically scanning your Mac screen **and** passing manual 6-digit verification on your Mac:

```mermaid
sequenceDiagram
    participant Mac as EnclaveDrop (macOS)
    participant Phone as Mobile Browser (Android / iOS)
    Note over Mac: Binds TLS 1.3 socket ONLY to selected LAN/Hotspot IP
    Mac->>Mac: Generate in-memory TLS key + 256-bit one-time QR secret
    Phone->>Mac: Scan QR -> GET / (HTTPS TLS 1.3; #pair=secret stays client-side)
    Note over Phone: Scrubs #pair secret from address bar & history immediately
    Phone->>Mac: POST /api/pair (submits 256-bit secret over TLS 1.3)
    Mac-->>Phone: Issue HttpOnly __Host- cookie + 6-digit SAS code (transfers locked 403)
    Note over Mac,Phone: User verifies matching 6-digit code & clicks "Approve" on Mac
    Mac->>Mac: Burn QR secret permanently + lock session to single client IP
    Mac-->>Phone: Issue 256-bit X-EnclaveDrop-CSRF + 128-bit ?dl= capability tokens
    Phone<<->>Mac: Bidirectional streaming transfers & RAM clipboard unlocked
```

---

## Key Features

### 1. Resumable 16 MB Chunked Streaming for 4K/8K Videos
- **Flat `< 2 MB` RAM Usage:** Streams multi-gigabyte files directly to and from disk in 256 KB blocks without buffering whole files in memory.
- **Automatic Interruption Recovery:** Files over 8 MB automatically upload in verified **16 MB chunks** with exponential-backoff retries on Wi-Fi blips and clean disk rollback on mid-chunk drops. If a 25 GB 8K video loses connection at 88%, re-selecting the file resumes directly from 88%.
- **Mobile Screen Wake Lock & HTTP `206` Byte Ranges:** Keeps mobile browsers awake during long uploads (`navigator.wakeLock`) and supports resumable HTTP `Range` downloads for Android's native Download Manager.

### 2. Zero-Warning Personal Local Root CA (`RFC-1918` Constrained)
- Browsers normally display a one-time *"Your connection is not private"* warning on self-signed local IP certificates.
- Clicking **Generate Personal Local CA** creates a private Root CA on your Mac (`0700` folder, `0600` private key). Installing `EnclaveDrop-Personal-CA.crt` once on your phone gives every future session an instant **trusted HTTPS padlock with zero warnings**.
- **Cryptographic Blast-Radius Lock:** The Root CA embeds critical X.509 **`nameConstraints`** permitting **only** RFC-1918 private local subnets (`192.168.0.0/16`, `10.0.0.0/8`, `172.16.0.0/12`, `127.0.0.0/8`) and `.enclavedrop.local`. Even when trusted on your phone, it is cryptographically incapable of ever signing a valid certificate for `google.com`, banking domains, or any public IP.

### 3. Camera-Roll & Media Smarts
- **Lazy Size-First SHA-256 Deduplication:** Scans existing file sizes first and computes SHA-256 hashes only when byte counts match, skipping already-backed-up photos and videos near-instantly even across folders with 10,000+ media files.
- **Smart Auto-Folders:** Sort incoming files automatically by media type (`Photos/`, `Videos/`, `RAW/` for Samsung Expert RAW `.dng` / `.arw` / `.cr2` / `.nef`, `Audio/`, `Archives/`, `Documents/`), by month (`YYYY-MM/`), or into a single flat folder.
- **Live Photo/Video Thumbnails + Native Share Sheet:** Renders cached 160px JPEG previews on your phone alongside a native **Share** button (`navigator.share`) to send Mac screenshots or PDFs straight into WhatsApp, Signal, Telegram, or Gmail.

### 4. Everyday Mac Workflow & Classified Vault Hygiene
- **Drag-to-Dock, Folder Auto-ZIP & "Save All as ZIP":** Drag files or entire folders onto the EnclaveDrop window or macOS Dock icon. Folders are scanned to reject external symlinks before zipping, and queuing 2+ files exposes a single-tap **Save All as ZIP** archive on your phone.
- **Bidirectional RAM-Only Clipboard:** Share links, notes, or OTPs in memory with predictive keyboard learning disabled; wiped automatically on disconnect (`Clear-Site-Data`).
- **Classified Storage Defaults:** Saved files default to **`0600` (`rw-------`, owner-only)** inside **`0700`** directories, `.metadata_never_index` prevents macOS Spotlight indexing, and macOS completion banners redact filenames from your lock screen.

---

## Installation & Quick Start

### Option A: Build From Source in 10 Seconds (Recommended)

Requires macOS 15.0+ and Apple Command Line Tools (`xcode-select --install`):

```bash
git clone https://github.com/modiprabal/enclavedrop.git
cd enclavedrop
./build_app.sh
cp -R dist/EnclaveDrop.app /Applications/
open /Applications/EnclaveDrop.app
```

### Option B: Download Prebuilt `.dmg` From GitHub Releases

1. Download `EnclaveDrop-v1.0.0-macOS.dmg` from **Releases** (and optionally verify its checksum against `SHA256SUMS.txt`).
2. Open the `.dmg` and drag **EnclaveDrop.app** into **Applications**.
3. *First-launch note for community builds without a paid Apple Developer ID:* If macOS Gatekeeper shows an unverified-developer prompt, run:
   ```bash
   xattr -cr /Applications/EnclaveDrop.app
   ```
   (Or compile directly from source in one command using `./build_app.sh` above, which signs locally on your Mac with zero Gatekeeper prompts.)

### Pairing Modes: Home Wi-Fi vs. Air-Gapped Travel Hotspot

1. **At Home (Local Wi-Fi Router):** Keep your Mac and phone on the same Wi-Fi network, open **EnclaveDrop**, scan the QR code with your phone camera, confirm the **6-digit verification code**, and click **Approve** on your Mac.
2. **Away / Travel / Air-Gapped Mode (Personal Hotspot):** Turn **on** your phone's **Personal Hotspot** (you can even turn **Mobile Data OFF** for complete air-gapped isolation), connect your Mac Wi-Fi directly to your phone, click the refresh (`↻`) button in EnclaveDrop, and scan the QR code.

---

## Automated 25-Vector Security Audit

EnclaveDrop includes an adversarial security verification suite ([scripts/verify_server.swift](./scripts/verify_server.swift)) testing X.509 `nameConstraints` public-domain rejection, external symlink escape blocking, DOM XSS sink absence, single-interface `lsof` binding, TLS 1.2 downgrade rejection, HTTP `Transfer-Encoding` & duplicate `Content-Length` smuggling (`400`), DNS rebinding (`421`), 5-strike brute-force IP lockouts (`429`), cross-port CSRF & `?dl=` capability enforcement (`403`), SHA-256 tamper rejection (`422`), Unicode BiDi RLO stripping, `0600`/`0700` POSIX permissions, resumable chunked recovery, and zero macOS Keychain leakage:

```bash
TMPBIN="$(mktemp)" && swiftc -O -parse-as-library \
  Sources/EnclaveDrop/NetworkUtils.swift \
  Sources/EnclaveDrop/PrivateRootCAManager.swift \
  Sources/EnclaveDrop/TLSIdentityProvider.swift \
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

Read [SECURITY.md](./SECURITY.md) for the complete cryptographic and protocol specification.

---

## Frequently Asked Questions

<details>
<summary><strong>Where do files sent from my Mac land on my phone?</strong></summary>
<br />
They save directly to your phone's standard <strong>Downloads</strong> folder (<code>/storage/emulated/0/Download</code> in Samsung <em>My Files</em> / Google <em>Files</em> on Android, or the <em>Files</em> app on iPhone/iPad). Any photos or videos automatically appear inside your phone's Gallery under the <em>Download</em> album, or you can tap <strong>Share</strong> inside EnclaveDrop to forward a file directly into another app.
</details>

<details>
<summary><strong>Why does Chrome say "Your connection is not private" on my very first scan?</strong></summary>
<br />
Your connection <strong>is</strong> TLS 1.3 encrypted! Browsers show that prompt on the first scan only because public certificate authorities (like Let's Encrypt) never issue certificates for private local Wi-Fi IP addresses (<code>192.168.x.x</code>). Tap <strong>Advanced -&gt; Proceed</strong> once and verify the matching 6-digit code on your Mac, or enable EnclaveDrop's one-time <strong>Personal Local CA</strong> in the sidebar to get a trusted padlock with zero warnings permanently.
</details>

<details>
<summary><strong>Does EnclaveDrop compress or strip EXIF metadata from photos, RAW files, or 8K videos?</strong></summary>
<br />
Never. Every file is streamed bit-for-bit identically and verified against a full-file SHA-256 hash before being committed to disk.
</details>

<details>
<summary><strong>Which phones and browsers are supported?</strong></summary>
<br />
Any device with a modern web browser (Chrome, Samsung Internet, Brave, Firefox, Edge, Safari) across Android (Samsung Galaxy, Google Pixel, OnePlus, Nothing, Xiaomi, Oppo, Vivo, Sony, Motorola), iOS/iPadOS, Windows, and Linux.
</details>

---

## Project Structure

```text
.
├── Package.swift                      # Zero-dependency Swift Package manifest (macOS 15+)
├── build_app.sh                       # Compiles release binary & signs dist/EnclaveDrop.app
├── assets/                            # AppIcon.icns, macOS squircle PNGs, SVG logo & hero banner
├── Sources/EnclaveDrop/
│   ├── EnclaveDropApp.swift            # SwiftUI Window + MenuBarExtra + Dock/Finder drop delegate
│   ├── MainWindowView.swift           # Native macOS split-view workspace UI
│   ├── TransferViewModel.swift        # Session lifecycle, idle watchdog & debounced notifications
│   ├── HTTPStreamServer.swift         # Pure Network.framework TLS 1.3 streaming HTTP/1.1 engine
│   ├── TLSIdentityProvider.swift      # Ephemeral in-memory PKCS#12 TLS 1.3 identity builder
│   ├── PrivateRootCAManager.swift     # RFC-1918 nameConstraints Personal Local Root CA manager
│   ├── ChunkedUploadManager.swift     # Resumable 16 MB chunked streaming & disk rollback engine
│   ├── MediaIntelligenceService.swift # Lazy SHA-256 deduplication, auto-folders & thumbnails
│   ├── ZipArchiveService.swift        # Symlink-audited folder packaging & single-ZIP bundles
│   ├── ClipboardVault.swift           # Thread-safe RAM-only bidirectional clipboard vault
│   ├── MacNotificationService.swift   # Privacy-redacted macOS completion notifications
│   ├── MobileWebUI.swift              # CSP-nonced, dark-mode mobile transfer web client
│   ├── QRCodeGenerator.swift          # CoreImage vector-crisp QR generator
│   ├── NetworkUtils.swift             # LAN interface discovery, BiDi sanitization & SHA-256
│   └── TransferModels.swift           # Core domain models
├── scripts/
│   ├── build_icons.swift              # Apple HIG squircle icon & AppIcon.icns generator
│   ├── package_release.sh             # Builds drag-to-Applications .dmg, .zip & SHA256SUMS.txt
│   └── verify_server.swift            # 25-vector adversarial security & streaming test suite
├── SECURITY.md                        # Threat model & security architecture
├── CONTRIBUTING.md                    # Developer workflow & security invariants
├── CODE_OF_CONDUCT.md                 # Contributor Covenant v2.1
├── CHANGELOG.md                       # Release history
└── LICENSE                            # Apache 2.0 + Commons Clause v1.0
```

## Contributing

Contributions, bug reports, and security reviews are welcome! Please read [CONTRIBUTING.md](./CONTRIBUTING.md) before submitting a pull request.

## License

Copyright (c) 2026 Prabal Modi.

Available under **Apache License, Version 2.0 with Commons Clause License Condition v1.0** ([LICENSE](./LICENSE)). Free to view, audit, build, modify, and use personally or internally; selling the software or offering paid commercial products or services derived from it is strictly prohibited.
