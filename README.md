# Nudge

Fork of [mikusnuz/nudge](https://github.com/mikusnuz/nudge), with modifications for my ultrawide monitor and personal preferences.

## Keyboard Shortcuts

| Window Target | Hotkey Prefix |
|--------|----------|
| Currently focused | ⌃⌥ |
| All windows (including hidden ones) | ⌃⌥⌘ |
| Currently focused follows suffix, all other windows (including hidden ones) follow opposite suffix | ⌃⌘ |

| Action | Hotkey Suffix |
|--------|----------|
| Left Half | ← |
| Right Half | → |
| Top Half | ↑ |
| Bottom Half | ↓ |
| Top Left | U |
| Top Right | I |
| Bottom Left | J |
| Bottom Right | K |
| Left Third | , |
| Center Third | / |
| Right Third | . |
| Left Two Thirds | [ |
| Center Two Thirds | \ |
| Right Two Thirds | ] |
| Maximize | ↩ |
| Center | O |
| Next Display | = |
| Previous Display | - |

## Installation

```bash
git clone git@github.com:Petersoj/nudge.git
cd nudge
brew install xcodegen
xcodegen generate
open Nudge.xcodeproj
```

On first launch, grant Nudge **Accessibility** permissions when prompted in System Settings → Privacy & Security → Accessibility.

### Development

Press **⌘R** to build and run for development.

### Production

Xcode → Product → Archive → Distribute App → Custom → Copy App
