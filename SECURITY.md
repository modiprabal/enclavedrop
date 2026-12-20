# EnclaveDrop Security Architecture & Verification

EnclaveDrop is engineered specifically for transferring highly sensitive and confidential files between macOS and mobile devices (Android phones, tablets, iPads, etc.) **100% offline with zero cloud dependencies**.

## 1. 100% Offline / Zero Internet Guarantee

- **Zero External Network Calls**: EnclaveDrop contains **no** analytics, telemetry, crash reporters, update checkers, CDN assets, STUN/TURN servers, or external URLs. It never initiates outbound connections to the internet.
- **Air-Gapped Operation**: Operates seamlessly on an isolated local Wi-Fi network or directly over a phone's Personal Hotspot with mobile data completely turned off.
- **Zero Background Daemons**: When you click **Stop Server** (or quit EnclaveDrop, or after 15 minutes of inactivity), the network listener closes completely (`0` listening ports).

## 2. Cryptographic & Transport Defenses

- **Strict TLS 1.3 Only (Mandatory Perfect Forward Secrecy)**: Minimum and maximum TLS versions are locked to `TLS 1.3` (`Network.framework`). TLS 1.2 and older downgrades are rejected at the handshake layer, guaranteeing ephemeral ECDHE forward secrecy on every transfer.
- **In-Memory Ephemeral Session Keys (`kSecImportToMemoryOnly`)**: Session TLS identities live strictly inside process RAM and never modify or pollute the macOS Keychain.
- **RFC-1918 Constrained Personal Local Root CA**: When the optional Personal Local CA is generated (`~/Library/Application Support/EnclaveDrop/PrivateCA/`, directory mode `0700`, private key mode `0600`), the Root CA embeds critical X.509 `nameConstraints` permitting **only** private local IPv4 subnets (`192.168.0.0/16`, `10.0.0.0/8`, `172.16.0.0/12`, `127.0.0.0/8`) and `.enclavedrop.local`. Even if installed on a phone, it is cryptographically incapable of validating any public internet domain or public IP address.
- **Single-Interface Socket Binding**: `NWParameters.requiredLocalEndpoint` binds strictly to the chosen Wi-Fi or Hotspot IPv4 address (never `0.0.0.0` / `*`), preventing accidental exposure across corporate Ethernet or VPN interfaces.

## 3. Authentication, Pairing & Request Isolation

- **One-Time 256-Bit QR Secret in URL Fragment**: The pairing secret is placed in `#pair=<secret>` (never sent in `Referer` headers and immediately scrubbed from browser history via `history.replaceState`), then burned permanently the instant pairing is approved.
- **Mutual 6-Digit Verification & Explicit Mac Approval**: Both screens display a matching 6-digit code; all upload, download, and clipboard routes remain locked (`403`) until the Mac user explicitly clicks **Approve**.
- **Exclusive Session Lock & 5-Strike IP Ban (`429`)**: Only one approved client IP + `__Host-enclavedrop_session` (`Secure; HttpOnly; SameSite=Strict`) cookie is allowed at a time. Any IP reaching 5 failed pairing or authorization checks is locked out for the session.
- **DNS Rebinding, Cross-Port CSRF & Smuggling Defenses**:
  - Enforces exact `Host` and `Origin` header validation (`421 Misdirected Request`) and `Sec-Fetch-Site` Fetch Metadata isolation (`403`).
  - Requires a per-session 256-bit `X-EnclaveDrop-CSRF` header on all state-mutating `POST` requests and a 128-bit `?dl=` capability token on all file/ZIP/thumbnail `GET` streams.
  - Rejects `Transfer-Encoding` and duplicate `Content-Length` headers (`400 Bad Request`) and enforces a 15-second header read deadline against Slowloris socket exhaustion.

## 4. Local Filesystem & Metadata Hygiene

- **Owner-Only Permissions (`0600` / `0700`)**: Saved incoming files and temporary `.zip` archives are written with `0600` (`rw-------`) POSIX permissions; destination and auto-sorted subdirectories use `0700` (`rwx------`).
- **External Symlink Escape Blocking**: Dropped folders are scanned before `.zip` packaging; any symlink pointing outside the root folder is rejected.
- **Unicode BiDi & Path Traversal Sanitization**: Strips directory components, control characters, and Unicode Right-to-Left Override (`U+202E`) spoofing characters.
- **Zero Side-Channel Metadata Leaks**:
  - **Spotlight Suppression**: Writes `.metadata_never_index` automatically to temporary staging folders and (by default) the incoming vault directory.
  - **Privacy-Redacted Notifications**: macOS notifications never display filenames on the lock screen or in Notification Center SQLite databases.
  - **RAM-Only Clipboard & Keyboard Hardening**: Clipboard entries never touch disk, predictive keyboard learning (`autocorrect`, `autocomplete`, `spellcheck`) is disabled, and `Clear-Site-Data` + DOM scrubbing run on disconnect.

## 5. Running the 25-Vector Automated Security Suite

You can audit and verify all 25 cryptographic, protocol, smuggling, CSRF, symlink, and filesystem permission invariants locally in seconds:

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
