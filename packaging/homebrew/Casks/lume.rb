# frozen_string_literal: true

# Cask di Lume per il tap GGuidotz/homebrew-tap. Version e sha256 li aggiorna release.sh: non modificarli a mano.
cask "lume" do
  version "0.1.0"
  sha256 "6c25fb87a7b824fddbad22a6fdd2dfdf1bd6c262ed5c5cab412e0e6bfcd78c74"

  url "https://github.com/GGuidotz/lume/releases/download/v#{version}/Lume-#{version}.dmg"
  name "Lume"
  desc "Set the keyboard backlight by sliding a finger along the bottom of the trackpad"
  homepage "https://github.com/GGuidotz/lume"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on macos: :sonoma

  app "Lume.app"

  postflight_steps do
    # L'app non è notarizzata (niente account Apple Developer): togliere la quarantena evita "Apri comunque".
    run "/usr/bin/xattr",
        args:           ["-dr", "com.apple.quarantine", "{{appdir}}/Lume.app"],
        writable_paths: ["{{appdir}}/Lume.app"],
        must_succeed:   false
  end

  uninstall quit: "local.lume.app"

  zap trash: "~/Library/Preferences/local.lume.app.plist"
end
