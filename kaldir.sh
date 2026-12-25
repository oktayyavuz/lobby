#!/usr/bin/env bash
# Lobby'yi kaldırır, Meta tuşunu Plasma'nın menüsüne geri verir. Gizlediklerini ve kullanım sayaçlarını da silmek için: ./kaldir.sh --hepsi
set -euo pipefail
KIMLIK=io.github.oktayyavuz.lobby
VERI="${XDG_DATA_HOME:-$HOME/.local/share}"; AYAR="${XDG_CONFIG_HOME:-$HOME/.config}"; DURUM="${XDG_STATE_HOME:-$HOME/.local/state}/lobby"; KOMUT="$HOME/.local/bin"
case "${1:-}" in ""|--hepsi) ;; *) echo "Bilinmeyen seçenek: $1" >&2; exit 2 ;; esac
systemctl --user disable --now --quiet lobby.service 2>/dev/null || true
if [ -x "$KOMUT/lobby" ]; then "$KOMUT/lobby" kapat || true; "$KOMUT/lobby" meta-birak || echo "Meta tuşu geri verilemedi; Sistem Ayarları > Kısayollar'dan seçebilirsin." >&2; fi
rm -f "$KOMUT/lobby" "$VERI/applications/$KIMLIK.desktop" "$VERI/icons/hicolor/scalable/apps/lobby.svg" "$AYAR/systemd/user/lobby.service"
systemctl --user daemon-reload 2>/dev/null || true
rm -rf "${XDG_CACHE_HOME:-$HOME/.cache}/lobby"
[ "${1:-}" != "--hepsi" ] || rm -rf "$DURUM"
kbuildsycoca6 >/dev/null 2>&1 || true
echo "Lobby kaldırıldı."
[ ! -d "$DURUM" ] || echo "Gizlediklerin ve sayaçlar duruyor: $DURUM   Silmek için: ./kaldir.sh --hepsi"
