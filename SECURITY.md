# EnclaveDrop Security Architecture & Verification

EnclaveDrop is engineered specifically for transferring highly sensitive and confidential files between macOS and mobile devices (Android phones, tablets, iPads, etc.) **100% offline with zero cloud dependencies, zero browser warnings, and zero certificates installed on your phone**.

## 1. 100% Offline / Zero Internet Guarantee

- **Zero External Network Calls**: EnclaveDrop contains **no** analytics, telemetry, crash reporters, update checkers, CDN assets, STUN/TURN servers, or external URLs. It never initiates outbound connections to the internet.
- **Air-Gapped Operation**: Operates seamlessly on an isolated local Wi-Fi network or directly over a phone's Personal Hotspot with mobile data completely turned off.
- **Zero Background Daemons**: When you click **Stop Server** (or quit EnclaveDrop, or after 15 minutes of inactivity), the network listener closes completely (`0` listening ports).

## 2. Optical-Key `ChaCha20-Poly1305` End-to-End Encryption (RFC 8439)

- **Out-of-Band 256-Bit Optical Master Key (`#okey`)**: Each session generates a fresh 256-bit symmetric master key (`SecRandomCopyBytes`) embedded strictly inside the QR code's URL `#` fragment (`http://<lan_ip>:<port>/#pair=<256bit>&okey=<256bit>`). Per RFC 3986, browsers never transmit URL fragments over HTTP, meaning the encryption key travels exclusively across the optical air-gap from the Mac display to the phone camera and is immediately erased from browser history via `history.replaceState`.
- **Authenticated Encryption with Associated Data (AEAD)**: Every pairing proof, status JSON, filename list, clipboard message, thumbnail, and 4 MB upload/download chunk is sealed as `[12-byte random Nonce || Ciphertext || 16-byte Poly1305 Tag]` using Apple `CryptoKit.ChaChaPoly` on macOS and an embedded zero-dependency RFC 8439 `ChaCha20-Poly1305` engine in `MobileWebUI.swift`.
- **Context & Offset-Bound AAD**: Every AEAD seal binds a domain-separated Associated Authenticated Data tag (for example, `enclavedrop-v2:chunk:<uploadId>:<offset>` and `enclavedrop-v2:dl:<targetId>:<offset>`), preventing cross-endpoint replay, chunk reordering, or ciphertext splicing.
- **100% Banking & UPI RASP Safe (Zero Certificates & Zero Developer Options)**: Never touches macOS Keychain, never installs custom Root CA `.crt` certificates into Android's user credential store, and never requires Android Developer Options or ADB. *(Note: Because the local transport URL uses `http://<lan_ip>:<port>`, Chromium browsers display a generic `"Not secure"` origin indicator and may show a `"File can't be downloaded securely"` `Keep` / `Discard` confirmation on client-generated `blob:` downloads; this is expected browser UI behavior and all bytes over Wi-Fi remain authenticated and encrypted under `ChaCha20-Poly1305`.)*
- **Single-Interface Socket Binding**: `NWParameters.requiredLocalEndpoint` binds strictly to the chosen Wi-Fi or Hotspot IPv4 address (never `0.0.0.0` / `*`), preventing accidental exposure across corporate Ethernet or VPN interfaces.

## 3. Authentication, Pairing & Request Isolation

- **Cryptographic Proof-of-QR Pairing & Single-Use Burn**: `POST /api/pair` requires a valid `ChaCha20-Poly1305` envelope sealed under the active optical key containing the one-time 256-bit `pairToken`. Upon approval, the `pairToken` is burned permanently.
- **Mutual 6-Digit Verification & Explicit Mac Approval**: Both screens display a matching 6-digit code; all upload, download, and clipboard routes remain locked (`403`) until the Mac user explicitly clicks **Approve**.
- **Exclusive Session Lock & 5-Strike IP Ban (`429`)**: Only one approved client IP + `enclavedrop_session` (`HttpOnly; SameSite=Strict`) cookie is allowed at a time. Any IP reaching 5 failed pairing, decryption, or authorization checks is locked out for the session.
- **DNS Rebinding, Cross-Port CSRF & Smuggling Defenses**:
  - Enforces exact `Host` and `Origin` header validation (`421 Misdirected Request`) and `Sec-Fetch-Site` Fetch Metadata isolation (`403`).
  - Requires a per-session 256-bit `X-EnclaveDrop-CSRF` header (delivered inside the encrypted status envelope) on all state-mutating `POST` requests and a 128-bit `?dl=` capability token on all encrypted chunk/thumbnail `GET` streams.
  - Rejects `Transfer-Encoding` and duplicate `Content-Length` headers (`400 Bad Request`) and enforces a 15-second header read deadline against Slowloris socket exhaustion.

## 4. Local Filesystem & Metadata Hygiene

- **Owner-Only Permissions (`0600` / `0700`)**: Saved incoming files and temporary `.zip` archives are written with `0600` (`rw-------`) POSIX permissions; destination and auto-sorted subdirectories use `0700` (`rwx------`).
- **External Symlink Escape Blocking**: Dropped folders are scanned before `.zip` packaging; any symlink pointing outside the root folder is rejected.
- **Unicode BiDi & Path Traversal Sanitization**: Encrypted filenames are decrypted only in memory and stripped of directory components, control characters, and Unicode Right-to-Left Override (`U+202E`) spoofing characters.
- **Zero Side-Channel Metadata Leaks**:
  - **Spotlight Suppression**: Writes `.metadata_never_index` automatically to temporary staging folders and (by default) the incoming vault directory.
  - **Privacy-Redacted Notifications**: macOS notifications never display filenames on the lock screen or in Notification Center SQLite databases.
  - **RAM-Only Clipboard & Keyboard Hardening**: Clipboard entries never touch disk, predictive keyboard learning (`autocorrect`, `autocomplete`, `spellcheck`) is disabled, and `Clear-Site-Data` + key zeroization run on disconnect.

## 5. Running the 25-Vector Automated Security Suite

You can audit and verify all 25 cryptographic, AEAD tamper, protocol, smuggling, CSRF, symlink, and filesystem permission invariants locally in seconds:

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
