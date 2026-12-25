# Lobby

A full-screen launcher for KDE Plasma 6 on Wayland. Press Meta and you get your open windows, apps, games and recent files on one screen, with the artwork of whatever is selected filling the background.

[Türkçe](README.tr.md)

## What it does

- **Pick up where you left off:** open windows (live previews), installed games and recent files, sorted by when you last used them.
- **All apps:** press Tab and every installed app fits on one screen, A to Z. Start typing and the matches stay lit. Apps you never use can be hidden from the list.
- **Games:** reads your Steam and Heroic libraries from disk, with covers, play time and last played date. Games that are not installed open the install page.
- **Search:** just type. Apps, their actions, System Settings pages, games, windows and file names in your home folder. Turkish letters are optional: `sarki` finds `Şarkı`.
- **Calculator:** `12,5*4` shows the result, Enter copies it.

Nothing goes online unless you pick the web search result yourself.

## Keys

| Key | |
|---|---|
| Meta | open or close |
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

One Rust binary that hosts a QML interface through cxx-qt. The logic lives in `cekirdek/` and has no Qt in it. KWin only hands out the window list and live previews to an executable whose desktop file asks for them, which is why this is a real binary and not a script running under `qml6`.

## Tests

```bash
cargo test -p lobby-cekirdek
```

`testler/oturum.sh` starts an invisible KWin session with a small fake home folder, presses real keys and checks what gets launched. It needs the `dene` helper from [Stash](https://github.com/oktayyavuz/stash).

## License

MIT
