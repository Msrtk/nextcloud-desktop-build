# Release checklist — OKFlex Sync R3

This is a candidate gate, not a certification or legal opinion.

## Current development state

- [x] Known upstream commit and ordered patches.
- [x] Original custom SVG artwork and branded application/MSI assets prepared.
- [x] Source archive generation uses the full patched tree, not upstream HEAD alone.
- [x] New product, installer and traditional shell-extension identifiers; old internal configuration, credential, URI and Cloud Files compatibility identifiers intentionally retained.
- [ ] Windows compilation and CTest run; targeted tests must pass. Historical UpdaterTest failure is not resolved and remains an explicit release blocker until understood.
- [ ] Verify branding in executable, installer, Explorer, tray, legal information, and account wizard. Review all embedded logos and marks.
- [ ] Verify clean installation and replacement of R2 and supported official MSI, including account, credentials, local sync path, journal, Explorer overlays/CFAPI and autostart. Test actual upgrade/rollback on disposable data; never run both clients concurrently.
- [ ] Validate same-version reinstall, newer-version rejection and explicit ALLOWDOWNGRADE=1. The MSI comparison ignores revision component four. For rollback to R2/official use a controlled uninstall/reinstall with backups; their installers do not recognize the independent R3 UpgradeCode.
- [ ] Test file creation, edit, rename, delete, Office lock files, genuine permission errors, log rotation, Russian translation and updater isolation.
- [ ] Inspect bundled dependencies, versions, notices, license terms, corresponding source/relinking requirements and redistributable runtime terms. Payload inventory is a starting point, not proof of compliance.
- [ ] Review upstream trademark guidance, remaining marks and project name, verify attribution and exact source availability. Keep all upstream licenses and applicable notices; never represent the build as official.
- [ ] Review unsigned MSI in Windows Defender/SmartScreen. For public release consider appropriate independent Authenticode signing; never use unrelated corporate or government credentials.
- [ ] Approve English release notes, download hashes and short user instructions. Publish only tested files and corresponding sources.

## Known decisions

R3 uses a separate MSI product family with an explicit legacy-MSI upgrade path. The current program directory is reused when the old MSI reports it; clean installations default to the new product name. Old account internals remain to avoid reauthorization or database rebuilding; actual preservation has not yet been tested with R3. Managed device policies in the upstream registry path remain honored. The installer remains unsigned.

Build 6 remains experimental: verify Office exclusion classification, overlay rendering, updater tests and third-party notices before release.

- [ ] Compare Explorer overlays with upstream at all icon sizes and in Details view, including shared items. Confirm Office local/remote distinction and that a real sync error still triggers a warning.
