# Security Policy

## Supported versions

Only the latest [release](https://github.com/gauthig/newjeweled/releases/latest)
receives fixes.

## Reporting a vulnerability

Please do not open a public issue. Use GitHub's private vulnerability reporting:
[Report a vulnerability](https://github.com/gauthig/newjeweled/security/advisories/new).

Include the affected version, steps to reproduce and the impact you observed. This is a
personal project, so responses are best-effort.

## Scope and design

- The game requests no network permissions; `android.permission.VIBRATE` is its only
  permission. CI rejects changes that add network access.
- Save data stays in the app's private storage (`user://`).
- Signing keys are never stored in the repository. CI reads the optional release
  keystore from encrypted GitHub Actions secrets.
- Install APKs only from this repository's Releases page.
