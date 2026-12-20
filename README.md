<div align="center">

<img src="assets/app-icon-256.png" alt="EnclaveDrop macOS App Icon" width="144" height="144" />

# EnclaveDrop

### 100% Offline, Classified-Grade Two-Way File & Clipboard Transfer Between Mac and Android (`Mac <-> Android`)

**Bidirectional (`Phone <-> Mac`) &bull; Zero Phone App &bull; Zero Certificates & Zero Developer Options (100% UPI & Banking-App Safe) &bull; Optical `ChaCha20-Poly1305` E2EE &bull; ~1.1 MB Native Swift**

[![Platform](https://img.shields.io/badge/macOS-15.0%2B-0A3666?style=flat-square)](#installation--quick-start)
[![Language](https://img.shields.io/badge/Swift-Pure%20Native%20(~1.1%20MB)-0EA5E9?style=flat-square)](#project-structure)
[![Offline](https://img.shields.io/badge/Internet%20Calls-0%20(100%25%20Offline)-059669?style=flat-square)](#100-offline-guarantee)
[![Crypto](https://img.shields.io/badge/E2EE-Optical%20ChaCha20--Poly1305-0284C7?style=flat-square)](#optical-key-end-to-end-encryption-architecture)
[![Security](https://img.shields.io/badge/Security%20Audit-25%2F25%20Vectors%20Passing-10B981?style=flat-square)](./SECURITY.md)
[![License](https://img.shields.io/badge/License-Apache%202.0%20%2B%20Commons%20Clause-334155?style=flat-square)](./LICENSE)

[**Why EnclaveDrop?**](#why-enclavedrop-exists) &bull;
[**Competitor Comparison**](#enclavedrop-vs-existing-alternatives) &bull;
[**Optical-Key E2EE**](#optical-key-end-to-end-encryption-architecture) &bull;
[**Features**](#key-features) &bull;
[**Quick Start**](#installation--quick-start) &bull;
[**FAQ**](#frequently-asked-questions)

<br />

<img src="assets/hero-banner.png" alt="EnclaveDrop Offline Bidirectional Encrypted Mac and Android Vault Illustration" width="840" />

</div>

---

## True Two-Way Transfer (`Android <-> Mac`)

Unlike one-way receivers or single-direction CLI tools, **EnclaveDrop** provides a full bidirectional workspace in a single session:

- **Android / Phone -> Mac:** Stream original-quality photos, RAW (`.dng`) files, documents, and multi-gigabyte 4K/8K videos straight to your Mac vault (`~/Downloads/EnclaveDrop`) with **4 MB resumable AEAD-sealed chunking**, **lazy SHA-256 duplicate skipping**, and **smart auto-folders** (`Photos/`, `Videos/`, `RAW/`, `Documents/`, or `YYYY-MM/`).
- **Mac -> Android / Phone:** Drag files or entire Finder folders onto the EnclaveDrop window (or straight onto the macOS Dock icon) to make them immediately downloadable on your phone with **encrypted photo/video thumbnails**, one-tap **Save All as ZIP**, and native **Share Sheet** forwarding (`navigator.share`).
- **Mac <-> Android Clipboard:** Beam links, notes, or OTP codes in **both directions** inside an end-to-end encrypted RAM-only scratchpad that wipes itself automatically on disconnect.

---

## Why EnclaveDrop Exists

Transferring large 4K/8K videos, RAW photos, folders, and confidential documents between a **Mac** and an **Android phone** (Samsung Galaxy S24/S25 Ultra, Google Pixel, OnePlus, Nothing, Xiaomi, Motorola) has remained broken for years.

Every existing category forces a frustrating compromise:

1. **The Banking & UPI RASP Conflict (`ADB` & Custom `.crt` Certificates Break Mobile Banking):**  
   - Fast ADB utilities require enabling Android **Developer Options** and *USB / Wireless Debugging*. Modern banking apps, Indian UPI payment apps, government ID wallets, and corporate MDM profiles **block payments whenever Developer Options is enabled**.  
   - Worse, local HTTPS tools either force annoying *"Your connection is not private"* browser warnings on every session **or** ask you to install a custom Root CA `.crt` certificate on your phone, which triggers strict banking RASP *"Invalid Certificate Installation Detected"* blocks.
2. **The macOS USB `MTP` Nightmare:**  
   macOS has no native MTP driver, and Google officially discontinued *Android File Transfer*. MTP only permits **one USB claim at a time** (crashing whenever Google Drive, Photos, Preview, or Image Capture probes the port), stalls on `DCIM` folders with thousands of photos, and frequently drops halfway through 10+ GB 4K/8K video transfers.
3. **Cloud & WebRTC Privacy / Memory Limits:**  
   Uploading sensitive contracts or multi-gigabyte videos to cloud drives just to move them across your desk wastes bandwidth and exposes private files to third-party servers. Browser WebRTC drop tools (*Snapdrop*, *PairDrop*) rely on public cloud signaling servers by default and buffer data in browser RAM, crashing mobile tabs on large 8K video files.
4. **Paid Subscriptions & Heavy Runtimes:**  
   Commercial Mac and Android transfer apps lock two-way file transfers behind \$20 to \$40/year subscriptions (often restricting free tiers to one direction only), while cross-platform tools bundle 80 to 200 MB runtimes and require installing apps on **both** devices.

**EnclaveDrop** eliminates every single compromise: a **~1.1 MB pure native SwiftUI macOS menu-bar and desktop app** with **zero third-party dependencies** that opens instantaneously in Chrome on Android with **zero browser warnings**, **zero phone certificates**, and **zero Developer Options**, while sealing every byte end-to-end with **Optical-Key 256-bit `ChaCha20-Poly1305` (RFC 8439 AEAD)**.

---

## EnclaveDrop vs. Existing Alternatives

Here is an honest, side-by-side comparison against the most widely used Mac and Android file transfer tools:

| Feature / Security Property | **EnclaveDrop** | **LocalSend** | **OpenMTP** | **NearDrop** | **PairDrop / Snapdrop** | **MacDroid** | **`qrcp`** |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **Connection Transport** | Local Wi-Fi / Hotspot (Optical E2EE) | Local Wi-Fi (HTTPS) | USB Cable (MTP / ADB) | Local Wi-Fi (Quick Share) | WebRTC + Signaling Server | USB / Wi-Fi (MTP / ADB) | Local Wi-Fi (CLI) |
| **App Required on Phone** | **None (Built-in Browser)** | Required on both | None | None (Built-in Quick Share) | None (Browser) | None | None (Browser) |
| **UPI & Banking-App Safe (0 Dev Options & 0 Phone Certs)** | **Yes (100% RASP Safe)** | Yes | MTP: Yes / ADB: **No** | Yes | Yes | MTP: Yes / ADB: **No** | Plain HTTP or TLS warning |
| **Zero Browser TLS Warning Screens** | **Yes (Instant Load)** | Needs native app | N/A (USB) | N/A (Quick Share) | Yes (Public cloud URL) | N/A | Plain HTTP only |
| **100% Offline (`0` Internet / Signaling Calls)** | **Yes (Verified Binary)** | Yes | Yes (Telemetry opt-out) | Yes | **No** (Public signaling by default) | License / update checks | Yes |
| **Works on Air-Gapped Phone Hotspot (Data OFF)** | **Yes** | Yes | USB cable required | Often fails without LAN mDNS | **No** (Needs signaling) | USB cable | Yes |
| **Two-Way Transfer (Mac <-> Phone)** | **Yes (Full Workspace)** | Yes | Yes | **Partial** (Primarily Phone -> Mac) | Yes | Paid Pro only (Free is 1-way) | 1 direction per command |
| **Out-of-Band Optical Key (`ChaCha20-Poly1305` E2EE)** | **Yes (256-Bit Optical Key)** | Self-signed TLS on LAN | USB plaintext | Quick Share encryption | DTLS via signaling server | Local connection | Plain HTTP or self-signed |
| **Resumable Chunking for 20+ GB 8K Video** | **Yes (4 MB AEAD Chunks)** | Streaming (No disk resume) | MTP often drops | Yes | **No** (WebRTC RAM limits) | ADB mode only | No |
| **Single-Use QR Burn + Mutual 6-Digit Approval** | **Yes** | Optional PIN | No | Accept prompt | Room / Pair code | No | URL path token only |
| **SHA-256 Camera-Roll Duplicate Skipping** | **Yes (Lazy Size-First)** | No | No | No | No | No | No |
| **Folder Drop -> Auto-ZIP & "Save All as ZIP"** | **Yes** | Folder send (needs app) | Folder copy | Multiple files | Multiple files / ZIP | Yes (Paid) | Yes (`--zip`) |
| **Two-Way RAM-Only Encrypted Clipboard** | **Yes (Auto-Wiped)** | Text message send | No | Text/URL share | Text message | No | No |
| **Owner-Only `0600` Vault & Spotlight Block** | **Yes (Default)** | No (`0644`) | No (`0644`) | No (`0644`) | Browser Downloads | No (`0644`) | No (`0644`) |
| **Mac Footprint & Stack** | **~1.1 MB Native Swift** | ~85 MB Flutter | ~180 MB Electron | ~2 MB Native Swift | Browser Tab | ~45 MB Commercial | ~15 MB Go CLI |
| **Cost** | **Free** | Free | Free | Free | Free | **\$20+/yr Paid Pro** | Free |

### When to Choose EnclaveDrop vs. Another Tool

- **Choose EnclaveDrop** when you want **zero apps and zero certificates installed on your phone**, **100% compatibility with strict banking and UPI apps** (Developer Options stays OFF and Android's user certificate store stays empty), **zero browser privacy warning screens**, **classified-grade Optical-Key `ChaCha20-Poly1305` end-to-end encryption** (`0600` permissions, Spotlight suppression, single-interface binding, mutual 6-digit verification), and **bulletproof 4K/8K camera-roll backups** with SHA-256 duplicate skipping and auto-resumable AEAD chunks.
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

## Optical-Key End-to-End Encryption Architecture

Why does Optical-Key `ChaCha20-Poly1305` outperform local self-signed HTTPS?

1. **Zero Browser Warnings & Zero Phone Certificates:** Mobile browsers open `http://<lan_ip>:<port>` instantaneously with zero `"Your connection is not private"` screens and zero custom CA certificates installed on Android (keeping strict UPI and banking apps 100% happy).
2. **True Out-of-Band Key Exchange (Stronger Against Active Wi-Fi MITM):** In self-signed HTTPS, clicking *"Proceed anyway"* trusts whichever key was presented over Wi-Fi. In EnclaveDrop, the **256-bit master encryption key (`okey`)** is embedded inside the QR code's `#` URL fragment (`#pair=<256bit>&okey=<256bit>`). Per RFC 3986, browsers **never transmit `#` fragments over the network** - your encryption key jumps strictly optically from your Mac screen to your phone camera lens and is scrubbed from the address bar in milliseconds via `history.replaceState`.
3. **Every Payload Sealed with RFC 8439 `ChaCha20-Poly1305` AEAD:** Hardware-accelerated `CryptoKit.ChaChaPoly` on macOS pairs directly with an embedded zero-dependency RFC 8439 `ChaCha20-Poly1305` engine in the mobile web client. Every pairing request, filename list, clipboard snippet, thumbnail, and 4 MB file chunk carries a fresh 96-bit cryptographic nonce, domain-separated AAD, and a 128-bit Poly1305 authentication tag.

```mermaid
sequenceDiagram
    participant Mac as EnclaveDrop (macOS CryptoKit)
    participant Cam as Optical QR Channel (Air-Gap)
    participant Phone as Mobile Browser (RFC 8439 JS AEAD)
    Note over Mac: Binds socket ONLY to selected LAN/Hotspot IP
    Mac->>Cam: Display QR (#pair=256b_token & okey=256b_master_key)
    Cam->>Phone: Camera reads okey optically (never transmitted over Wi-Fi)
    Note over Phone: Scrubs #pair & #okey from URL & browser history immediately
    Phone->>Mac: GET / (Loads static CSP-nonced client shell; 0 filenames exposed)
    Phone->>Mac: POST /api/pair (ChaCha20-Poly1305 sealed pairing proof)
    Mac-->>Phone: Sealed 6-digit verification code + HttpOnly SameSite=Strict cookie
    Note over Mac,Phone: User verifies matching 6-digit code & clicks "Approve" on Mac
    Mac->>Mac: Burn QR token permanently + lock session to single client IP
    Mac-->>Phone: Sealed 256-bit X-EnclaveDrop-CSRF + 128-bit ?dl= capability tokens
    Phone<<->>Mac: Bidirectional 4 MB ChaCha20-Poly1305 AEAD file chunks & RAM clipboard
```

---

## Key Features

### 1. Resumable 4 MB AEAD Chunked Streaming for 4K/8K Videos
- **Low, Bounded Memory Footprint:** Encrypts and streams multi-gigabyte files in authenticated **4 MB `ChaCha20-Poly1305` chunks** (`[12B Nonce || Ciphertext || 16B Poly1305 Tag]`) with offset-bound AAD (`enclavedrop-v2:chunk:<uploadId>:<offset>`) so chunks cannot be reordered, replayed, or spliced.
- **Automatic Interruption Recovery:** Uploads over 4 MB automatically retry Wi-Fi blips with exponential backoff and clean disk rollback on mid-chunk drops. If a 25 GB 8K video loses connection at 88%, re-selecting the file resumes directly from 88%.
- **Mobile Screen Wake Lock & Live Decryption Progress:** Keeps mobile browsers awake during large transfers (`navigator.wakeLock`) and displays live MB/s decryption progress on Mac-to-Phone downloads.

### 2. 100% Banking & UPI App Safe by Design
- **Zero Developer Options:** Never uses ADB or USB Debugging.
- **Zero Installed Phone Certificates:** Never installs a user CA `.crt` in Android's credential store, avoiding RASP anti-MITM triggers in banking and UPI apps (such as *Kredit.Pe*, *HDFC*, *ICICI*, *SBI YONO*, *BHIM*, *GPay*, and *PhonePe*).
- **Zero Chrome Warning Screens:** Scanning the QR code opens your encrypted transfer vault immediately.

### 3. Camera-Roll & Media Smarts
- **Lazy Size-First SHA-256 Deduplication:** Scans existing file sizes first and computes SHA-256 hashes only when byte counts match, skipping already-backed-up photos and videos near-instantly even across folders with 10,000+ media files.
- **Smart Auto-Folders:** Sort incoming files automatically by media type (`Photos/`, `Videos/`, `RAW/` for Samsung Expert RAW `.dng` / `.arw` / `.cr2` / `.nef`, `Audio/`, `Archives/`, `Documents/`), by month (`YYYY-MM/`), or into a single flat folder.
- **Encrypted Photo/Video Thumbnails + Native Share Sheet:** Streams ChaCha20-Poly1305 sealed 160px JPEG previews decrypted in-browser alongside a native **Share** button (`navigator.share`) to send Mac screenshots or PDFs straight into WhatsApp, Signal, Telegram, or Gmail.

### 4. Everyday Mac Workflow & Classified Vault Hygiene
- **Drag-to-Dock, Folder Auto-ZIP & "Save All as ZIP":** Drag files or entire folders onto the EnclaveDrop window or macOS Dock icon. Folders are scanned to reject external symlinks before zipping, and queuing 2+ files exposes a single-tap encrypted **Save All as ZIP** archive on your phone.
- **Bidirectional RAM-Only Encrypted Clipboard:** Share links, notes, or OTPs in memory with predictive keyboard learning disabled; wiped automatically on disconnect (`Clear-Site-Data`).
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

> **Expected Chrome Android UI Note (Not a Bug):** Because EnclaveDrop uses an `http://<local_ip>:<port>` transport so you never have to install custom CA certificates that break strict UPI and banking apps, Chrome displays a `"Not secure"` label in the address bar and may prompt `"File can't be downloaded securely"` (**Discard** / **Keep**) when saving `.zip` or document files from Mac to Phone. This is normal browser behavior for local IP URLs: your files are already decrypted and verified in-browser via **256-bit Optical `ChaCha20-Poly1305` E2EE**, so simply tap **Keep** (or tap **Share** to save via Android's native Share Sheet with zero prompt).

---

## Automated 25-Vector Security Audit

EnclaveDrop includes an adversarial security verification suite ([scripts/verify_server.swift](./scripts/verify_server.swift)) testing Optical `ChaCha20-Poly1305` seal/open roundtrips, tampered Poly1305 tag & mismatched AAD rejection, unencrypted Wi-Fi pairing rejection (`403`), external symlink escape blocking, DOM XSS sink absence, single-interface `lsof` binding, HTTP `Transfer-Encoding` & duplicate `Content-Length` smuggling (`400`), DNS rebinding (`421`), 5-strike brute-force IP lockouts (`429`), zero-plaintext wire status verification, cross-port CSRF & `?dl=` capability enforcement (`403`), inner SHA-256 tamper rejection (`422`), Unicode BiDi RLO stripping, `0600`/`0700` POSIX permissions, resumable encrypted chunked recovery, and zero macOS Keychain / certificate pollution:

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

Read [SECURITY.md](./SECURITY.md) for the complete cryptographic and protocol specification.

---

## Frequently Asked Questions

<details>
<summary><strong>Where do files sent from my Mac land on my phone?</strong></summary>
<br />
They save directly to your phone's standard <strong>Downloads</strong> folder (<code>/storage/emulated/0/Download</code> in Samsung <em>My Files</em> / Google <em>Files</em> on Android, or the <em>Files</em> app on iPhone/iPad). Any photos or videos automatically appear inside your phone's Gallery under the <em>Download</em> album, or you can tap <strong>Share</strong> inside EnclaveDrop to decrypt and forward a file directly into another app.
</details>

<details>
<summary><strong>Why doesn't EnclaveDrop trigger banking or UPI "Developer Options" or "Invalid Certificate" errors?</strong></summary>
<br />
Strict mobile banking and UPI apps scan Android for two things: enabled <strong>Developer Options / ADB</strong> and user-installed <strong>CA certificates</strong> in Android's credential store. Because EnclaveDrop transfers your 256-bit master key optically via the QR code's <code>#</code> URL fragment and runs RFC 8439 <code>ChaCha20-Poly1305</code> end-to-end encryption directly inside the web client over local HTTP, you never enable Developer Options, never install any certificate on your phone, and never see Chrome privacy warning screens.
</details>

<details>
<summary><strong>Can someone else on the same Wi-Fi read my filenames, clipboard, or files since the URL starts with <code>http://</code>?</strong></summary>
<br />
No. Only the static application shell HTML is served on <code>GET /</code> (which contains zero user data or filenames). Every API payload, filename, thumbnail, clipboard message, and 4 MB file chunk transmitted over Wi-Fi is encrypted and authenticated with your 256-bit <code>ChaCha20-Poly1305</code> optical key, which was never sent over Wi-Fi in the first place.
</details>

<details>
<summary><strong>Why does Chrome show <code>"Not secure"</code> in the URL bar or <code>"File can't be downloaded securely"</code> (Discard / Keep) on Mac-to-Phone downloads?</strong></summary>
<br />
This is expected Chrome Android behavior and <strong>not a bug or security leak</strong>. Chrome checks only whether the URL bar begins with <code>http://</code> vs. <code>https://</code>; it cannot inspect that EnclaveDrop already verified and decrypted the file inside JavaScript using your 256-bit Optical <code>ChaCha20-Poly1305</code> key (<code>blob:http://192.168.x.x/...</code>). Using local <code>http://</code> + application-layer E2EE is an intentional design choice so you never install custom Root CA certificates on Android that trigger RASP blocks in banking and UPI apps. Tap <strong>Keep</strong> to save the verified file, or tap <strong>Share</strong> next to any file (up to ~120 MB) to hand it directly to Android's native Share Sheet without triggering Chrome's download manager prompt.
</details>

<details>
<summary><strong>Does EnclaveDrop compress or strip EXIF metadata from photos, RAW files, or 8K videos?</strong></summary>
<br />
Never. Every file is decrypted bit-for-bit identically and verified against a full-file SHA-256 hash before being committed to disk.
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
│   ├── EnclaveDropApp.swift           # SwiftUI Window + MenuBarExtra + Dock/Finder drop delegate
│   ├── MainWindowView.swift           # Native macOS split-view workspace UI
│   ├── TransferViewModel.swift        # Session lifecycle, optical key rotation & notifications
│   ├── HTTPStreamServer.swift         # Single-interface ChaCha20-Poly1305 E2EE HTTP/1.1 engine
│   ├── OpticalKeyCipher.swift         # 256-bit CryptoKit ChaChaPoly AEAD & single-IP parameters
│   ├── ChunkedUploadManager.swift     # Resumable chunked streaming & disk rollback engine
│   ├── MediaIntelligenceService.swift # Lazy SHA-256 deduplication, auto-folders & thumbnails
│   ├── ZipArchiveService.swift        # Symlink-audited folder packaging & single-ZIP bundles
│   ├── ClipboardVault.swift           # Thread-safe RAM-only bidirectional clipboard vault
│   ├── MacNotificationService.swift   # Privacy-redacted macOS completion notifications
│   ├── MobileWebUI.swift              # CSP-nonced client with embedded pure-JS RFC 8439 AEAD
│   ├── QRCodeGenerator.swift          # CoreImage vector-crisp QR generator
│   ├── NetworkUtils.swift             # LAN interface discovery, BiDi sanitization & SHA-256
│   └── TransferModels.swift           # Core domain models
├── scripts/
│   ├── build_icons.swift              # Apple HIG squircle icon & AppIcon.icns generator
│   ├── package_release.sh             # Builds drag-to-Applications .dmg, .zip & SHA256SUMS.txt
│   └── verify_server.swift            # 25-vector adversarial E2EE & streaming test suite
├── SECURITY.md                        # Threat model & cryptographic architecture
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
