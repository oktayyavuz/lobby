# Lobby

A launcher, full screen or windowed, for KDE Plasma 6 on Wayland. Press Meta and you get your apps, games, open windows and recent files on one screen, with the artwork of whatever is selected filling the background.

[Türkçe](README.tr.md)

## What it does

- **First screen:** the apps you open most, then games, open windows (live previews) and recent files.
- **All apps:** press Tab and every installed app fits on one screen, A to Z. Start typing and the matches stay lit. Apps you never use can be hidden from the list.
- **Games:** reads your Steam and Heroic libraries from disk, with covers, play time and last played date. Games that are not installed open the install page.
- **Search:** just type. Apps, their actions, System Settings pages, games, windows and file names in your home folder. Turkish letters are optional: `sarki` finds `Şarkı`.
- **Windowed mode:** F11 switches between full screen and a small card above the dock, and your choice is remembered.
- **Fine tuning:** the pencil button or Ctrl+comma in windowed mode. Drag the card to move it, pull an edge to resize it; columns, icon and text size, transparency, corners, colour and which parts are shown are set in the panel next to it.
- **Three views:** the windowed card can be a grid, a list or the showcase from full screen. In the showcase Tab opens all apps and Tab again goes back.
- **System buttons:** settings, lock, sleep, log out, restart, shut down. The last three open Plasma's confirmation screen first.
- **Calculator:** `12,5*4` shows the result, Enter copies it.

Nothing goes online unless you pick the web search result yourself.

## Keys

| Key | |
|---|---|
| Meta | open or close |
| F11 | full screen or windowed |
| Arrows, mouse wheel | move |
| Enter | open |
| Ctrl+Enter | second button (new window, open folder, close window…) |
| Tab | all apps |
| Esc | clear the search, then close |

## Install

You need Plasma 6 on Wayland and Rust. On Arch or CachyOS:

```bash
sudo pacman -S --needed rust plasma-workspace layer-shell-qt kirigami kpipewire ffmpeg poppler
```

```bash
./kur.sh --otomatik --meta
```

It installs for your user only and never asks for root. `--otomatik` starts it at login, `--meta` moves the Meta key from the Plasma menu to Lobby. The Plasma menu stays on Alt+F1. The interface is in Turkish.

`./kaldir.sh` removes it and gives the Meta key back.

## How it is built

One Rust binary that hosts a QML interface through cxx-qt. The logic lives in `cekirdek/` and has no Qt in it. It is a real binary rather than a script under `qml6` because KWin decides per executable who may see the window list and live previews.

## Tests

```bash
cargo test -p lobby-cekirdek
```

`testler/oturum.sh` starts an invisible KWin session with a small fake home folder, presses real keys and checks what gets launched. It needs the `dene` helper from [Stash](https://github.com/oktayyavuz/stash).

## License

[GPL-3.0](LICENSE)
