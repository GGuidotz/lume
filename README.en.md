# Lume

[Italiano](README.md)

Your Mac's keyboard backlight, set with one finger on the bottom edge of the trackpad. Nothing else.

Rest a finger on the bottom strip of the trackpad and slide: the finger's position is the brightness. In the left
corner the keyboard is off, in the right corner it's at full. While you adjust, the pointer stays put; if your finger
starts higher up, or you use two fingers, the trackpad works as usual.

A menu bar icon shows the current brightness and lets you pause Lume or open it at login. No permissions to grant,
no windows, about 0.3% CPU.

## Install

Needs a Mac with a backlit keyboard and macOS 14 or later.

```bash
brew trust gguidotz/tap
brew install --cask gguidotz/tap/lume
```

Or from source:

```bash
git clone https://github.com/GGuidotz/lume.git && cd lume && ./build.sh --install
```

Update: `brew update && brew upgrade --cask lume`.

## How it works

Lume reads fingers on the trackpad with MultitouchSupport and sets the light with CoreBrightness, two private macOS
frameworks: there is no public API for this, so a macOS update could break it. The app isn't notarized by Apple: the
cask removes the quarantine flag on install.

## License

MIT
