import Foundation

enum MobileWebUI {
    static let iconSVG: String = #"""
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256">
  <defs>
    <linearGradient id="g" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#071326"/>
      <stop offset="52%" stop-color="#0A3666"/>
      <stop offset="100%" stop-color="#0EA5E9"/>
    </linearGradient>
  </defs>
  <rect x="16" y="16" width="224" height="224" rx="52" fill="url(#g)"/>
  <path d="M128 46 L194 72 V126 C194 169 165 201 128 214 C91 201 62 169 62 126 V72 Z" fill="#061529" fill-opacity="0.58" stroke="#7DD3FC" stroke-width="10" stroke-linejoin="round"/>
  <path d="M104 106 H158 M142 90 L158 106 L142 122" fill="none" stroke="#F8FAFC" stroke-width="11" stroke-linecap="round" stroke-linejoin="round"/>
  <path d="M152 146 H98 M114 130 L98 146 L114 162" fill="none" stroke="#38BDF8" stroke-width="11" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
"""#

    static let htmlTemplate: String = #"""
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <meta name="color-scheme" content="light dark">
  <link rel="icon" type="image/svg+xml" href="/icon.svg">
  <title>EnclaveDrop | Optical-Key E2EE Vault</title>
  <style nonce="__CSP_NONCE__">
    :root {
      color-scheme: light dark;

      --bg-light: #f4f7fb;
      --bg-dark: #0a0e17;
      --surface-light: #ffffff;
      --surface-dark: #131a28;
      --surface-alt-light: #edf2f9;
      --surface-alt-dark: #1b2436;
      --border-light: #d7e0ec;
      --border-dark: #28354d;
      --text-light: #0f172a;
      --text-dark: #f1f5f9;
      --muted-light: #475569;
      --muted-dark: #94a3b8;
      --brand-light: #0284c7;
      --brand-dark: #38bdf8;
      --brand-fg-light: #ffffff;
      --brand-fg-dark: #06131f;
      --ok-light: #059669;
      --ok-dark: #34d399;
      --warn-light: #b45309;
      --warn-dark: #fbbf24;
      --danger-light: #dc2626;
      --danger-dark: #f87171;

      --bg: var(--bg-light);
      --surface: var(--surface-light);
      --surface-alt: var(--surface-alt-light);
      --border: var(--border-light);
      --text: var(--text-light);
      --muted: var(--muted-light);
      --brand: var(--brand-light);
      --brand-fg: var(--brand-fg-light);
      --ok: var(--ok-light);
      --warn: var(--warn-light);
      --danger: var(--danger-light);

      accent-color: var(--brand);
    }

    @media (prefers-color-scheme: dark) {
      :root {
        --bg: var(--bg-dark);
        --surface: var(--surface-dark);
        --surface-alt: var(--surface-alt-dark);
        --border: var(--border-dark);
        --text: var(--text-dark);
        --muted: var(--muted-dark);
        --brand: var(--brand-dark);
        --brand-fg: var(--brand-fg-dark);
        --ok: var(--ok-dark);
        --warn: var(--warn-dark);
        --danger: var(--danger-dark);
      }
    }

    @supports (color: light-dark(white, black)) {
      :root {
        --bg: light-dark(var(--bg-light), var(--bg-dark));
        --surface: light-dark(var(--surface-light), var(--surface-dark));
        --surface-alt: light-dark(var(--surface-alt-light), var(--surface-alt-dark));
        --border: light-dark(var(--border-light), var(--border-dark));
        --text: light-dark(var(--text-light), var(--text-dark));
        --muted: light-dark(var(--muted-light), var(--muted-dark));
        --brand: light-dark(var(--brand-light), var(--brand-dark));
        --brand-fg: light-dark(var(--brand-fg-light), var(--brand-fg-dark));
        --ok: light-dark(var(--ok-light), var(--ok-dark));
        --warn: light-dark(var(--warn-light), var(--warn-dark));
        --danger: light-dark(var(--danger-light), var(--danger-dark));
      }
    }

    * { box-sizing: border-box; }

    body {
      margin: 0;
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif;
      background: var(--bg);
      color: var(--text);
      line-height: 1.45;
      min-height: 100dvh;
      display: flex;
      flex-direction: column;
    }

    header {
      padding: 15px 18px 12px;
      border-bottom: 1px solid var(--border);
      background: var(--surface);
      display: flex;
      align-items: center;
      justify-content: space-between;
      gap: 12px;
      position: sticky;
      top: 0;
      z-index: 10;
    }

    .brand-row {
      display: flex;
      align-items: center;
      gap: 10px;
    }

    .shield-icon {
      width: 34px;
      height: 34px;
      border-radius: 10px;
      background: var(--brand);
      color: var(--brand-fg);
      display: grid;
      place-items: center;
      flex-shrink: 0;
    }

    h1 {
      font-size: 1.12rem;
      margin: 0;
      font-weight: 700;
      letter-spacing: -0.01em;
    }

    .subtitle {
      font-size: 0.77rem;
      color: var(--muted);
      margin: 0;
    }

    main {
      width: 100%;
      max-width: 580px;
      margin: 0 auto;
      padding: 16px 15px 32px;
      flex: 1;
      display: flex;
      flex-direction: column;
      gap: 15px;
    }

    .card {
      background: var(--surface);
      border: 1px solid var(--border);
      border-radius: 18px;
      padding: 17px;
      box-shadow: 0 4px 16px rgb(0 0 0 / 0.05);
    }

    .card h2 {
      margin: 0 0 5px;
      font-size: 1.01rem;
      font-weight: 650;
    }

    .card p.desc {
      margin: 0 0 13px;
      font-size: 0.85rem;
      color: var(--muted);
    }

    .code-badge {
      font-family: ui-monospace, SFMono-Regular, Menlo, Consolas, monospace;
      font-size: 2rem;
      font-weight: 800;
      letter-spacing: 0.08em;
      text-align: center;
      padding: 15px 12px;
      margin: 14px 0;
      border-radius: 14px;
      background: var(--surface-alt);
      border: 2px dashed var(--brand);
      color: var(--brand);
    }

    .btn-grid {
      display: grid;
      grid-template-columns: 1fr 1fr;
      gap: 10px;
    }

    button, .btn-link {
      appearance: none;
      border: 1px solid transparent;
      border-radius: 12px;
      padding: 12px 14px;
      font-size: 0.9rem;
      font-weight: 650;
      cursor: pointer;
      display: inline-flex;
      align-items: center;
      justify-content: center;
      gap: 7px;
      text-decoration: none;
      transition: transform 0.08s ease, opacity 0.15s ease;
      font-family: inherit;
    }

    button:active, .btn-link:active { transform: scale(0.98); }
    button:disabled { opacity: 0.55; cursor: not-allowed; }

    .btn-primary {
      background: var(--brand);
      color: var(--brand-fg);
    }

    .btn-secondary {
      background: var(--surface-alt);
      color: var(--text);
      border-color: var(--border);
    }

    .btn-compact {
      padding: 7px 11px;
      font-size: 0.8rem;
      border-radius: 10px;
    }

    .btn-danger-outline {
      background: transparent;
      color: var(--danger);
      border-color: var(--border);
      padding: 7px 11px;
      font-size: 0.8rem;
      border-radius: 10px;
    }

    .sr-only-input {
      position: absolute;
      width: 1px;
      height: 1px;
      overflow: hidden;
      clip-path: inset(50%);
      white-space: nowrap;
    }

    .progress-box {
      margin-top: 14px;
      padding: 14px;
      border-radius: 14px;
      background: var(--surface-alt);
      border: 1px solid var(--border);
    }

    .progress-header {
      display: flex;
      justify-content: space-between;
      align-items: baseline;
      gap: 8px;
      margin-bottom: 8px;
      font-size: 0.85rem;
    }

    .progress-filename {
      font-weight: 600;
      overflow: hidden;
      text-overflow: ellipsis;
      white-space: nowrap;
    }

    .progress-stats {
      color: var(--muted);
      font-variant-numeric: tabular-nums;
      flex-shrink: 0;
    }

    progress {
      appearance: none;
      border: 0 solid;
      overflow: clip;
      inline-size: 100%;
      block-size: 10px;
      --progress-bar-radius: 999px;
      border-radius: var(--progress-bar-radius);
      background: var(--border);
      display: block;
    }

    progress::-webkit-progress-bar { background: transparent; }

    progress::-webkit-progress-value {
      background: var(--brand);
      border-radius: var(--progress-bar-radius);
      transition: inline-size 0.15s linear;
    }

    progress::-moz-progress-bar {
      background: var(--brand);
      border-radius: var(--progress-bar-radius);
      transition: inline-size 0.15s linear;
    }

    .progress-footer {
      display: flex;
      justify-content: space-between;
      align-items: center;
      margin-top: 10px;
      font-size: 0.79rem;
      color: var(--muted);
    }

    .file-list {
      list-style: none;
      padding: 0;
      margin: 0;
      display: flex;
      flex-direction: column;
      gap: 8px;
    }

    .file-item {
      display: flex;
      align-items: center;
      justify-content: space-between;
      gap: 10px;
      padding: 10px 12px;
      border-radius: 12px;
      background: var(--surface-alt);
      border: 1px solid var(--border);
    }

    .thumb-img {
      width: 44px;
      height: 44px;
      border-radius: 9px;
      object-fit: cover;
      flex-shrink: 0;
      background: var(--border);
    }

    .file-meta { min-width: 0; flex: 1; }

    .file-name {
      font-size: 0.89rem;
      font-weight: 600;
      overflow: hidden;
      text-overflow: ellipsis;
      white-space: nowrap;
      margin: 0;
    }

    .file-sub {
      font-size: 0.75rem;
      color: var(--muted);
      margin: 2px 0 0;
      font-variant-numeric: tabular-nums;
    }

    .action-cluster {
      display: flex;
      align-items: center;
      gap: 6px;
      flex-shrink: 0;
    }

    .status-pill {
      display: inline-flex;
      align-items: center;
      font-size: 0.74rem;
      font-weight: 650;
      padding: 4px 9px;
      border-radius: 999px;
      background: var(--surface);
      color: var(--ok);
      border: 1px solid var(--border);
      white-space: nowrap;
    }

    .status-pill.skipped { color: var(--warn); }

    .clip-textarea {
      width: 100%;
      min-height: 68px;
      resize: vertical;
      border-radius: 12px;
      border: 1px solid var(--border);
      background: var(--surface-alt);
      color: var(--text);
      padding: 10px 12px;
      font-family: inherit;
      font-size: 0.9rem;
      margin-bottom: 9px;
    }

    .clip-text {
      font-size: 0.86rem;
      margin: 0;
      white-space: pre-wrap;
      word-break: break-word;
      max-height: 110px;
      overflow-y: auto;
    }

    .empty-note {
      text-align: center;
      padding: 15px 10px;
      color: var(--muted);
      font-size: 0.85rem;
      background: var(--surface-alt);
      border-radius: 12px;
    }

    .banner-box {
      padding: 11px 14px;
      border-radius: 12px;
      border: 1px solid var(--danger);
      color: var(--danger);
      font-size: 0.85rem;
      font-weight: 550;
    }

    [hidden] { display: none !important; }

    footer {
      text-align: center;
      padding: 10px 16px 22px;
      font-size: 0.75rem;
      color: var(--muted);
    }
  </style>
</head>
<body>
  <header>
    <div class="brand-row">
      <div class="shield-icon" aria-hidden="true">
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
          <path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"></path>
          <path d="m9 12 2 2 4-4"></path>
        </svg>
      </div>
      <div>
        <h1>EnclaveDrop</h1>
        <p class="subtitle" id="conn-subtitle">Optical-Key ChaCha20-Poly1305 E2EE</p>
      </div>
    </div>
    <button type="button" id="disconnect-btn" class="btn-danger-outline" hidden>Disconnect</button>
  </header>

  <main>
    <div id="live-announcer" class="banner-box" role="status" aria-live="polite" hidden></div>

    <!-- State 1: Unpaired -->
    <section id="view-unpaired" class="card" aria-labelledby="unpaired-heading">
      <h2 id="unpaired-heading">Scan QR Code on Your Mac</h2>
      <p class="desc" id="unpaired-desc">
        Open EnclaveDrop on your Mac and scan the one-time QR code with your phone or tablet camera. The 256-bit encryption key transfers optically from your screen and never travels over Wi-Fi.
      </p>
    </section>

    <!-- State 2: Waiting for Mac Approval -->
    <section id="view-pending" class="card" aria-labelledby="pending-heading" hidden>
      <h2 id="pending-heading">Approve on Your Mac</h2>
      <p class="desc">
        Confirm that the 6-digit security code below matches your Mac screen, then click <strong>Approve</strong> on your Mac:
      </p>
      <div class="code-badge" id="verification-code-box">---</div>
      <p class="desc">Optical 256-bit ChaCha20-Poly1305 key verified. Transfers unlock upon Mac approval.</p>
    </section>

    <!-- State 3: Paired Workspace -->
    <div id="view-paired" hidden>
      <!-- Section A: Phone to Mac -->
      <section class="card" aria-labelledby="send-heading">
        <h2 id="send-heading">Send to Mac</h2>
        <p class="desc" id="send-mode-desc">End-to-end encrypted 4 MB ChaCha20-Poly1305 chunks with auto-resume and SHA-256 deduplication.</p>

        <input type="file" id="media-input" class="sr-only-input" multiple accept="image/*,video/*,.dng">
        <input type="file" id="any-file-input" class="sr-only-input" multiple>

        <div class="btn-grid">
          <button type="button" id="pick-media-btn" class="btn-primary">
            Photos &amp; Videos
          </button>
          <button type="button" id="pick-files-btn" class="btn-secondary">
            Any Files
          </button>
        </div>

        <div id="active-upload-box" class="progress-box" hidden>
          <div class="progress-header">
            <label for="upload-progress" class="progress-filename" id="upload-label">Encrypting &amp; Sending...</label>
            <span class="progress-stats" id="upload-percent">0%</span>
          </div>
          <progress id="upload-progress" max="100" value="0"></progress>
          <div class="progress-footer">
            <span id="upload-speed-eta">Preparing encrypted stream...</span>
            <button type="button" id="cancel-upload-btn" class="btn-danger-outline">Cancel</button>
          </div>
        </div>

        <div id="sent-history-wrap" hidden>
          <p class="subtitle" style="margin: 15px 0 8px; font-weight: 600;">Processed in this session</p>
          <ul id="sent-list" class="file-list"></ul>
        </div>
      </section>

      <!-- Section B: Mac to Phone -->
      <section class="card" style="margin-top: 15px;" aria-labelledby="receive-heading">
        <div style="display: flex; justify-content: space-between; align-items: center; gap: 8px; margin-bottom: 4px;">
          <h2 id="receive-heading" style="margin: 0;">Receive from Mac</h2>
          <button type="button" id="download-zip-btn" class="btn-secondary btn-compact" hidden>Save All as ZIP</button>
        </div>
        <p class="desc">Files and folders dropped onto EnclaveDrop on your Mac decrypt locally on your device before saving.</p>

        <div id="active-download-box" class="progress-box" style="margin-bottom: 12px; margin-top: 0;" hidden>
          <div class="progress-header">
            <label for="download-progress" class="progress-filename" id="download-label">Decrypting...</label>
            <span class="progress-stats" id="download-percent">0%</span>
          </div>
          <progress id="download-progress" max="100" value="0"></progress>
          <div class="progress-footer">
            <span id="download-speed-text">Verifying Poly1305 tags...</span>
          </div>
        </div>

        <div id="mac-files-empty" class="empty-note">No files queued on your Mac yet. Drag files or folders onto EnclaveDrop on your Mac.</div>
        <ul id="mac-files-list" class="file-list" hidden></ul>
      </section>

      <!-- Section C: Two-Way Encrypted RAM Clipboard -->
      <section class="card" style="margin-top: 15px;" aria-labelledby="clip-heading">
        <div style="display: flex; justify-content: space-between; align-items: center; gap: 8px; margin-bottom: 4px;">
          <h2 id="clip-heading" style="margin: 0;">Encrypted Clipboard &amp; Links</h2>
          <button type="button" id="clear-clip-btn" class="btn-danger-outline" hidden>Clear All</button>
        </div>
        <p class="desc">ChaCha20-Poly1305 encrypted text pad in session RAM. Wiped immediately on disconnect.</p>
        <label for="clip-input" class="sr-only-input">Clipboard text to send</label>
        <textarea id="clip-input" class="clip-textarea" autocomplete="off" autocorrect="off" autocapitalize="off" spellcheck="false" placeholder="Paste a link or type text to beam to your Mac..."></textarea>
        <div class="btn-grid" style="margin-bottom: 10px;">
          <button type="button" id="send-clip-btn" class="btn-primary btn-compact" style="padding: 10px;">Send to Mac</button>
          <button type="button" id="paste-clip-btn" class="btn-secondary btn-compact" style="padding: 10px;">Paste &amp; Send</button>
        </div>
        <ul id="clip-list" class="file-list" hidden></ul>
      </section>
    </div>
  </main>

  <footer>
    100% Offline - Zero Internet Calls &bull; Zero Phone Certificates &bull; 100% UPI &amp; Banking-App Safe
  </footer>

  <script nonce="__CSP_NONCE__">
    (() => {
      // =====================================================================
      // Pure RFC 8439 ChaCha20-Poly1305 AEAD (Interoperable with Apple CryptoKit.ChaChaPoly)
      // Runs natively in any browser context without requiring HTTPS or certificates.
      // =====================================================================
      const textEncoder = new TextEncoder();
      const textDecoder = new TextDecoder();

      function rotl32(v, c) { return ((v << c) | (v >>> (32 - c))) >>> 0; }

      function chacha20Block(key32, counter, nonce12, outBytes) {
        const s = new Uint32Array(16);
        s[0] = 0x61707865; s[1] = 0x3320646e; s[2] = 0x79622d32; s[3] = 0x6b206574;
        for (let i = 0; i < 8; i++) s[4 + i] = key32[i];
        s[12] = counter >>> 0;
        s[13] = nonce12[0]; s[14] = nonce12[1]; s[15] = nonce12[2];

        const w = new Uint32Array(s);
        for (let r = 0; r < 10; r++) {
          w[0] = (w[0] + w[4]) >>> 0; w[12] = rotl32(w[12] ^ w[0], 16);
          w[8] = (w[8] + w[12]) >>> 0; w[4] = rotl32(w[4] ^ w[8], 12);
          w[0] = (w[0] + w[4]) >>> 0; w[12] = rotl32(w[12] ^ w[0], 8);
          w[8] = (w[8] + w[12]) >>> 0; w[4] = rotl32(w[4] ^ w[8], 7);

          w[1] = (w[1] + w[5]) >>> 0; w[13] = rotl32(w[13] ^ w[1], 16);
          w[9] = (w[9] + w[13]) >>> 0; w[5] = rotl32(w[5] ^ w[9], 12);
          w[1] = (w[1] + w[5]) >>> 0; w[13] = rotl32(w[13] ^ w[1], 8);
          w[9] = (w[9] + w[13]) >>> 0; w[5] = rotl32(w[5] ^ w[9], 7);

          w[2] = (w[2] + w[6]) >>> 0; w[14] = rotl32(w[14] ^ w[2], 16);
          w[10] = (w[10] + w[14]) >>> 0; w[6] = rotl32(w[6] ^ w[10], 12);
          w[2] = (w[2] + w[6]) >>> 0; w[14] = rotl32(w[14] ^ w[2], 8);
          w[10] = (w[10] + w[14]) >>> 0; w[6] = rotl32(w[6] ^ w[10], 7);

          w[3] = (w[3] + w[7]) >>> 0; w[15] = rotl32(w[15] ^ w[3], 16);
          w[11] = (w[11] + w[15]) >>> 0; w[7] = rotl32(w[7] ^ w[11], 12);
          w[3] = (w[3] + w[7]) >>> 0; w[15] = rotl32(w[15] ^ w[3], 8);
          w[11] = (w[11] + w[15]) >>> 0; w[7] = rotl32(w[7] ^ w[11], 7);

          w[0] = (w[0] + w[5]) >>> 0; w[15] = rotl32(w[15] ^ w[0], 16);
          w[10] = (w[10] + w[15]) >>> 0; w[5] = rotl32(w[5] ^ w[10], 12);
          w[0] = (w[0] + w[5]) >>> 0; w[15] = rotl32(w[15] ^ w[0], 8);
          w[10] = (w[10] + w[15]) >>> 0; w[5] = rotl32(w[5] ^ w[10], 7);

          w[1] = (w[1] + w[6]) >>> 0; w[12] = rotl32(w[12] ^ w[1], 16);
          w[11] = (w[11] + w[12]) >>> 0; w[6] = rotl32(w[6] ^ w[11], 12);
          w[1] = (w[1] + w[6]) >>> 0; w[12] = rotl32(w[12] ^ w[1], 8);
          w[11] = (w[11] + w[12]) >>> 0; w[6] = rotl32(w[6] ^ w[11], 7);

          w[2] = (w[2] + w[7]) >>> 0; w[13] = rotl32(w[13] ^ w[2], 16);
          w[8] = (w[8] + w[13]) >>> 0; w[7] = rotl32(w[7] ^ w[8], 12);
          w[2] = (w[2] + w[7]) >>> 0; w[13] = rotl32(w[13] ^ w[2], 8);
          w[8] = (w[8] + w[13]) >>> 0; w[7] = rotl32(w[7] ^ w[8], 7);

          w[3] = (w[3] + w[4]) >>> 0; w[14] = rotl32(w[14] ^ w[3], 16);
          w[9] = (w[9] + w[14]) >>> 0; w[4] = rotl32(w[4] ^ w[9], 12);
          w[3] = (w[3] + w[4]) >>> 0; w[14] = rotl32(w[14] ^ w[3], 8);
          w[9] = (w[9] + w[14]) >>> 0; w[4] = rotl32(w[4] ^ w[9], 7);
        }
        const dv = new DataView(outBytes.buffer, outBytes.byteOffset, 64);
        for (let i = 0; i < 16; i++) dv.setUint32(i * 4, (w[i] + s[i]) >>> 0, true);
      }

      function readU32LE(bytes) {
        const out = new Uint32Array(bytes.length >>> 2);
        const dv = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
        for (let i = 0; i < out.length; i++) out[i] = dv.getUint32(i * 4, true);
        return out;
      }

      function chacha20Crypt(keyBytes, counter, nonceBytes, input, out, outOffset) {
        const key32 = readU32LE(keyBytes);
        const nonce32 = readU32LE(nonceBytes);
        const block = new Uint8Array(64);
        let pos = 0;
        let ctr = counter >>> 0;
        const len = input.length;
        while (pos < len) {
          chacha20Block(key32, ctr, nonce32, block);
          ctr = (ctr + 1) >>> 0;
          const rem = Math.min(64, len - pos);
          for (let i = 0; i < rem; i++) {
            out[outOffset + pos + i] = input[pos + i] ^ block[i];
          }
          pos += rem;
        }
      }

      function poly1305Tag(otk32, aad, ctBuf, ctOffset, ctLen) {
        const rBytes = Uint8Array.from(otk32.subarray(0, 16));
        rBytes[3] &= 15; rBytes[7] &= 15; rBytes[11] &= 15; rBytes[15] &= 15;
        rBytes[4] &= 252; rBytes[8] &= 252; rBytes[12] &= 252;
        let r = 0n;
        for (let i = 15; i >= 0; i--) r = (r << 8n) | BigInt(rBytes[i]);
        let s = 0n;
        for (let i = 15; i >= 0; i--) s = (s << 8n) | BigInt(otk32[16 + i]);
        const P = (1n << 130n) - 5n;
        let acc = 0n;

        function feedPadded(buf, start, len) {
          const dv = new DataView(buf.buffer, buf.byteOffset + start, len);
          let pos = 0;
          const full = len - (len % 16);
          while (pos < full) {
            const n = dv.getBigUint64(pos, true) | (dv.getBigUint64(pos + 8, true) << 64n) | (1n << 128n);
            acc = ((acc + n) * r) % P;
            pos += 16;
          }
          if (pos < len) {
            const tail = new Uint8Array(16);
            tail.set(buf.subarray(start + pos, start + len));
            const tdv = new DataView(tail.buffer);
            const n = tdv.getBigUint64(0, true) | (tdv.getBigUint64(8, true) << 64n) | (1n << 128n);
            acc = ((acc + n) * r) % P;
          }
        }

        if (aad.length > 0) feedPadded(aad, 0, aad.length);
        if (ctLen > 0) feedPadded(ctBuf, ctOffset, ctLen);

        const lenBuf = new Uint8Array(16);
        const ldv = new DataView(lenBuf.buffer);
        ldv.setBigUint64(0, BigInt(aad.length), true);
        ldv.setBigUint64(8, BigInt(ctLen), true);
        feedPadded(lenBuf, 0, 16);

        const tagVal = (acc + s) & ((1n << 128n) - 1n);
        const tag = new Uint8Array(16);
        const tdv = new DataView(tag.buffer);
        tdv.setBigUint64(0, tagVal & 0xffffffffffffffffn, true);
        tdv.setBigUint64(8, tagVal >> 64n, true);
        return tag;
      }

      function sealBytes(key32, plaintextBytes, aadString) {
        const aadBytes = textEncoder.encode(aadString);
        const nonce = new Uint8Array(12);
        crypto.getRandomValues(nonce);
        const out = new Uint8Array(12 + plaintextBytes.length + 16);
        out.set(nonce, 0);

        const block0 = new Uint8Array(64);
        chacha20Block(readU32LE(key32), 0, readU32LE(nonce), block0);
        chacha20Crypt(key32, 1, nonce, plaintextBytes, out, 12);
        const tag = poly1305Tag(block0.subarray(0, 32), aadBytes, out, 12, plaintextBytes.length);
        out.set(tag, 12 + plaintextBytes.length);
        return out;
      }

      function openBytes(key32, combinedBytes, aadString) {
        if (!key32 || combinedBytes.length < 28) {
          throw new Error('Encrypted packet truncated or optical key missing.');
        }
        const aadBytes = textEncoder.encode(aadString);
        const nonce = combinedBytes.subarray(0, 12);
        const ctLen = combinedBytes.length - 28;
        const tagOffset = 12 + ctLen;

        const block0 = new Uint8Array(64);
        chacha20Block(readU32LE(key32), 0, readU32LE(nonce), block0);
        const expectedTag = poly1305Tag(block0.subarray(0, 32), aadBytes, combinedBytes, 12, ctLen);
        let diff = 0;
        for (let i = 0; i < 16; i++) diff |= expectedTag[i] ^ combinedBytes[tagOffset + i];
        if (diff !== 0) {
          throw new Error('ChaCha20-Poly1305 authentication tag mismatch.');
        }

        const pt = new Uint8Array(ctLen);
        chacha20Crypt(key32, 1, nonce, combinedBytes.subarray(12, 12 + ctLen), pt, 0);
        return pt;
      }

      function bytesToBase64(bytes) {
        let bin = '';
        const chunk = 0x8000;
        for (let i = 0; i < bytes.length; i += chunk) {
          bin += String.fromCharCode.apply(null, bytes.subarray(i, i + chunk));
        }
        return btoa(bin);
      }

      function base64ToBytes(b64) {
        const bin = atob(b64);
        const out = new Uint8Array(bin.length);
        for (let i = 0; i < bin.length; i++) out[i] = bin.charCodeAt(i);
        return out;
      }

      function base64URLToBytes(b64url) {
        let s = b64url.replace(/-/g, '+').replace(/_/g, '/');
        while (s.length % 4 !== 0) s += '=';
        return base64ToBytes(s);
      }

      function sealJSONEnvelope(key32, obj, aadString) {
        const pt = textEncoder.encode(JSON.stringify(obj));
        const sealed = sealBytes(key32, pt, aadString);
        return JSON.stringify({ box: bytesToBase64(sealed) });
      }

      function openJSONEnvelopeObject(key32, respObj, aadString) {
        if (!respObj || typeof respObj.box !== 'string') {
          throw new Error('Missing encrypted envelope box.');
        }
        const combined = base64ToBytes(respObj.box);
        const pt = openBytes(key32, combined, aadString);
        return JSON.parse(textDecoder.decode(pt));
      }

      // =====================================================================
      // UI & Encrypted Session Controller
      // =====================================================================
      const viewUnpaired = document.getElementById('view-unpaired');
      const unpairedDesc = document.getElementById('unpaired-desc');
      const viewPending = document.getElementById('view-pending');
      const viewPaired = document.getElementById('view-paired');
      const codeBox = document.getElementById('verification-code-box');
      const disconnectBtn = document.getElementById('disconnect-btn');
      const connSubtitle = document.getElementById('conn-subtitle');
      const announcer = document.getElementById('live-announcer');
      const sendModeDesc = document.getElementById('send-mode-desc');

      const mediaInput = document.getElementById('media-input');
      const anyFileInput = document.getElementById('any-file-input');
      const pickMediaBtn = document.getElementById('pick-media-btn');
      const pickFilesBtn = document.getElementById('pick-files-btn');

      const activeUploadBox = document.getElementById('active-upload-box');
      const uploadLabel = document.getElementById('upload-label');
      const uploadPercent = document.getElementById('upload-percent');
      const uploadProgress = document.getElementById('upload-progress');
      const uploadSpeedEta = document.getElementById('upload-speed-eta');
      const cancelUploadBtn = document.getElementById('cancel-upload-btn');

      const sentHistoryWrap = document.getElementById('sent-history-wrap');
      const sentList = document.getElementById('sent-list');

      const activeDownloadBox = document.getElementById('active-download-box');
      const downloadLabel = document.getElementById('download-label');
      const downloadPercent = document.getElementById('download-percent');
      const downloadProgress = document.getElementById('download-progress');
      const downloadSpeedText = document.getElementById('download-speed-text');

      const macFilesEmpty = document.getElementById('mac-files-empty');
      const macFilesList = document.getElementById('mac-files-list');
      const downloadZipBtn = document.getElementById('download-zip-btn');

      const clipInput = document.getElementById('clip-input');
      const sendClipBtn = document.getElementById('send-clip-btn');
      const pasteClipBtn = document.getElementById('paste-clip-btn');
      const clearClipBtn = document.getElementById('clear-clip-btn');
      const clipList = document.getElementById('clip-list');

      const SINGLE_SHOT_THRESHOLD = 4 * 1024 * 1024; // 4 MB
      const DL_CHUNK_BYTES = 4 * 1024 * 1024;        // 4 MB
      let opticalKeyBytes = null;
      let currentXHR = null;
      let activeUploadId = null;
      let uploadCancelled = false;
      let isUploading = false;
      let isDownloading = false;
      let currentMacFilesSig = '';
      let currentClipSig = '';
      let wakeLockSentinel = null;
      let csrfToken = '';
      let dlToken = '';
      const thumbObjectURLs = new Map();

      const supportsNativeFileShare = typeof navigator.share === 'function' && typeof navigator.canShare === 'function';

      function loadTabOpticalKey() {
        if (opticalKeyBytes) return opticalKeyBytes;
        try {
          const saved = sessionStorage.getItem('ed_okey');
          if (saved) {
            const parsed = base64URLToBytes(saved);
            if (parsed.length === 32) {
              opticalKeyBytes = parsed;
              return parsed;
            }
          }
        } catch (_) {}
        return null;
      }

      function saveTabOpticalKey(b64url, bytes32) {
        opticalKeyBytes = bytes32;
        try { sessionStorage.setItem('ed_okey', b64url); } catch (_) {}
      }

      function wipeOpticalKeyAndDOM() {
        if (opticalKeyBytes) {
          opticalKeyBytes.fill(0);
          opticalKeyBytes = null;
        }
        try { sessionStorage.removeItem('ed_okey'); } catch (_) {}
        csrfToken = '';
        dlToken = '';
        currentMacFilesSig = '';
        currentClipSig = '';
        clipInput.value = '';
        for (const u of thumbObjectURLs.values()) {
          try { URL.revokeObjectURL(u); } catch (_) {}
        }
        thumbObjectURLs.clear();
        while (sentList.firstChild) sentList.removeChild(sentList.firstChild);
        while (macFilesList.firstChild) macFilesList.removeChild(macFilesList.firstChild);
        while (clipList.firstChild) clipList.removeChild(clipList.firstChild);
        sentHistoryWrap.hidden = true;
        macFilesList.hidden = true;
        macFilesEmpty.hidden = false;
        downloadZipBtn.hidden = true;
        clipList.hidden = true;
        clearClipBtn.hidden = true;
      }

      function formatBytes(bytes) {
        if (bytes < 1024) return bytes + ' B';
        const kb = bytes / 1024;
        if (kb < 1024) return kb.toFixed(1) + ' KB';
        const mb = kb / 1024;
        if (mb < 1024) return mb.toFixed(1) + ' MB';
        return (mb / 1024).toFixed(2) + ' GB';
      }

      function showBanner(msg, isError = true) {
        if (!msg) {
          announcer.hidden = true;
          announcer.textContent = '';
          return;
        }
        announcer.style.borderColor = isError ? 'var(--danger)' : 'var(--ok)';
        announcer.style.color = isError ? 'var(--danger)' : 'var(--ok)';
        announcer.textContent = msg;
        announcer.hidden = false;
      }

      function detectDeviceLabel() {
        const ua = navigator.userAgent || '';
        if (/SM-S938/i.test(ua)) return 'Samsung Galaxy S25 Ultra';
        if (/SM-S928/i.test(ua)) return 'Samsung Galaxy S24 Ultra';
        if (/SM-S92/i.test(ua)) return 'Samsung Galaxy S24';
        if (/SM-S91/i.test(ua)) return 'Samsung Galaxy S23';
        if (/SM-F9/i.test(ua)) return 'Samsung Galaxy Z Fold';
        if (/SM-F7/i.test(ua)) return 'Samsung Galaxy Z Flip';
        if (/Samsung|SM-/i.test(ua)) return 'Samsung Galaxy Device';
        if (/Pixel/i.test(ua)) return 'Google Pixel';
        if (/OnePlus|CPH2/i.test(ua)) return 'OnePlus Phone';
        if (/Nothing|A063|A065|A142/i.test(ua)) return 'Nothing Phone';
        if (/Xiaomi|Redmi|POCO/i.test(ua)) return 'Xiaomi Phone';
        if (/Moto|Motorola/i.test(ua)) return 'Motorola Phone';
        if (/iPad/i.test(ua)) return 'iPad';
        if (/iPhone/i.test(ua)) return 'iPhone';
        if (/Android/i.test(ua)) return 'Android Device';
        return 'Connected Browser';
      }

      function setViewState(state, extra = {}) {
        viewUnpaired.hidden = state !== 'unpaired' && state !== 'locked_other_device';
        viewPending.hidden = state !== 'pending_approval';
        viewPaired.hidden = state !== 'paired';
        disconnectBtn.hidden = state !== 'paired' && state !== 'pending_approval';

        if (state === 'locked_other_device') {
          wipeOpticalKeyAndDOM();
          unpairedDesc.textContent = 'This Mac session is locked to another browser tab or device. Click "Rotate One-Time QR" on your Mac to pair again.';
          connSubtitle.textContent = 'Session Locked';
        } else if (state === 'unpaired') {
          connSubtitle.textContent = 'Waiting for Optical QR Scan';
        } else if (state === 'pending_approval') {
          codeBox.textContent = extra.verificationCode || '---';
          connSubtitle.textContent = 'Awaiting Mac Approval';
        } else if (state === 'paired') {
          if (extra.csrfToken) csrfToken = extra.csrfToken;
          if (extra.dlToken) dlToken = extra.dlToken;
          connSubtitle.textContent = 'Paired & Encrypted (ChaCha20-Poly1305)';
          const folderDesc = extra.autoFolderMode ? 'Auto-sort: ' + extra.autoFolderMode : 'Single Folder';
          const dedupDesc = extra.skipDuplicates ? 'SHA-256 Duplicate Skip ON' : 'Duplicate Skip OFF';
          sendModeDesc.textContent = folderDesc + ' | ' + dedupDesc + ' | 256-bit ChaCha20-Poly1305 E2EE.';
          renderOutgoingFiles(extra.outgoingFiles || []);
          renderClipboardMessages(extra.clipboardMessages || []);
        }
      }

      async function loadEncryptedThumbnail(fileId, imgEl) {
        if (thumbObjectURLs.has(fileId)) {
          imgEl.src = thumbObjectURLs.get(fileId);
          return;
        }
        const key = loadTabOpticalKey();
        if (!key || !dlToken) return;
        try {
          const resp = await fetch('/api/thumbnail/' + encodeURIComponent(fileId) + '?dl=' + encodeURIComponent(dlToken));
          if (!resp.ok) return;
          const sealedBuf = new Uint8Array(await resp.arrayBuffer());
          const jpegBytes = openBytes(key, sealedBuf, 'enclavedrop-v2:thumb:' + fileId);
          const url = URL.createObjectURL(new Blob([jpegBytes], { type: 'image/jpeg' }));
          thumbObjectURLs.set(fileId, url);
          imgEl.src = url;
        } catch (_) {}
      }

      async function downloadAndDecryptTarget(targetId, filename, totalSize, mimeType, shareViaSheet = false) {
        if (isDownloading) return;
        const key = loadTabOpticalKey();
        if (!key) {
          showBanner('Optical session key missing; re-scan QR code.');
          return;
        }

        isDownloading = true;
        showBanner('');
        activeDownloadBox.hidden = false;
        downloadLabel.textContent = 'Decrypting ' + filename + '...';
        downloadProgress.value = 0;
        downloadPercent.textContent = '0%';
        downloadSpeedText.textContent = '0 MB/s';
        await acquireWakeLock();

        const startedAt = performance.now();
        try {
          // Stream directly to disk via FileSystemWritableFileStream if supported and saving (not sharing)
          let writableStream = null;
          if (!shareViaSheet && typeof window.showSaveFilePicker === 'function') {
            try {
              const handle = await window.showSaveFilePicker({ suggestedName: filename });
              writableStream = await handle.createWritable();
            } catch (pickerErr) {
              if (pickerErr && pickerErr.name === 'AbortError') {
                return;
              }
              writableStream = null;
            }
          }

          const decryptedParts = [];
          let offset = 0;

          while (offset < totalSize || (totalSize === 0 && offset === 0)) {
            const reqLen = Math.min(DL_CHUNK_BYTES, Math.max(0, totalSize - offset));
            const url = '/api/dl-chunk/' + encodeURIComponent(targetId) +
              '?dl=' + encodeURIComponent(dlToken) +
              '&offset=' + offset +
              '&len=' + reqLen;
            const resp = await fetch(url);
            if (!resp.ok) {
              throw new Error('Encrypted download failed (' + resp.status + ')');
            }
            const sealedBytes = new Uint8Array(await resp.arrayBuffer());
            const plainChunk = openBytes(key, sealedBytes, 'enclavedrop-v2:dl:' + targetId + ':' + offset);

            if (writableStream) {
              await writableStream.write(plainChunk);
            } else {
              decryptedParts.push(plainChunk);
            }

            offset += plainChunk.length;
            const pct = totalSize > 0 ? Math.min(100, Math.round((offset / totalSize) * 100)) : 100;
            downloadProgress.value = pct;
            downloadPercent.textContent = pct + '%';

            const elapsedSec = Math.max(0.05, (performance.now() - startedAt) / 1000);
            const mbps = (offset / 1048576) / elapsedSec;
            downloadSpeedText.textContent = mbps.toFixed(1) + ' MB/s (' + formatBytes(offset) + ' / ' + formatBytes(totalSize) + ')';

            if (totalSize === 0 || plainChunk.length === 0) break;
          }

          if (writableStream) {
            await writableStream.close();
            showBanner('Decrypted and saved ' + filename + '.', false);
            return;
          }

          const finalBlob = new Blob(decryptedParts, { type: mimeType || 'application/octet-stream' });
          if (shareViaSheet) {
            const fileObj = new File([finalBlob], filename, { type: mimeType || 'application/octet-stream' });
            if (navigator.canShare && navigator.canShare({ files: [fileObj] })) {
              await navigator.share({ files: [fileObj], title: filename });
              return;
            }
          }

          const objUrl = URL.createObjectURL(finalBlob);
          const a = document.createElement('a');
          a.href = objUrl;
          a.setAttribute('download', filename);
          document.body.appendChild(a);
          a.click();
          a.remove();
          setTimeout(() => URL.revokeObjectURL(objUrl), 30000);
          showBanner('Decrypted and saved ' + filename + ' to Downloads.', false);
        } catch (err) {
          if (err && err.name !== 'AbortError') {
            showBanner(err.message || 'Decryption or download failed.');
          }
        } finally {
          isDownloading = false;
          activeDownloadBox.hidden = true;
          await releaseWakeLock();
        }
      }

      function renderOutgoingFiles(files) {
        const nextSig = dlToken + '|' + JSON.stringify(files);
        if (currentMacFilesSig === nextSig) return;
        currentMacFilesSig = nextSig;

        while (macFilesList.firstChild) {
          macFilesList.removeChild(macFilesList.firstChild);
        }

        if (!files.length) {
          macFilesEmpty.hidden = false;
          macFilesList.hidden = true;
          downloadZipBtn.hidden = true;
          return;
        }

        macFilesEmpty.hidden = true;
        macFilesList.hidden = false;
        downloadZipBtn.hidden = files.length < 2;

        for (const f of files) {
          const li = document.createElement('li');
          li.className = 'file-item';

          if (f.hasThumbnail) {
            const img = document.createElement('img');
            img.className = 'thumb-img';
            img.alt = '';
            img.width = 44;
            img.height = 44;
            li.appendChild(img);
            loadEncryptedThumbnail(f.id, img);
          }

          const meta = document.createElement('div');
          meta.className = 'file-meta';

          const nameP = document.createElement('p');
          nameP.className = 'file-name';
          nameP.textContent = f.name;

          const subP = document.createElement('p');
          subP.className = 'file-sub';
          const badge = f.isFolderZip ? ' (Folder ZIP)' : '';
          subP.textContent = (f.formattedSize || formatBytes(f.size || 0)) + badge;

          meta.appendChild(nameP);
          meta.appendChild(subP);
          li.appendChild(meta);

          const actions = document.createElement('div');
          actions.className = 'action-cluster';

          if (supportsNativeFileShare && (f.size || 0) <= 125829120) {
            const shareBtn = document.createElement('button');
            shareBtn.type = 'button';
            shareBtn.className = 'btn-secondary btn-compact';
            shareBtn.textContent = 'Share';
            shareBtn.addEventListener('click', () => downloadAndDecryptTarget(f.id, f.name, f.size || 0, f.mimeType, true));
            actions.appendChild(shareBtn);
          }

          const saveBtn = document.createElement('button');
          saveBtn.type = 'button';
          saveBtn.className = 'btn-primary btn-compact';
          saveBtn.textContent = 'Save';
          saveBtn.addEventListener('click', () => downloadAndDecryptTarget(f.id, f.name, f.size || 0, f.mimeType, false));
          actions.appendChild(saveBtn);

          li.appendChild(actions);
          macFilesList.appendChild(li);
        }
      }

      function renderClipboardMessages(items) {
        const nextSig = JSON.stringify(items);
        if (currentClipSig === nextSig) return;
        currentClipSig = nextSig;

        while (clipList.firstChild) {
          clipList.removeChild(clipList.firstChild);
        }

        clearClipBtn.hidden = !items.length;
        clipList.hidden = !items.length;

        for (const item of items) {
          const li = document.createElement('li');
          li.className = 'file-item';
          li.style.alignItems = 'flex-start';

          const meta = document.createElement('div');
          meta.className = 'file-meta';

          const txt = document.createElement('p');
          txt.className = 'clip-text';
          txt.textContent = item.text || '';

          const sub = document.createElement('p');
          sub.className = 'file-sub';
          sub.textContent = 'From ' + (item.sender || 'Mac') + ' at ' + (item.time || '');

          meta.appendChild(txt);
          meta.appendChild(sub);

          const actions = document.createElement('div');
          actions.className = 'action-cluster';

          const trimmed = (item.text || '').trim();
          if (/^https?:\/\/\S+$/i.test(trimmed)) {
            const openLink = document.createElement('a');
            openLink.className = 'btn-link btn-secondary btn-compact';
            openLink.href = trimmed;
            openLink.target = '_blank';
            openLink.rel = 'noopener noreferrer';
            openLink.textContent = 'Open';
            actions.appendChild(openLink);
          }

          const copyBtn = document.createElement('button');
          copyBtn.type = 'button';
          copyBtn.className = 'btn-secondary btn-compact';
          copyBtn.textContent = 'Copy';
          copyBtn.addEventListener('click', async () => {
            try {
              if (navigator.clipboard && navigator.clipboard.writeText) {
                await navigator.clipboard.writeText(item.text || '');
              } else {
                const ta = document.createElement('textarea');
                ta.value = item.text || '';
                ta.style.position = 'fixed';
                ta.style.opacity = '0';
                document.body.appendChild(ta);
                ta.select();
                document.execCommand('copy');
                ta.remove();
              }
              copyBtn.textContent = 'Copied';
              setTimeout(() => { copyBtn.textContent = 'Copy'; }, 1400);
            } catch (_) {
              showBanner('Tap and hold the text to copy.');
            }
          });
          actions.appendChild(copyBtn);

          li.appendChild(meta);
          li.appendChild(actions);
          clipList.appendChild(li);
        }
      }

      async function postClipboardText(text) {
        const clean = (text || '').trim();
        const key = loadTabOpticalKey();
        if (!clean || !key) return;
        try {
          const resp = await fetch('/api/clipboard', {
            method: 'POST',
            headers: {
              'Content-Type': 'application/json',
              'X-EnclaveDrop-CSRF': csrfToken
            },
            body: sealJSONEnvelope(key, { text: clean }, 'enclavedrop-v2:clipboard')
          });
          const raw = await resp.json();
          if (resp.ok) {
            const data = openJSONEnvelopeObject(key, raw, 'enclavedrop-v2:clipboard-resp');
            clipInput.value = '';
            renderClipboardMessages(data.clipboardMessages || []);
            showBanner('Encrypted text beamed to your Mac.', false);
          } else {
            showBanner(raw.error || 'Could not send clipboard text.');
          }
        } catch (_) {
          showBanner('Network error sending clipboard text.');
        }
      }

      async function acquireWakeLock() {
        try {
          if ('wakeLock' in navigator && !wakeLockSentinel) {
            wakeLockSentinel = await navigator.wakeLock.request('screen');
          }
        } catch (_) {}
      }

      async function releaseWakeLock() {
        try {
          if (wakeLockSentinel) {
            await wakeLockSentinel.release();
            wakeLockSentinel = null;
          }
        } catch (_) {}
      }

      function addSentHistoryRow(res, fallbackFile) {
        sentHistoryWrap.hidden = false;
        const li = document.createElement('li');
        li.className = 'file-item';

        const meta = document.createElement('div');
        meta.className = 'file-meta';

        const title = document.createElement('p');
        title.className = 'file-name';
        const folderPrefix = res.subfolder ? res.subfolder + '/' : '';
        title.textContent = folderPrefix + (res.name || fallbackFile.name);

        const sub = document.createElement('p');
        sub.className = 'file-sub';
        const shortHash = (res.sha256 || '').slice(0, 12);
        const sizeBytes = res.size ?? fallbackFile.size;
        sub.textContent = formatBytes(sizeBytes) + (shortHash ? ' - SHA-256: ' + shortHash : '');

        meta.appendChild(title);
        meta.appendChild(sub);

        const pill = document.createElement('span');
        pill.className = res.duplicateSkipped ? 'status-pill skipped' : 'status-pill';
        pill.textContent = res.duplicateSkipped ? 'Duplicate Skipped' : 'E2EE Verified';

        li.appendChild(meta);
        li.appendChild(pill);
        sentList.prepend(li);
      }

      async function sendEncryptedSingleShotFile(file, index, totalCount) {
        const key = loadTabOpticalKey();
        if (!key) throw new Error('Optical key missing');

        uploadLabel.textContent = '(' + index + '/' + totalCount + ') ' + file.name;
        uploadProgress.value = 0;
        uploadPercent.textContent = '0%';
        uploadSpeedEta.textContent = 'Encrypting ' + formatBytes(file.size) + '...';

        const plainBytes = new Uint8Array(await file.arrayBuffer());
        const sealedBody = sealBytes(key, plainBytes, 'enclavedrop-v2:upload-body');
        const metaBytes = textEncoder.encode(JSON.stringify({ filename: file.name }));
        const sealedMetaB64 = bytesToBase64(sealBytes(key, metaBytes, 'enclavedrop-v2:upload-meta'));

        return new Promise((resolve, reject) => {
          const xhr = new XMLHttpRequest();
          currentXHR = xhr;
          const startedAt = performance.now();

          xhr.open('POST', '/api/upload', true);
          xhr.setRequestHeader('Content-Type', 'application/octet-stream');
          xhr.setRequestHeader('X-Encrypted-Meta', sealedMetaB64);
          xhr.setRequestHeader('X-EnclaveDrop-CSRF', csrfToken);

          xhr.upload.addEventListener('progress', (ev) => {
            if (!ev.lengthComputable) return;
            const pct = ev.total > 0 ? Math.min(100, Math.round((ev.loaded / ev.total) * 100)) : 100;
            uploadProgress.value = pct;
            uploadPercent.textContent = pct + '%';
            const elapsedSec = Math.max(0.05, (performance.now() - startedAt) / 1000);
            const mbps = (ev.loaded / 1048576) / elapsedSec;
            uploadSpeedEta.textContent = mbps.toFixed(1) + ' MB/s (' + formatBytes(Math.min(file.size, ev.loaded)) + ' / ' + formatBytes(file.size) + ')';
          });

          xhr.addEventListener('load', () => {
            currentXHR = null;
            if (xhr.status >= 200 && xhr.status < 300) {
              try {
                const env = JSON.parse(xhr.responseText);
                resolve(openJSONEnvelopeObject(key, env, 'enclavedrop-v2:upload-resp'));
              } catch (e) {
                reject(new Error('Response authentication failed.'));
              }
            } else {
              reject(new Error('Upload failed (' + xhr.status + ')'));
            }
          });

          xhr.addEventListener('error', () => {
            currentXHR = null;
            reject(new Error('Network connection lost during transfer.'));
          });

          xhr.addEventListener('abort', () => {
            currentXHR = null;
            reject(new Error('CANCELLED'));
          });

          xhr.send(sealedBody);
        });
      }

      function sendSealedChunkXHR(key, uploadId, sealedSlice, plainLen, chunkOffset, totalFileSize, baselineBytes, startedAtMs, resumeTag) {
        return new Promise((resolve, reject) => {
          const xhr = new XMLHttpRequest();
          currentXHR = xhr;

          xhr.open('POST', '/api/upload/chunk', true);
          xhr.setRequestHeader('Content-Type', 'application/octet-stream');
          xhr.setRequestHeader('X-Upload-Id', uploadId);
          xhr.setRequestHeader('X-Chunk-Offset', String(chunkOffset));
          xhr.setRequestHeader('X-EnclaveDrop-CSRF', csrfToken);

          xhr.upload.addEventListener('progress', (ev) => {
            if (!ev.lengthComputable) return;
            const approxPlainLoaded = Math.min(plainLen, ev.loaded);
            const totalUploadedNow = chunkOffset + approxPlainLoaded;
            const newlySentSinceResume = Math.max(0, totalUploadedNow - baselineBytes);
            const pct = totalFileSize > 0 ? Math.min(100, Math.round((totalUploadedNow / totalFileSize) * 100)) : 100;
            uploadProgress.value = pct;
            uploadPercent.textContent = pct + '%';

            const elapsedSec = Math.max(0.05, (performance.now() - startedAtMs) / 1000);
            const mbps = (newlySentSinceResume / 1048576) / elapsedSec;
            const remainingBytes = Math.max(0, totalFileSize - totalUploadedNow);
            const etaSec = mbps > 0.1 ? Math.ceil((remainingBytes / 1048576) / mbps) : 0;
            const etaText = etaSec > 0 ? ' - ' + etaSec + 's left' : '';
            uploadSpeedEta.textContent = resumeTag + mbps.toFixed(1) + ' MB/s (' + formatBytes(totalUploadedNow) + ' / ' + formatBytes(totalFileSize) + ')' + etaText;
          });

          xhr.addEventListener('load', () => {
            currentXHR = null;
            if (xhr.status >= 200 && xhr.status < 300) {
              try {
                const env = JSON.parse(xhr.responseText);
                resolve(openJSONEnvelopeObject(key, env, 'enclavedrop-v2:chunk-resp'));
              } catch (_) {
                reject(new Error('Chunk response authentication failed'));
              }
            } else if (xhr.status === 409) {
              try {
                const body = JSON.parse(xhr.responseText);
                const err = new Error('OFFSET_CONFLICT');
                err.expectedOffset = body.expectedOffset;
                reject(err);
              } catch (_) {
                reject(new Error('Chunk offset conflict'));
              }
            } else {
              reject(new Error('Chunk upload failed (' + xhr.status + ')'));
            }
          });

          xhr.addEventListener('error', () => {
            currentXHR = null;
            reject(new Error('NETWORK_BLIP'));
          });

          xhr.addEventListener('abort', () => {
            currentXHR = null;
            reject(new Error('CANCELLED'));
          });

          xhr.send(sealedSlice);
        });
      }

      async function sendResumableEncryptedFile(file, index, totalCount) {
        const key = loadTabOpticalKey();
        if (!key) throw new Error('Optical key missing');

        uploadLabel.textContent = '(' + index + '/' + totalCount + ') ' + file.name;
        const clientKey = String(file.lastModified || 0);

        const initResp = await fetch('/api/upload/init', {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json',
            'X-EnclaveDrop-CSRF': csrfToken
          },
          body: sealJSONEnvelope(key, {
            filename: file.name,
            totalBytes: file.size,
            clientKey
          }, 'enclavedrop-v2:upload-init')
        });
        const initRaw = await initResp.json();
        if (!initResp.ok) {
          throw new Error(initRaw.error || 'Failed to initialize resumable transfer.');
        }
        const initData = openJSONEnvelopeObject(key, initRaw, 'enclavedrop-v2:upload-init-resp');

        const uploadId = initData.uploadId;
        activeUploadId = uploadId;
        const chunkSize = initData.chunkSize || (4 * 1024 * 1024);
        let offset = initData.receivedBytes || 0;
        const baselineBytes = offset;
        const resumeTag = offset > 0 ? '[Resumed] ' : '';
        const startedAtMs = performance.now();

        if (offset > 0) {
          const pct = Math.min(100, Math.round((offset / file.size) * 100));
          uploadProgress.value = pct;
          uploadPercent.textContent = pct + '%';
          uploadSpeedEta.textContent = 'Resuming encrypted stream from ' + formatBytes(offset) + '...';
        }

        while (offset < file.size) {
          if (uploadCancelled) throw new Error('CANCELLED');
          const nextEnd = Math.min(file.size, offset + chunkSize);
          const plainBuf = new Uint8Array(await file.slice(offset, nextEnd).arrayBuffer());
          const chunkAAD = 'enclavedrop-v2:chunk:' + uploadId + ':' + offset;
          const sealedChunk = sealBytes(key, plainBuf, chunkAAD);

          let attempt = 0;
          while (true) {
            try {
              const chunkRes = await sendSealedChunkXHR(key, uploadId, sealedChunk, plainBuf.length, offset, file.size, baselineBytes, startedAtMs, resumeTag);
              offset = chunkRes.receivedBytes ?? nextEnd;
              break;
            } catch (err) {
              if (err && err.message === 'CANCELLED') throw err;
              if (err && err.message === 'OFFSET_CONFLICT' && typeof err.expectedOffset === 'number') {
                offset = err.expectedOffset;
                break;
              }
              attempt++;
              if (attempt > 4) {
                throw new Error('Connection interrupted; re-select the file anytime to resume from ' + formatBytes(offset) + '.');
              }
              uploadSpeedEta.textContent = 'Wi-Fi blip - retrying encrypted chunk (' + attempt + '/4)...';
              await new Promise((r) => setTimeout(r, 900 * attempt));
            }
          }
        }

        uploadSpeedEta.textContent = 'Verifying full-file SHA-256 on Mac...';
        const completeResp = await fetch('/api/upload/complete', {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json',
            'X-EnclaveDrop-CSRF': csrfToken
          },
          body: sealJSONEnvelope(key, { uploadId }, 'enclavedrop-v2:upload-complete')
        });
        const completeRaw = await completeResp.json();
        activeUploadId = null;
        if (!completeResp.ok) {
          throw new Error(completeRaw.error || 'Failed finalizing chunked file.');
        }
        return openJSONEnvelopeObject(key, completeRaw, 'enclavedrop-v2:upload-resp');
      }

      async function handleSelectedFiles(fileList) {
        const files = Array.from(fileList || []);
        if (!files.length || isUploading) return;

        isUploading = true;
        uploadCancelled = false;
        showBanner('');
        activeUploadBox.hidden = false;
        pickMediaBtn.disabled = true;
        pickFilesBtn.disabled = true;
        await acquireWakeLock();

        let savedCount = 0;
        let skippedCount = 0;
        try {
          for (let i = 0; i < files.length; i++) {
            if (uploadCancelled) break;
            const file = files[i];
            const res = (file.size > SINGLE_SHOT_THRESHOLD || file.size === 0)
              ? await sendResumableEncryptedFile(file, i + 1, files.length)
              : await sendEncryptedSingleShotFile(file, i + 1, files.length);
            addSentHistoryRow(res, file);
            if (res.duplicateSkipped) {
              skippedCount++;
            } else {
              savedCount++;
            }
          }
          if (!uploadCancelled && (savedCount > 0 || skippedCount > 0)) {
            const parts = [];
            if (savedCount > 0) parts.push('Encrypted & saved ' + savedCount + (savedCount === 1 ? ' file' : ' files'));
            if (skippedCount > 0) parts.push('skipped ' + skippedCount + ' duplicate' + (skippedCount === 1 ? '' : 's'));
            showBanner(parts.join(', ') + ' on your Mac.', false);
          }
        } catch (err) {
          if (err && err.message === 'CANCELLED') {
            showBanner('Transfer cancelled.');
          } else {
            showBanner(err ? err.message : 'Upload failed.');
          }
        } finally {
          isUploading = false;
          activeUploadId = null;
          activeUploadBox.hidden = true;
          pickMediaBtn.disabled = false;
          pickFilesBtn.disabled = false;
          mediaInput.value = '';
          anyFileInput.value = '';
          await releaseWakeLock();
        }
      }

      async function tryPairingFromHash() {
        const rawHash = window.location.hash || '';
        if (!rawHash.startsWith('#')) return false;
        const params = new URLSearchParams(rawHash.slice(1));
        const pairToken = params.get('pair');
        const okeyB64URL = params.get('okey');

        // Immediately scrub the optical key & pairing token from the browser URL bar and history
        history.replaceState(null, '', window.location.pathname);

        if (!pairToken || !okeyB64URL) return false;

        let parsedKey;
        try {
          parsedKey = base64URLToBytes(okeyB64URL);
          if (parsedKey.length !== 32) throw new Error('Invalid key length');
        } catch (_) {
          showBanner('Invalid optical key in QR code. Scan the current QR on your Mac.');
          return false;
        }

        saveTabOpticalKey(okeyB64URL, parsedKey);

        try {
          const resp = await fetch('/api/pair', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: sealJSONEnvelope(parsedKey, {
              pairToken,
              deviceLabel: detectDeviceLabel()
            }, 'enclavedrop-v2:pair')
          });
          const raw = await resp.json();
          if (!resp.ok) {
            showBanner(raw.error || 'Pairing rejected.');
            return false;
          }
          const data = openJSONEnvelopeObject(parsedKey, raw, 'enclavedrop-v2:pair-resp');
          setViewState(data.state, data);
          return true;
        } catch (_) {
          showBanner('Could not reach your Mac over local Wi-Fi.');
          return false;
        }
      }

      async function pollStatus() {
        try {
          const resp = await fetch('/api/status', { cache: 'no-store' });
          if (!resp.ok) return;
          const raw = await resp.json();
          if (raw.sealed) {
            const key = loadTabOpticalKey();
            if (!key) {
              setViewState('unpaired');
              return;
            }
            const data = openJSONEnvelopeObject(key, raw, 'enclavedrop-v2:status');
            setViewState(data.state, data);
          } else {
            setViewState(raw.state || 'unpaired', raw);
          }
        } catch (_) {
          connSubtitle.textContent = 'Mac Session Offline';
        }
      }

      pickMediaBtn.addEventListener('click', () => mediaInput.click());
      pickFilesBtn.addEventListener('click', () => anyFileInput.click());
      mediaInput.addEventListener('change', () => handleSelectedFiles(mediaInput.files));
      anyFileInput.addEventListener('change', () => handleSelectedFiles(anyFileInput.files));

      downloadZipBtn.addEventListener('click', async () => {
        if (isDownloading) return;
        const key = loadTabOpticalKey();
        if (!key) return;
        try {
          const resp = await fetch('/api/prepare-batch-zip', {
            method: 'POST',
            headers: {
              'Content-Type': 'application/json',
              'X-EnclaveDrop-CSRF': csrfToken
            },
            body: '{}'
          });
          const raw = await resp.json();
          if (!resp.ok) {
            showBanner(raw.error || 'Could not prepare batch ZIP.');
            return;
          }
          const info = openJSONEnvelopeObject(key, raw, 'enclavedrop-v2:batch-zip');
          await downloadAndDecryptTarget(info.targetId, info.name, info.size, info.mimeType, false);
        } catch (_) {
          showBanner('Failed preparing encrypted ZIP bundle.');
        }
      });

      cancelUploadBtn.addEventListener('click', async () => {
        uploadCancelled = true;
        const cancelId = activeUploadId;
        const key = loadTabOpticalKey();
        if (currentXHR) currentXHR.abort();
        if (cancelId && key) {
          try {
            await fetch('/api/upload/cancel', {
              method: 'POST',
              headers: {
                'Content-Type': 'application/json',
                'X-EnclaveDrop-CSRF': csrfToken
              },
              body: sealJSONEnvelope(key, { uploadId: cancelId }, 'enclavedrop-v2:upload-cancel')
            });
          } catch (_) {}
        }
      });

      sendClipBtn.addEventListener('click', () => postClipboardText(clipInput.value));

      pasteClipBtn.addEventListener('click', async () => {
        try {
          const pasted = await navigator.clipboard.readText();
          if (pasted && pasted.trim()) {
            await postClipboardText(pasted);
          } else {
            showBanner('Your phone clipboard is empty.');
          }
        } catch (_) {
          showBanner('Paste into the text box above, then tap Send to Mac.');
        }
      });

      clearClipBtn.addEventListener('click', async () => {
        const key = loadTabOpticalKey();
        if (!key) return;
        try {
          const resp = await fetch('/api/clipboard/clear', {
            method: 'POST',
            headers: {
              'Content-Type': 'application/json',
              'X-EnclaveDrop-CSRF': csrfToken
            },
            body: sealJSONEnvelope(key, {}, 'enclavedrop-v2:clipboard-clear')
          });
          if (resp.ok) renderClipboardMessages([]);
        } catch (_) {}
      });

      disconnectBtn.addEventListener('click', async () => {
        uploadCancelled = true;
        const tokenSnapshot = csrfToken;
        if (currentXHR) currentXHR.abort();
        try {
          await fetch('/api/disconnect', {
            method: 'POST',
            headers: {
              'Content-Type': 'application/json',
              'X-EnclaveDrop-CSRF': tokenSnapshot
            },
            body: '{}'
          });
        } catch (_) {}
        wipeOpticalKeyAndDOM();
        setViewState('unpaired');
        showBanner('Disconnected and wiped optical key & session credentials.', false);
      });

      (async () => {
        await tryPairingFromHash();
        await pollStatus();
        setInterval(pollStatus, 1400);
      })();
    })();
  </script>
</body>
</html>
"""#
}
