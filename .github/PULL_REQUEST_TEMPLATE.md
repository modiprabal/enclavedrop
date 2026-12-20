## Summary

- Describe what this PR changes and why.

## Security & Quality Checklist

- [ ] `./build_app.sh` compiles cleanly with zero warnings and zero errors.
- [ ] All 25 security and streaming vectors in `scripts/verify_server.swift` pass.
- [ ] Zero outbound internet calls, analytics, CDNs, or third-party Swift dependencies were added.
- [ ] `strings dist/EnclaveDrop.app/Contents/MacOS/EnclaveDrop | grep -E "https?://[a-zA-Z0-9]" | grep -v "w3.org/2000/svg"` returns empty.
- [ ] Saved incoming files preserve strict `0600` owner-only permissions (`0700` on directories).
