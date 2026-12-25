# Pencereli modun ince ayarları: SAHTE=1 testler/oturum.sh <lobby> <dene> <çıktı> testler/ayar.sh
D="$XDG_STATE_HOME/lobby/durum.json"; a() { jq -r ".kart | $1" "$D"; }
pencere "Birinci"; sleep .7
"$LOBBY" >"$C/lobby.log" 2>&1 & sleep 1.8
lobby ac; sleep .5; tus f11; sleep .4; fare 1316 306 :60 sol :500
fare 700 600 :40 bas :40 600 500 :40 460 420 :40 birak :600; esit "sürükleyince taşınır" "880 700 0.264 0.213" "$(a '"\(.g) \(.y) \(.kx*1000|round/1000) \(.ky*1000|round/1000)"')"
fare 1160 788 :40 bas :40 1200 820 :40 1260 868 :40 birak :600; esit "köşeden büyür, yeri oynamaz" "980 780 280 88" "$(a '"\(.g) \(.y) \(12+.kx*(1920-24-.g)|round) \(12+.ky*(1080-24-.y)|round)"')"
fare 280 88 :40 bas :40 700 500 :40 1200 800 :40 birak :600; esit "en küçük boyda durur, karşı köşe sabit kalır" "480 360 1260 868" "$(a '"\(.g) \(.y) \(12+.kx*(1920-24-.g)+.g|round) \(12+.ky*(1080-24-.y)+.y|round)"')"
cek kucuk; tus esc; sleep .3; tus esc; sleep .4; lobby ac; sleep .5; tus ctrl+, ; sleep .5; cek yeniden
fare 1455 676 :50 sol :600; esit "renk seçilir" "#24153f" "$(a .renk)"
fare 1383 826 :50 sol :600; esit "varsayılana döner" "{}" "$(jq -c .kart "$D")"
tus esc; sleep .3; tus sag enter; sleep .3; esit "ayar kapanınca klavye aramaya döner" kstart "$(son | sed 's/.*-- //' | cut -d' ' -f1)"
esit "günlükte hata yok" "" "$(grep -E 'TypeError|ReferenceError|undefined|Unable|Binding loop' "$C/lobby.log" | head -5)"
