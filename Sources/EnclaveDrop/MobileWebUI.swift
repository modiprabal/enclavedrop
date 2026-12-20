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
  <title>EnclaveDrop | 100% Offline Encrypted Transfer</title>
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

    * {
      box-sizing: border-box;
    }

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

    button:active, .btn-link:active {
      transform: scale(0.98);
    }

    button:disabled {
      opacity: 0.55;
      cursor: not-allowed;
    }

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

    progress::-webkit-progress-bar {
      background: transparent;
    }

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

    .file-meta {
      min-width: 0;
      flex: 1;
    }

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

    .status-pill.skipped {
      color: var(--warn);
    }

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

    details.ca-guide {
      background: var(--surface);
      border: 1px solid var(--border);
      border-radius: 14px;
      padding: 12px 15px;
      font-size: 0.84rem;
    }

    details.ca-guide summary {
      font-weight: 650;
      cursor: pointer;
    }

    details.ca-guide ol {
      margin: 10px 0 12px;
      padding-left: 20px;
      color: var(--muted);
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

    [hidden] {
      display: none !important;
    }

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
        <p class="subtitle" id="conn-subtitle">100% Offline TLS 1.3 Vault</p>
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
        Open EnclaveDrop on your Mac and scan the one-time QR code with your phone or tablet camera to start an offline encrypted session.
      </p>
    </section>

    <!-- State 2: Waiting for Mac Approval -->
    <section id="view-pending" class="card" aria-labelledby="pending-heading" hidden>
      <h2 id="pending-heading">Approve on Your Mac</h2>
      <p class="desc">
        Confirm that the 6-digit security code below matches your Mac screen, then click <strong>Approve</strong> on your Mac:
      </p>
      <div class="code-badge" id="verification-code-box">---</div>
      <p class="desc">Transfers stay locked until approved on your Mac.</p>
    </section>

    <!-- State 3: Paired Workspace -->
    <div id="view-paired" hidden>
      <!-- Section A: Phone to Mac -->
      <section class="card" aria-labelledby="send-heading">
        <h2 id="send-heading">Send to Mac</h2>
        <p class="desc" id="send-mode-desc">Streams original photos, RAW images, and 4K/8K videos with 16 MB chunked auto-resume and SHA-256 deduplication.</p>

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
            <label for="upload-progress" class="progress-filename" id="upload-label">Uploading...</label>
            <span class="progress-stats" id="upload-percent">0%</span>
          </div>
          <progress id="upload-progress" max="100" value="0"></progress>
          <div class="progress-footer">
            <span id="upload-speed-eta">Preparing stream...</span>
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
          <a id="download-zip-link" href="/api/download-all.zip" class="btn-link btn-secondary btn-compact" hidden>Save All as ZIP</a>
        </div>
        <p class="desc">Files and folders you drop into EnclaveDrop on your Mac appear here with thumbnails and native Share Sheet support.</p>
        <div id="mac-files-empty" class="empty-note">No files queued on your Mac yet. Drag files or folders onto EnclaveDrop on your Mac.</div>
        <ul id="mac-files-list" class="file-list" hidden></ul>
      </section>

      <!-- Section C: Two-Way Encrypted RAM Clipboard -->
      <section class="card" style="margin-top: 15px;" aria-labelledby="clip-heading">
        <div style="display: flex; justify-content: space-between; align-items: center; gap: 8px; margin-bottom: 4px;">
          <h2 id="clip-heading" style="margin: 0;">Encrypted Clipboard &amp; Links</h2>
          <button type="button" id="clear-clip-btn" class="btn-danger-outline" hidden>Clear All</button>
        </div>
        <p class="desc">Share links, OTPs, or notes in session RAM. Wiped immediately on disconnect.</p>
        <label for="clip-input" class="sr-only-input">Clipboard text to send</label>
        <textarea id="clip-input" class="clip-textarea" autocomplete="off" autocorrect="off" autocapitalize="off" spellcheck="false" placeholder="Paste a link or type text to beam to your Mac..."></textarea>
        <div class="btn-grid" style="margin-bottom: 10px;">
          <button type="button" id="send-clip-btn" class="btn-primary btn-compact" style="padding: 10px;">Send to Mac</button>
          <button type="button" id="paste-clip-btn" class="btn-secondary btn-compact" style="padding: 10px;">Paste &amp; Send</button>
        </div>
        <ul id="clip-list" class="file-list" hidden></ul>
      </section>
    </div>

    <!-- Optional Zero-Warning Personal Root CA Guide -->
    <details id="ca-guide-box" class="ca-guide" hidden>
      <summary>Zero TLS Warnings Setup (One-Time Personal CA)</summary>
      <ol>
        <li>Tap <strong>Download Personal CA (.crt)</strong> below.</li>
        <li>On Android, open <strong>Settings -&gt; Security and privacy -&gt; More security settings -&gt; Install from device storage -&gt; CA certificate</strong> (tap <em>Install anyway</em>).</li>
        <li>Select <code>EnclaveDrop-Personal-CA.crt</code> from Downloads. Future EnclaveDrop sessions connect with a trusted HTTPS padlock and zero browser warnings.</li>
      </ol>
      <a id="ca-download-link" href="/api/ca.crt" class="btn-link btn-secondary btn-compact" download="EnclaveDrop-Personal-CA.crt">Download Personal CA (.crt)</a>
    </details>
  </main>

  <footer>
    100% Offline - Never Connects to the Internet &bull; Zero Cloud &bull; Zero Developer Options Required
  </footer>

  <script nonce="__CSP_NONCE__">
    (() => {
      const viewUnpaired = document.getElementById('view-unpaired');
      const unpairedDesc = document.getElementById('unpaired-desc');
      const viewPending = document.getElementById('view-pending');
      const viewPaired = document.getElementById('view-paired');
      const codeBox = document.getElementById('verification-code-box');
      const disconnectBtn = document.getElementById('disconnect-btn');
      const connSubtitle = document.getElementById('conn-subtitle');
      const announcer = document.getElementById('live-announcer');
      const caGuideBox = document.getElementById('ca-guide-box');
      const caDownloadLink = document.getElementById('ca-download-link');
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

      const macFilesEmpty = document.getElementById('mac-files-empty');
      const macFilesList = document.getElementById('mac-files-list');
      const downloadZipLink = document.getElementById('download-zip-link');

      const clipInput = document.getElementById('clip-input');
      const sendClipBtn = document.getElementById('send-clip-btn');
      const pasteClipBtn = document.getElementById('paste-clip-btn');
      const clearClipBtn = document.getElementById('clear-clip-btn');
      const clipList = document.getElementById('clip-list');

      const CHUNK_THRESHOLD_BYTES = 8 * 1024 * 1024; // 8 MB
      let currentXHR = null;
      let activeUploadId = null;
      let uploadCancelled = false;
      let isUploading = false;
      let currentMacFilesSig = '';
      let currentClipSig = '';
      let wakeLockSentinel = null;
      let csrfToken = '';
      let dlToken = '';

      function scrubSensitiveDOM() {
        csrfToken = '';
        dlToken = '';
        currentMacFilesSig = '';
        currentClipSig = '';
        clipInput.value = '';
        while (sentList.firstChild) sentList.removeChild(sentList.firstChild);
        while (macFilesList.firstChild) macFilesList.removeChild(macFilesList.firstChild);
        while (clipList.firstChild) clipList.removeChild(clipList.firstChild);
        sentHistoryWrap.hidden = true;
        macFilesList.hidden = true;
        macFilesEmpty.hidden = false;
        downloadZipLink.hidden = true;
        clipList.hidden = true;
        clearClipBtn.hidden = true;
      }

      function withDlToken(path) {
        if (!dlToken) return path;
        return path + (path.includes('?') ? '&' : '?') + 'dl=' + encodeURIComponent(dlToken);
      }

      const supportsNativeFileShare = typeof navigator.share === 'function' && typeof navigator.canShare === 'function';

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
        caGuideBox.hidden = !(extra.caAvailable && (state === 'paired' || state === 'pending_approval'));

        if (state === 'locked_other_device') {
          scrubSensitiveDOM();
          unpairedDesc.textContent = 'This Mac session is locked to another browser tab or device. Click "New QR" on your Mac to pair again.';
          connSubtitle.textContent = 'Session Locked';
        } else if (state === 'unpaired') {
          scrubSensitiveDOM();
          connSubtitle.textContent = 'Waiting for QR Scan';
        } else if (state === 'pending_approval') {
          codeBox.textContent = extra.verificationCode || '---';
          connSubtitle.textContent = 'Awaiting Mac Approval';
          caDownloadLink.href = '/api/ca.crt';
        } else if (state === 'paired') {
          if (extra.csrfToken) csrfToken = extra.csrfToken;
          if (extra.dlToken) dlToken = extra.dlToken;
          caDownloadLink.href = withDlToken('/api/ca.crt');
          downloadZipLink.href = withDlToken('/api/download-all.zip');
          connSubtitle.textContent = 'Paired & Encrypted (TLS 1.3)';
          const folderDesc = extra.autoFolderMode ? 'Auto-sort: ' + extra.autoFolderMode : 'Single Folder';
          const dedupDesc = extra.skipDuplicates ? 'SHA-256 Duplicate Skip ON' : 'Duplicate Skip OFF';
          sendModeDesc.textContent = folderDesc + ' | ' + dedupDesc + ' | Auto-resumable 8K video chunks.';
          renderOutgoingFiles(extra.outgoingFiles || []);
          renderClipboardMessages(extra.clipboardMessages || []);
        }
      }

      async function shareFileViaAndroidSheet(fileMeta, triggerBtn) {
        const prevLabel = triggerBtn.textContent;
        triggerBtn.disabled = true;
        triggerBtn.textContent = '...';
        try {
          const resp = await fetch(withDlToken('/api/download/' + encodeURIComponent(fileMeta.id)));
          if (!resp.ok) throw new Error('Download failed');
          const blob = await resp.blob();
          const fileObj = new File([blob], fileMeta.name, { type: fileMeta.mimeType || 'application/octet-stream' });
          if (navigator.canShare && navigator.canShare({ files: [fileObj] })) {
            await navigator.share({ files: [fileObj], title: fileMeta.name });
          } else {
            showBanner('Native Share Sheet does not support this file type directly; tap Save instead.');
          }
        } catch (err) {
          if (err && err.name !== 'AbortError') {
            showBanner('Could not share file directly; tap Save instead.');
          }
        } finally {
          triggerBtn.disabled = false;
          triggerBtn.textContent = prevLabel;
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
          downloadZipLink.hidden = true;
          return;
        }

        macFilesEmpty.hidden = true;
        macFilesList.hidden = false;
        downloadZipLink.hidden = files.length < 2;

        for (const f of files) {
          const li = document.createElement('li');
          li.className = 'file-item';

          if (f.hasThumbnail) {
            const img = document.createElement('img');
            img.className = 'thumb-img';
            img.src = withDlToken('/api/thumbnail/' + encodeURIComponent(f.id));
            img.alt = '';
            img.width = 44;
            img.height = 44;
            img.loading = 'lazy';
            li.appendChild(img);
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

          // Offer native Android Share button for files <= 120 MB
          if (supportsNativeFileShare && (f.size || 0) <= 125829120) {
            const shareBtn = document.createElement('button');
            shareBtn.type = 'button';
            shareBtn.className = 'btn-secondary btn-compact';
            shareBtn.textContent = 'Share';
            shareBtn.addEventListener('click', () => shareFileViaAndroidSheet(f, shareBtn));
            actions.appendChild(shareBtn);
          }

          const link = document.createElement('a');
          link.className = 'btn-link btn-primary btn-compact';
          link.href = withDlToken('/api/download/' + encodeURIComponent(f.id));
          link.setAttribute('download', f.name);
          link.textContent = 'Save';
          actions.appendChild(link);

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
              await navigator.clipboard.writeText(item.text || '');
              copyBtn.textContent = 'Copied';
              setTimeout(() => { copyBtn.textContent = 'Copy'; }, 1400);
            } catch (_) {
              showBanner('Select text manually to copy on this browser.');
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
        if (!clean) return;
        try {
          const resp = await fetch('/api/clipboard', {
            method: 'POST',
            headers: {
              'Content-Type': 'application/json',
              'X-EnclaveDrop-CSRF': csrfToken
            },
            body: JSON.stringify({ text: clean })
          });
          const data = await resp.json();
          if (resp.ok) {
            clipInput.value = '';
            renderClipboardMessages(data.clipboardMessages || []);
            showBanner('Sent text to your Mac clipboard pad.', false);
          } else {
            showBanner(data.error || 'Could not send clipboard text.');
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
        pill.textContent = res.duplicateSkipped ? 'Duplicate Skipped' : 'Verified';

        li.appendChild(meta);
        li.appendChild(pill);
        sentList.prepend(li);
      }

      function updateProgressUI(loadedBytes, totalBytes, startedAtMs, prefixNote = '') {
        const pct = totalBytes > 0 ? Math.min(100, Math.round((loadedBytes / totalBytes) * 100)) : 100;
        uploadProgress.value = pct;
        uploadPercent.textContent = pct + '%';

        const elapsedSec = Math.max(0.05, (performance.now() - startedAtMs) / 1000);
        const mbps = (loadedBytes / 1048576) / elapsedSec;
        const remainingBytes = Math.max(0, totalBytes - loadedBytes);
        const etaSec = mbps > 0.1 ? Math.ceil((remainingBytes / 1048576) / mbps) : 0;
        const etaText = etaSec > 0 ? ' - ' + etaSec + 's left' : '';
        uploadSpeedEta.textContent = prefixNote + mbps.toFixed(1) + ' MB/s (' + formatBytes(loadedBytes) + ' / ' + formatBytes(totalBytes) + ')' + etaText;
      }

      function sendSingleShotFile(file, index, totalCount) {
        return new Promise((resolve, reject) => {
          const xhr = new XMLHttpRequest();
          currentXHR = xhr;
          const startedAt = performance.now();

          uploadLabel.textContent = '(' + index + '/' + totalCount + ') ' + file.name;
          uploadProgress.value = 0;
          uploadPercent.textContent = '0%';
          uploadSpeedEta.textContent = '0 MB/s - ' + formatBytes(file.size);

          xhr.open('POST', '/api/upload', true);
          xhr.setRequestHeader('Content-Type', 'application/octet-stream');
          xhr.setRequestHeader('X-File-Name', encodeURIComponent(file.name));
          xhr.setRequestHeader('X-EnclaveDrop-CSRF', csrfToken);

          xhr.upload.addEventListener('progress', (ev) => {
            if (!ev.lengthComputable) return;
            updateProgressUI(ev.loaded, ev.total, startedAt);
          });

          xhr.addEventListener('load', () => {
            currentXHR = null;
            if (xhr.status >= 200 && xhr.status < 300) {
              try {
                resolve(JSON.parse(xhr.responseText));
              } catch (_) {
                resolve({ name: file.name, size: file.size, sha256: '' });
              }
            } else {
              let errMsg = 'Upload failed (' + xhr.status + ')';
              try {
                const errJson = JSON.parse(xhr.responseText);
                if (errJson.error) errMsg = errJson.error;
              } catch (_) {}
              reject(new Error(errMsg));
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

          xhr.send(file);
        });
      }

      function sendOneChunkXHR(uploadId, blobSlice, chunkOffset, totalFileSize, baselineBytes, startedAtMs, resumeTag) {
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
            const totalUploadedNow = chunkOffset + ev.loaded;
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
                resolve(JSON.parse(xhr.responseText));
              } catch (_) {
                resolve({ receivedBytes: chunkOffset + blobSlice.size });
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

          xhr.send(blobSlice);
        });
      }

      async function sendResumableChunkedFile(file, index, totalCount) {
        uploadLabel.textContent = '(' + index + '/' + totalCount + ') ' + file.name;
        const clientKey = String(file.lastModified || 0);

        const initResp = await fetch('/api/upload/init', {
          method: 'POST',
          headers: {
            'Content-Type': 'application/json',
            'X-EnclaveDrop-CSRF': csrfToken
          },
          body: JSON.stringify({
            filename: file.name,
            totalBytes: file.size,
            clientKey
          })
        });
        const initData = await initResp.json();
        if (!initResp.ok) {
          throw new Error(initData.error || 'Failed to initialize resumable transfer.');
        }

        const uploadId = initData.uploadId;
        activeUploadId = uploadId;
        const chunkSize = initData.chunkSize || (16 * 1024 * 1024);
        let offset = initData.receivedBytes || 0;
        const baselineBytes = offset;
        const resumeTag = offset > 0 ? '[Resumed] ' : '';
        const startedAtMs = performance.now();

        if (offset > 0) {
          const pct = Math.min(100, Math.round((offset / file.size) * 100));
          uploadProgress.value = pct;
          uploadPercent.textContent = pct + '%';
          uploadSpeedEta.textContent = 'Resuming from ' + formatBytes(offset) + '...';
        }

        while (offset < file.size) {
          if (uploadCancelled) throw new Error('CANCELLED');
          const nextEnd = Math.min(file.size, offset + chunkSize);
          const slice = file.slice(offset, nextEnd);

          let attempt = 0;
          while (true) {
            try {
              const chunkRes = await sendOneChunkXHR(uploadId, slice, offset, file.size, baselineBytes, startedAtMs, resumeTag);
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
              uploadSpeedEta.textContent = 'Wi-Fi blip - retrying chunk (' + attempt + '/4)...';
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
          body: JSON.stringify({ uploadId })
        });
        const completeData = await completeResp.json();
        activeUploadId = null;
        if (!completeResp.ok) {
          throw new Error(completeData.error || 'Failed finalizing chunked file.');
        }
        return completeData;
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
            const res = file.size > CHUNK_THRESHOLD_BYTES
              ? await sendResumableChunkedFile(file, i + 1, files.length)
              : await sendSingleShotFile(file, i + 1, files.length);
            addSentHistoryRow(res, file);
            if (res.duplicateSkipped) {
              skippedCount++;
            } else {
              savedCount++;
            }
          }
          if (!uploadCancelled && (savedCount > 0 || skippedCount > 0)) {
            const parts = [];
            if (savedCount > 0) parts.push('Saved ' + savedCount + (savedCount === 1 ? ' file' : ' files'));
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
        if (!pairToken) return false;

        history.replaceState(null, '', window.location.pathname);

        try {
          const resp = await fetch('/api/pair', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({
              pairToken,
              deviceLabel: detectDeviceLabel()
            })
          });
          const data = await resp.json();
          if (!resp.ok) {
            showBanner(data.error || 'Pairing rejected.');
            return false;
          }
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
          const data = await resp.json();
          setViewState(data.state, data);
        } catch (_) {
          connSubtitle.textContent = 'Mac Session Offline';
        }
      }

      pickMediaBtn.addEventListener('click', () => mediaInput.click());
      pickFilesBtn.addEventListener('click', () => anyFileInput.click());
      mediaInput.addEventListener('change', () => handleSelectedFiles(mediaInput.files));
      anyFileInput.addEventListener('change', () => handleSelectedFiles(anyFileInput.files));

      cancelUploadBtn.addEventListener('click', async () => {
        uploadCancelled = true;
        const cancelId = activeUploadId;
        if (currentXHR) currentXHR.abort();
        if (cancelId) {
          try {
            await fetch('/api/upload/cancel', {
              method: 'POST',
              headers: {
                'Content-Type': 'application/json',
                'X-EnclaveDrop-CSRF': csrfToken
              },
              body: JSON.stringify({ uploadId: cancelId })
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
        try {
          const resp = await fetch('/api/clipboard/clear', {
            method: 'POST',
            headers: {
              'Content-Type': 'application/json',
              'X-EnclaveDrop-CSRF': csrfToken
            },
            body: '{}'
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
        scrubSensitiveDOM();
        setViewState('unpaired');
        showBanner('Disconnected and wiped session credentials.', false);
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
