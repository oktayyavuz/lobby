# Test için küçük bir sahte ev: üç uygulama, bir ayar sayfası, iki oyun, birkaç dosya.
export HOME="$G/ev"; mkdir -p "$HOME"/{Belgeler,Projeler/kitap/.git,.local/share/Steam/{steamapps/common/x,appcache/librarycache/10}} "$G/data/applications"
rm -f "$G/data/applications" 2>/dev/null || true; mkdir -p "$G/data/applications"
u() { printf '[Desktop Entry]\nType=Application\nName=%s\nExec=%s\nIcon=%s\n%s\n' "$2" "$3" "$4" "${5:-}" > "$G/data/applications/$1.desktop"; }
u ornek.cizim "Çizim" cizim applications-graphics $'Keywords=resim;boya;\nActions=yeni;\n[Desktop Action yeni]\nName=Yeni sayfa\nExec=cizim --yeni "iki kelime"'
u ornek.isik "Işık" isik weather-clear; u ornek.zeplin "Zeplin" zeplin applications-games
echo x > "$HOME/Belgeler/Şarkı listesi.txt"
o() { printf '"AppState"\n{\n"appid" "%s"\n"name" "%s"\n"StateFlags" "%s"\n"LastPlayed" "%s"\n}\n' "$1" "$2" "$3" "$4" > "$HOME/.local/share/Steam/steamapps/appmanifest_$1.acf"; }
o 10 "Yıldız Yolu" 4 1700000000; o 20 "Eski Kale" 2 1690000000
export XDG_DATA_DIRS="$G/bos:/usr/share/plasma"; rm -rf "$G/data/kactivitymanagerd"
