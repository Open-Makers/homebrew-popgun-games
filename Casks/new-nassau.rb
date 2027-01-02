cask "new-nassau" do
  version "0.28.2"
  sha256 "940e4e4cd0b8c9e325941e54d72f055fae742a5556340512e0e6d75c74bd2cdc"

  url "https://github.com/Open-Makers/popgun-new-nassau/releases/download/v#{version}/new-nassau-v#{version}-macos.zip"
  name "New Nassau"
  desc "18th-century Caribbean pirate voxel sandbox powered by PopGun"
  homepage "https://github.com/Open-Makers/popgun-new-nassau"

  depends_on :macos

  app "New Nassau.app"

  postflight_steps do
    run "/usr/bin/xattr",
        args:         ["-dr", "com.apple.quarantine", "{{appdir}}/New Nassau.app"],
        must_succeed: false
  end

  zap trash: "~/Library/Application Support/Godot/app_userdata/New Nassau"

  caveats <<~EOS
    New Nassau is currently ad-hoc signed. If macOS Gatekeeper blocks launch:
      xattr -cr "#{appdir}/New Nassau.app"
    or open System Settings -> Privacy & Security -> Open Anyway.
  EOS
end
