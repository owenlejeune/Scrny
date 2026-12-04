<p align="center">
  <img src="Scrny/Assets.xcassets/AppIcon.appiconset/icon_128x128@2x.png" width="128" height="128" alt="Scrny app icon" />
</p>

<h1 align="center">Scrny</h1>

<p align="center">
  <strong>Native macOS menu bar controller for Android mirroring with <code>scrcpy</code> and <code>adb</code>.</strong>
</p>

<p align="center">
  <a href="https://github.com/owenlejeune/Scrny/actions/workflows/ci.yml">
    <img src="https://github.com/owenlejeune/Scrny/actions/workflows/ci.yml/badge.svg" alt="CI" />
  </a>
  <img src="https://img.shields.io/badge/macOS-15.0%2B-000000?logo=apple" alt="macOS 15.0+" />
  <img src="https://img.shields.io/badge/Arch-Apple%20Silicon%20%26%20Intel-0D9488" alt="Universal Binary" />
  <a href="LICENSE">
    <img src="https://img.shields.io/badge/License-MIT-blue.svg" alt="MIT License" />
  </a>
</p>

---

**Scrny** lives quietly in your macOS menu bar and turns [`scrcpy`](https://github.com/Genymobile/scrcpy) and `adb` into a fast, native Control Center-style workflow—complete with multi-session mirroring, virtual displays, wireless ADB pairing, drag-and-drop APK installs, saved profiles, global hotkeys, and Apple Shortcuts support.

## Features

### Mirroring & Multi-Session Control
- **Instant device discovery**: Event-driven monitoring via `adb track-devices` for USB devices, Android emulators, and wireless ADB endpoints, with custom device nicknames.
- **Multiple concurrent sessions**: Launch and manage multiple `scrcpy` windows per device (e.g., main display + dedicated virtual app display + camera feed) with live session controls and active-session menu bar counter.
- **Session diagnostics**: Captures `scrcpy` output and displays actionable error banners with one-click **Copy Log** whenever a session fails unexpectedly.

### Virtual Displays, App Launching & Specialized Modes
- **Virtual displays (`--new-display`)**: Preset and custom resolutions (`2560×1440`, `1920×1080`, `1080×1920`, `1280×720`, `720×1280`, or custom) and DPI, `--flex-display`, system decoration toggle, content persistence, and display IME policy.
- **Direct app launch (`--start-app`)**: Searchable installed-app picker (filterable by user vs. all apps) with optional force-stop restart (`--start-app=+`).
- **Audio & video control**: Unified audio modes (forward to Mac, duplicate on both, device-only, microphone capture), FPS / max-size / bitrate / codec (`H.264`, `H.265`, `AV1`) presets, capture orientation lock/flip, target `--display-id`, and custom extra flags.
- **Camera & HID modes**: Mirror front, back, or external Android cameras (with torch toggle), enable UHID keyboard/mouse/gamepad passthrough, and record sessions to `.mp4` or `.mkv`.

### Wireless ADB & Quick Device Utilities
- **Cable-free mirroring**: One-click **Switch to Wireless** from USB (`adb tcpip 5555`), manual `IP:port` connect, Android 11+ Wireless Debugging **Pair** with 6-digit code, recent wireless history, and one-click disconnect.
- **Quick device actions**: Capture screenshots directly to the macOS clipboard (PNG + TIFF) or save to disk, **drag-and-drop `.apk` files** onto any device row to install or any other files to push to `/sdcard/Download/`, toggle screen power, open Developer Settings, and reboot.

### Profiles, Hotkeys & Automation
- **Launch Profiles**: Save reusable configurations with custom icons, live CLI command previews, and optional per-device **auto-launch on connect**.
- **Global hotkeys**: Bind system-wide keyboard shortcuts to launch any saved profile from anywhere on macOS.
- **Apple Shortcuts, Spotlight & Raycast**: Native App Intents for **Launch Scrny Profile**, **Mirror Android Device**, **Capture Android Screenshot**, and **Stop All Scrny Sessions**.
- **Native macOS Settings (`⌘,`)**: Launch at Login, configurable quit behavior (stop sessions on quit or keep them running), recordings folder picker, and custom `adb`/`scrcpy` binary paths with version checks.

---

## Requirements

- **macOS 15.0 (Sequoia)** or newer (Universal binary for Apple Silicon & Intel)
- **[scrcpy](https://github.com/Genymobile/scrcpy)** (`3.1+` recommended for virtual displays, app launching, audio duplication, and HID controls)
- **Android Platform Tools (`adb`)**

Install both dependencies with [Homebrew](https://brew.sh):

```bash
brew install scrcpy android-platform-tools
```

---

## Installation

### Install via Homebrew

Scrny is not in the default Homebrew Cask repository, so tap this repository first (Homebrew will also install `scrcpy` and `android-platform-tools` automatically):

```bash
brew tap owenlejeune/scrny https://github.com/owenlejeune/Scrny
brew install --cask --no-quarantine scrny
```

> **Note:** `--no-quarantine` avoids the first-launch Gatekeeper prompt for ad-hoc signed releases. If you omit it, clear quarantine once with `xattr -dr com.apple.quarantine /Applications/Scrny.app` or via **System Settings → Privacy & Security → Open Anyway**.

### Download from GitHub Releases

1. Download the latest `Scrny-<version>-universal.dmg` from [GitHub Releases](https://github.com/owenlejeune/Scrny/releases).
2. Open the `.dmg` and drag **Scrny.app** into **Applications**.
3. **First launch (ad-hoc signed build)**: Scrny is currently ad-hoc signed without an Apple Developer ID certificate, so macOS Gatekeeper may warn on first open. Clear quarantine once using either option:
   - **Terminal**:
     ```bash
     xattr -dr com.apple.quarantine /Applications/Scrny.app
     ```
   - **System Settings**: Open Scrny once, then go to **System Settings → Privacy & Security** and click **Open Anyway**.

### Build from Source

```bash
git clone https://github.com/owenlejeune/Scrny.git
cd Scrny
xcodebuild -project Scrny.xcodeproj -scheme Scrny -configuration Release -destination 'platform=macOS' build CODE_SIGNING_ALLOWED=NO
```

Or open `Scrny.xcodeproj` in Xcode and run the `Scrny` scheme. See [CONTRIBUTING.md](CONTRIBUTING.md) for optional local signing configuration (`Config/Local.xcconfig.example`) and test commands.

---

## Keyboard Shortcuts

| Shortcut | Action |
| --- | --- |
| `⌘R` | Refresh connected devices and re-scan tools (when popover is open) |
| `⌘,` | Open Settings |
| `⌘Q` | Quit Scrny |
| *Custom* | Launch any saved Profile globally (configure in **Settings → Profiles**) |

---

## Troubleshooting & FAQ

**Scrny says `adb` or `scrcpy` was not found even though they are installed.**
Scrny automatically searches Homebrew paths (`/opt/homebrew/bin`, `/usr/local/bin`), `~/Library/Android/sdk/platform-tools/adb`, and your login shell `PATH`. If you use a non-standard install location, open **Settings → Tools** (`⌘,`) to browse for custom binary paths, then click **Re-scan Tools**.

**Some options (virtual displays, app launch, HID controls, or audio duplication) fail to launch.**
Check your detected `scrcpy` version in **Settings → Tools**. `scrcpy 3.1` or newer is recommended (update via `brew upgrade scrcpy`). Click **Copy Log** on any error banner to inspect the exact command and `scrcpy` error output.

**Wireless Debugging pairing succeeded, why isn't the device connected yet?**
Android's Wireless Debugging uses two different ports: a temporary **pairing port** (shown inside *Pair device with pairing code*) and a **connection port** (shown on the main *Wireless debugging* screen). After pairing in the **Pair** tab, switch to the **Connect** tab and enter the connection `IP:port`.

**How do I report a bug?**
If a mirroring session fails, click **Copy Log** on the diagnostic banner in Scrny and paste it into a [Bug Report](https://github.com/owenlejeune/Scrny/issues/new/choose).

---

## Contributing & Security

- Contributions are welcome! See [CONTRIBUTING.md](CONTRIBUTING.md) for architecture overview, coding conventions, localization checks, and unit testing instructions.
- To report a security vulnerability privately, see [SECURITY.md](SECURITY.md).

## Credits

Scrny is a native macOS frontend built on top of two essential open-source tools:
- [Genymobile/scrcpy](https://github.com/Genymobile/scrcpy)
- [Android SDK Platform Tools (`adb`)](https://developer.android.com/tools/releases/platform-tools)

## License

Scrny is released under the [MIT License](LICENSE).
