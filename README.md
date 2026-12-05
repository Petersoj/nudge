# Nudge

Fork of [mikusnuz/nudge](https://github.com/mikusnuz/nudge), with modifications for my ultrawide monitor and personal preferences.

## Keyboard Shortcuts

Add the **⌘** key to any of the below shortcuts to apply the action to all windows, including hidden ones.

| Action | Shortcut |
|--------|----------|
| Left Half | ⌃⌥← |
| Right Half | ⌃⌥→ |
| Top Half | ⌃⌥↑ |
| Bottom Half | ⌃⌥↓ |
| Top Left | ⌃⌥U |
| Top Right | ⌃⌥I |
| Bottom Left | ⌃⌥J |
| Bottom Right | ⌃⌥K |
| Left Third | ⌃⌥, |
| Center Third | ⌃⌥/ |
| Right Third | ⌃⌥. |
| Left Two Thirds | ⌃⌥[ |
| Center Two Thirds | ⌃⌥\ |
| Right Two Thirds | ⌃⌥] |
| Maximize | ⌃⌥↩ |
| Center | ⌃⌥C |
| Restore | ⌃⌥⌫ |
| Next Display | ⇧⌃⌥→ |
| Previous Display | ⇧⌃⌥← |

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
