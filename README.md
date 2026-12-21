# Nextcloud Desktop Build

Unofficial Windows x64 research builds.

Not an official Nextcloud release.

## Baseline

- Nextcloud Desktop: v35.0.6
- Upstream commit: 24f5fe9fa587905ce19f46b54b1f6a61615c384c
- Qt: 6.11.2
- Windows build environment: MSVC 2022

## Performance patch

Based on the public contribution by ralftar:

https://github.com/nextcloud/desktop/pull/10850

The patch avoids redundant lock probes for unchanged files.

## Build variants

- original: unmodified upstream
- patched: upstream with PR-10850

The workflow compiles both variants and runs the upstream test suite.

## Status

Experimental. Not approved for production deployment.

## Licensing

Upstream source and modifications retain their applicable
licenses and copyright notices. See COPYING and LICENSES.

Nextcloud is a trademark of its respective owner.
This project is not affiliated with or endorsed by Nextcloud GmbH.
