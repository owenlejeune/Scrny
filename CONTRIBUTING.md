# Contributing to Scrny

Thanks for your interest in contributing to Scrny!

## Prerequisites

- macOS with Xcode installed
- [`scrcpy`](https://github.com/Genymobile/scrcpy) (`brew install scrcpy`)
- Android Platform Tools / `adb` (`brew install android-platform-tools`)

## Building Locally

1. Clone the repository and open `Scrny.xcodeproj` in Xcode.
2. *(Optional, for signed local builds)* Copy `Config/Local.xcconfig.example` to `Config/Local.xcconfig` and set your Apple Developer Team ID:
   ```text
   DEVELOPMENT_TEAM = YOUR_TEAM_ID
   ```
   `Config/Local.xcconfig` is gitignored and automatically included by `Config/Base.xcconfig`.
3. To build from the command line without code signing:
   ```bash
   xcodebuild -project Scrny.xcodeproj -scheme Scrny -configuration Debug -destination 'platform=macOS' build CODE_SIGNING_ALLOWED=NO
   ```

## Project Structure

- `Scrny/ScrnyApp.swift` — App entry point (`MenuBarExtra`, `Settings`, `AppDependencyManager` setup)
- `Scrny/Models/` — Value models (`Device`, `LaunchEnums`, `LaunchConfiguration`, `DeviceOptions`)
- `Scrny/Services/` — Process execution, pure output parsers, `ADBService`, `ScrcpyService`, `ProfileStore`, `AppSettings`, `DeviceMonitor`, `GlobalHotkeyManager`, `ScrnyAppIntents`, `SystemUtilities`
- `Scrny/Views/` — SwiftUI views grouped into `Components/`, `Options/`, `Popover/`, and `Settings/`
- `Scrny/Localizable.strings` — Localized user-facing strings
- `ScrnyTests/` — Swift Testing unit test suites (`ParserTests`, `LaunchConfigurationTests`, `PersistenceTests`)
- `Scripts/` — Localization audit (`audit_localization.py`) and release packaging (`package_release.sh`)

## Running Tests & Audits

```bash
python3 Scripts/audit_localization.py
xcodebuild test -project Scrny.xcodeproj -scheme Scrny -configuration Debug -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO SWIFT_TREAT_WARNINGS_AS_ERRORS=YES
```

## Code Guidelines

- **Zero compiler warnings**: Keep both Debug and Release builds warning-free (the project uses Swift concurrency checking with `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` and `SWIFT_APPROACHABLE_CONCURRENCY = YES`).
- **Localization**: Place all user-facing strings in `Scrny/Localizable.strings` (use `Text(verbatim:)` only for non-localizable tokens such as resolutions, symbols, or shortcut glyphs). Remove any keys that are no longer referenced.
- **Separation of concerns**: Keep CLI output parsing in `Parsers.swift` and subprocess execution in `ProcessRunner.swift` / `ADBService.swift` / `ScrcpyService.swift` so logic stays testable and off the main actor.
- **Backwards compatibility**: Preserve decoding compatibility for existing saved `LaunchConfiguration` profiles and `UserDefaults` settings when adding new options.

## Submitting a Pull Request

1. Fork the repository and create a branch for your change.
2. Keep pull requests focused on a single bug fix or feature.
3. Verify the project builds cleanly with zero warnings and test affected flows on a physical Android device or emulator.
4. Open a pull request using the PR template, describing what changed and how it was tested.
