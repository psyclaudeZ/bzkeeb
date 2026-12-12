# Local development

- Quit bzkeeb before replacing its signed app bundle.
- Every local app rebuild MUST use `./scripts/build-app.sh` and the persistent `bzkeeb Local Development` signing identity. NEVER use ad-hoc signing (`codesign --sign -`) or silently fall back to it. If the identity is unavailable, stop before replacing the app. `BZKEEB_SIGNING_IDENTITY` may select another persistent identity explicitly.
- Verify the rebuilt bundle with `codesign --verify --deep --strict --verbose=2 dist/bzkeeb.app` and inspect `codesign -d -r- --verbose=2 dist/bzkeeb.app`. Its designated requirement must use the signing certificate, not a build-specific `cdhash`. A successful compile or process launch is NOT proof that hotkeys work.
- After relaunching, verify the process and test an actual activation shortcut. Inspect recent TCC logs for `dev.bzkeeb.prototype` if hotkeys fail. Do not report the app as working while Accessibility or event-tap access is blocked.
- An old ad-hoc grant can survive a rebuild and reject the new signature. After confirming a mismatch, quit the app, reset ONLY `dev.bzkeeb.prototype` with `tccutil reset Accessibility dev.bzkeeb.prototype`, reopen the signed app, and have the user re-enable it in Accessibility settings. Do not reset unrelated apps. Switching from ad-hoc to persistent signing requires this one-time reauthorization; keep the identity unchanged on subsequent builds.
- Keep local build and permission troubleshooting out of the public README.
