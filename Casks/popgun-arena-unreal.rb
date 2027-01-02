cask "popgun-arena-unreal" do
  version "0.28.2"
  sha256 "436408ea6ef2b3c2195e15fe054a4eb93e49e5c99f26669daf98374b1beeb857"

  url "https://github.com/Open-Makers/popgun-space-arena-unreal/releases/download/v#{version}/popgun-arena-unreal-v#{version}-macos.zip"
  name "PopGun Arena Unreal"
  desc "Standalone Unreal Engine 5 Space Arena multiplayer game powered by PopGun"
  homepage "https://github.com/Open-Makers/popgun-space-arena-unreal"

  depends_on :macos

  app "PopGun Arena Unreal.app"

  postflight_steps do
    run "/usr/bin/xattr",
        args:         ["-dr", "com.apple.quarantine", "{{appdir}}/PopGun Arena Unreal.app"],
        must_succeed: false
  end

  zap trash: [
    "~/Library/Application Support/Epic/SpaceArena",
    "~/Library/Logs/SpaceArena",
    "~/Library/Preferences/gg.maxc.popgun.arena.unreal.plist",
    "~/Library/Saved Application State/gg.maxc.popgun.arena.unreal.savedState",
  ]

  caveats <<~EOS
    PopGun Arena Unreal is currently ad-hoc signed. If macOS Gatekeeper blocks launch:
      xattr -cr "#{appdir}/PopGun Arena Unreal.app"
    or open System Settings -> Privacy & Security -> Open Anyway.
  EOS
end
