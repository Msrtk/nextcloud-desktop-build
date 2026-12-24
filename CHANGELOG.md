# Changelog

## 35.0.6 - Research build 1

- Pinned official upstream source.
- Added PR-10850 for discovery performance.
- Added original and patched Windows CI variants.
- Added automated build and test reports.

## 35.0.6 R3 — candidate

- Preserve the existing account and sync-journal identity while introducing OKFlex Sync presentation and original replacement artwork.
- Narrow expected Office exclusions in status reporting; retain genuine warning and error reporting.
- Use an independent MSI UpgradeCode and classic shell overlay identifiers; preserve Cloud Files identifiers for compatibility.
- Disable the upstream updater at runtime; default to no update checks.
- Add explicit downgrade opt-in for different MSI versions, legacy MSI detection and protected candidate packaging.
- Include exact patched source and build inputs plus MSI and payload inventory.
- Windows build, runtime, upgrade, rollback and redistribution review pending.

## R3 final candidate revision

- Increase visible state icon area without changing shell overlay assets.
- Translate new About and legal notice text into Russian using Qt translation contexts.
- Replace MSI COM property queries with read-only native MSI API queries.
- Validate the actual QtKeychain translation location.
- Retain warnings for Office exclusions with uncertain remote or journal state.
- Candidate only: Windows validation and redistribution review remain pending.

### R3 build 6 candidate
- Restore the five original Explorer status ICOs and five associated SVGs byte-for-byte; retain application and tray artwork.
- Refine reporting for explicitly ignored local Office temporary files with previous journal/remote entries; keep remote-only exclusions and real errors visible.
- Guard missing activity icons and add Office name classification tests.
- Initialize the logger before Qt Test captures messages; collect updater failure diagnostics per test function.
- Windows runtime validation pending.
