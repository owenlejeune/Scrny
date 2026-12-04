cask "scrny" do
  version "1.0.0"
  sha256 :no_check

  url "https://github.com/owenlejeune/Scrny/releases/download/v#{version}/Scrny-#{version}-universal.dmg"
  name "Scrny"
  desc "Native macOS menu bar controller for Android mirroring with scrcpy and ADB"
  homepage "https://github.com/owenlejeune/Scrny"

  depends_on macos: ">= :sequoia"
  depends_on formula: "scrcpy"
  depends_on cask: "android-platform-tools"

  app "Scrny.app"

  caveats <<~EOS
    Scrny is ad-hoc signed (not notarized with an Apple Developer ID).
    If macOS blocks the first launch, install with `--no-quarantine` or run:
      xattr -dr com.apple.quarantine /Applications/Scrny.app
  EOS

  zap trash: [
    "~/Library/Preferences/com.dnfapps.Scrny.plist",
    "~/Library/Caches/com.dnfapps.Scrny",
  ]
end
