# Homebrew Tap for PopGun Demo Games

Official macOS Homebrew Cask tap for PopGun multiplayer demo games.

## Install

```bash
brew tap open-makers/popgun-games
brew trust open-makers/popgun-games
brew install --cask open-makers/popgun-games/popgun-arena          # Space Arena (Godot)
brew install --cask open-makers/popgun-games/galleon-blacktide     # Galleon Blacktide (Godot)
brew install --cask open-makers/popgun-games/new-nassau            # New Nassau (Godot)
brew install --cask open-makers/popgun-games/popgun-arena-unity    # Space Arena (Unity)
brew install --cask open-makers/popgun-games/popgun-arena-unreal   # Space Arena (Unreal Engine 5)
brew install --cask open-makers/popgun-games/rift-of-runes         # Rift of Runes (Unreal Engine 5)
```

## Automatic Updates

Casks are updated automatically every 30 minutes by `.github/workflows/bump.yml` (or on demand via `gh workflow run bump.yml -R Open-Makers/homebrew-popgun-games`). Each bump cross-checks the release's `SHA256SUMS.txt` against GitHub's asset digest, verifies semver monotonicity, and validates with `ruby -c` and `brew style`.

## Game Repositories

- [Open-Makers/popgun-space-arena-godot](https://github.com/Open-Makers/popgun-space-arena-godot)
- [Open-Makers/popgun-galleon-blacktide](https://github.com/Open-Makers/popgun-galleon-blacktide)
- [Open-Makers/popgun-new-nassau](https://github.com/Open-Makers/popgun-new-nassau)
- [Open-Makers/popgun-space-arena-unity](https://github.com/Open-Makers/popgun-space-arena-unity)
- [Open-Makers/popgun-space-arena-unreal](https://github.com/Open-Makers/popgun-space-arena-unreal)
- [Open-Makers/popgun-rift-of-runes](https://github.com/Open-Makers/popgun-rift-of-runes)
