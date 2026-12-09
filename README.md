<p align="center"><img src="design/icon/logo@2x.png" width="160" alt="CleanerSharing icon"></p>

# CleanerSharing

**Share one zone of a very wide screen in a meeting, at a readable size.**
A small menu bar app for macOS 26+. Mark a zone of the desktop; CleanerSharing mirrors it into a window that you
share in Microsoft Teams.

**[⬇ Download CleanerSharing for macOS](https://github.com/crusell/cleanersharing/releases/latest/download/CleanerSharing.dmg)** · notarized, universal, macOS 26+ · [Website](https://cleanerapps.dev/sharing/)

☕ [Buy me a coffee](https://buymeacoffee.com/crusell)

## Why

On a very wide screen (for example 49", 5120×1440), sharing the whole screen makes text tiny for everyone else,
and sharing a window shows only one app. CleanerSharing gives you a third choice: a part of the desktop, with
whatever windows you put in it.

## How to use it with Teams

1. Download the DMG, drag CleanerSharing to Applications and open it. The welcome guide helps you grant access the first time. Choose **Start**, and an outline
   marks the zone. The menu is under the dashed-rectangle icon in the menu bar.
2. Move the zone by dragging its outline. Resize it by dragging a corner.
3. In Teams, choose **Share › Window** and pick the window named **CleanerSharing**.
4. Work inside the zone. Viewers see what is inside it, including the mouse pointer.
5. Choose **Stop** in the menu bar menu when you are done.

The window you share is a mirror of the zone. It can stay behind your other windows, so you never need to look at it.

## Features

- **Zone on the desktop.** Move it by its outline, resize it by its corners. Clicks inside the zone go to
  the apps underneath.
- **Aspect Ratio** menu: Free, 16:9, 16:10 or 4:3.
- **Draw Zone…** to drag out a zone of your own. Esc cancels.
- **CleanerSnap Zones** menu, shown while [CleanerSnap](https://github.com/crusell/cleanersnap) is running: make the
  zone a half, third, two thirds or quarter of the display, exactly where CleanerSnap puts windows. Sizes you set
  for halves and thirds in CleanerSnap are used here too.
- **Zone color** in Settings. Aura purple by default.
- **Fit to Zone.** Drag another app's window into the zone and a *Fit to Zone* button appears on it. Click it and
  the window fills the zone. It is off until you
  allow Accessibility access, from the welcome guide or **Enable Fit to Zone…** in the menu.
- **Viewers see only your content.** The outline, the buttons and the mirror window itself are never part of the
  shared picture.
- **Native and small.** Swift, AppKit, SwiftUI and ScreenCaptureKit. The only dependency is
  [Sparkle](https://sparkle-project.org), for updates.

## Permissions and privacy

| Permission | Needed for | When |
|---|---|---|
| Screen & System Audio Recording | Capturing the zone | From the welcome guide. macOS applies it after the app relaunches. |
| Accessibility | *Fit to Zone*, which moves and resizes other apps' windows | Only if you turn that feature on. |

The captured picture goes only to the mirror window on your own screen. It is never saved, and no audio
is recorded. What leaves your Mac is whatever your meeting app shares.

The only network connection is Sparkle's update check against GitHub Releases. Updates are verified with an EdDSA
signature, and automatic checks can be turned off in Settings.

The app is not sandboxed.

## Limitations

- Tested in Microsoft Teams only. Other meeting apps that can share a window should work, but are untested.
- Don't minimise the mirror window. Leave it behind other windows instead.
- Behaviour with the mirror on another Space is untested.
- The zone and its aspect ratio are not remembered after you quit.

## Build

Requirements: macOS 26, Swift 6.2 (Xcode 26) and a code-signing identity in your keychain.

```bash
git clone https://github.com/crusell/cleanersharing.git && cd cleanersharing
```

```bash
./scripts/bundle.sh && open build/CleanerSharing.app
```

| Command | Does |
|---|---|
| `./scripts/bundle.sh` | Builds a release and signs it into `build/CleanerSharing.app` |
| `./scripts/release.sh` | Builds a notarized release, see [Releasing](docs/RELEASING.md) |
| `swift test` | Runs the unit tests |
| `swift design/icon/render.swift` | Redraws the icon and logo |

The script signs with the identity `Apple Development`. Set `CODESIGN_IDENTITY` to use another one. A real identity
is needed because macOS forgets the Screen Recording permission of an ad-hoc signed app on every rebuild.

## Siblings

- [CleanerShot](https://github.com/crusell/cleanershot): screenshots and screen recording.
- [CleanerEdit](https://github.com/crusell/cleaneredit): a text and Markdown editor.

## License

[MIT](LICENSE) © 2026 Cristoffer Crusell
