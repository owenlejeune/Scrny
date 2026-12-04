# Security Policy

## Supported Versions

Security updates are provided for the latest release of Scrny.

| Version | Supported |
| ------- | --------- |
| Latest release (`1.x`) | Yes |
| Older releases | No |

## Reporting a Vulnerability

Please **do not** report security vulnerabilities through public GitHub issues.

Instead, report vulnerabilities privately via GitHub's **Security Advisories** feature (**Security → Advisories → Report a vulnerability** on this repository).

Please include:
- A clear description of the vulnerability and potential impact
- Steps to reproduce or a proof of concept
- Your macOS, Scrny, `scrcpy`, and `adb` versions

You should receive an acknowledgment within 7 days, along with updates as the issue is investigated and resolved.

## Scope Notes

Scrny is a native macOS menu bar wrapper that launches user-installed `adb` and `scrcpy` binaries. Vulnerabilities in `scrcpy` or `adb` themselves should be reported directly to their respective upstream projects ([Genymobile/scrcpy](https://github.com/Genymobile/scrcpy) or the Android Open Source Project).
