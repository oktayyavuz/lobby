#!/usr/bin/env bash
# Lobby'yi yalnız bu kullanıcıya kurar. Yönetici yetkisi istemez.
#   ./kur.sh              kur
#   ./kur.sh --otomatik   kur ve oturum açılınca başlat
#   ./kur.sh --meta       Meta tuşunu da Lobby'ye ver (kaldırınca Plasma'nın menüsüne döner)
set -euo pipefail
cd "$(dirname "$(realpath "$0")")"
KIMLIK=io.github.oktayyavuz.lobby
VERI="${XDG_DATA_HOME:-$HOME/.local/share}"; AYAR="${XDG_CONFIG_HOME:-$HOME/.config}"; KOMUT="$HOME/.local/bin"
OTOMATIK=0; META=0
for a in "$@"; do
  case "$a" in
    --otomatik) OTOMATIK=1 ;; --meta) META=1 ;;
    -h|--yardim|--help) sed -n '2,5p' "$0" | cut -c3-; exit 0 ;;
    *) echo "Bilinmeyen seçenek: $a" >&2; exit 2 ;;
  esac
done
eksik=()
[ -x hazir/lobby ] || command -v cargo >/dev/null || eksik+=("cargo (Rust)")
QML="$(qtpaths6 --query QT_INSTALL_QML 2>/dev/null || echo /usr/lib/qt6/qml)"
for m in org/kde/layershell org/kde/kirigami org/kde/taskmanager org/kde/pipewire; do [ -d "$QML/$m" ] || eksik+=("$m"); done
if [ ${#eksik[@]} -gt 0 ]; then
  echo "Kurulamadı, şunlar eksik:" >&2; printf '  - %s\n' "${eksik[@]}" >&2
  echo "Lobby, KDE Plasma 6 (Wayland) için yazıldı: plasma-workspace, layer-shell-qt, kirigami, kpipewire." >&2; exit 1
fi
command -v ffmpeg >/dev/null || echo "Not: ffmpeg yok; videoların küçük resmi çıkmayacak."
command -v pdftoppm >/dev/null || echo "Not: poppler yok; PDF'lerin küçük resmi çıkmayacak."

if [ -x hazir/lobby ]; then IKILI=hazir/lobby; else
  # Derleme proje klasörünün dışında yapılır.
  D="${LOBBY_DERLEME:-}"
  if [ -z "$D" ]; then mkdir -p "${XDG_CACHE_HOME:-$HOME/.cache}"; D="$(mktemp -d "${XDG_CACHE_HOME:-$HOME/.cache}/lobby-derleme.XXXXXX")"; trap 'rm -rf "$D"' EXIT; fi
  echo "Derleniyor, bir iki dakika sürebilir..."
  CARGO_TARGET_DIR="$D" cargo build --release --locked --quiet
  IKILI="$D/release/lobby"
fi

ACIKTI=0; [ -S "${XDG_RUNTIME_DIR:-/yok}/lobby.sock" ] && [ -x "$KOMUT/lobby" ] && { ACIKTI=1; "$KOMUT/lobby" kapat || true; sleep .3; }
mkdir -p "$KOMUT" "$VERI/applications" "$VERI/icons/hicolor/scalable/apps" "$AYAR/systemd/user"
install -m755 "$IKILI" "$KOMUT/lobby"
install -m644 simge/lobby.svg "$VERI/icons/hicolor/scalable/apps/lobby.svg"
# KWin, pencere listesini ve canlı görüntüleri yalnız burada izin isteyen programa verir.
cat > "$VERI/applications/$KIMLIK.desktop" <<D
[Desktop Entry]
Type=Application
Name=Lobby
GenericName=Uygulama başlatıcı
Comment=Uygulamalar, oyunlar, açık pencereler ve son dosyalar tek ekranda
Exec=$KOMUT/lobby ac
Icon=lobby
Terminal=false
Categories=Utility;Qt;KDE;
Keywords=başlat;menü;uygulama;oyun;launcher;
StartupNotify=false
OnlyShowIn=KDE;
X-KDE-Wayland-Interfaces=org_kde_plasma_window_management,zkde_screencast_unstable_v1
D
cat > "$AYAR/systemd/user/lobby.service" <<D
[Unit]
Description=Lobby
PartOf=graphical-session.target
After=graphical-session.target

[Service]
ExecStart=$KOMUT/lobby
Restart=on-failure
RestartSec=1
Slice=session.slice

[Install]
WantedBy=graphical-session.target
D
kbuildsycoca6 >/dev/null 2>&1 || true
dbus-send --session --type=signal /KIconLoader org.kde.KIconLoader.iconChanged int32:0 2>/dev/null || true
systemctl --user daemon-reload 2>/dev/null || true
echo "Lobby kuruldu."
if [ $OTOMATIK = 1 ]; then systemctl --user enable --quiet lobby.service && echo "Oturum açılınca kendiliğinden başlayacak."; fi
if [ $OTOMATIK = 1 ] || [ $ACIKTI = 1 ]; then systemctl --user restart lobby.service; fi
if [ $META = 1 ]; then "$KOMUT/lobby" meta-al && echo "Meta tuşu artık Lobby'yi açıyor. Plasma'nın menüsü Alt+F1'de duruyor."; else echo "Meta tuşuna bağlamak için: $KOMUT/lobby meta-al"; fi
