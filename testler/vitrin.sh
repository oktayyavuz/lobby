# Pencereli kartta vitrin: SAHTE=1 testler/oturum.sh <lobby> <dene> <çıktı> testler/vitrin.sh
D="$XDG_STATE_HOME/lobby/durum.json"; mkdir -p "$(dirname "$D")"
pencere "Birinci"; sleep .6
printf '{"pencereli":true,"kart":{"gorunum":"vitrin"}}' > "$D"
"$LOBBY" >"$C/lobby.log" 2>&1 & sleep 1.8
lobby ac; sleep .7; cek vitrin
is() { son | sed 's/.*-- //'; }
yaz "boya"; sleep .3; tus ctrl+enter; sleep .3; esit "arama ve ikinci iş" "cizim --yeni iki kelime" "$(is)"
lobby ac; sleep .5; tus asagi enter; sleep .3; esit "aşağı ok oyun rafına iner, Enter oynatır" "kde-open steam://rungameid/10" "$(is)"
lobby ac; sleep .5; tus sag enter; sleep .3; esit "sağ ok ilk uygulamaya geçer" kstart "$(is | cut -d' ' -f1)"
n=$(wc -l < "$C/baslatilan.txt")
lobby ac; sleep .5; tus enter; sleep .4; esit "Tümü kutusu program açmaz, ızgarayı açar" "$n" "$(wc -l < "$C/baslatilan.txt")"
tus esc; sleep .3; tus asagi enter; sleep .3; esit "Esc ızgaradan vitrine döner" "kde-open steam://rungameid/10" "$(is)"
lobby ac; sleep .5; tus tab; sleep .3; tus sag enter; sleep .3; esit "Tab ızgarayı açar" kstart "$(is | cut -d' ' -f1)"
lobby ac; sleep .5; tus ctrl+, ; sleep .4; cek ayar; tus esc; sleep .3; tus esc; sleep .3
esit "günlükte hata yok" "" "$(grep -E 'TypeError|ReferenceError|undefined|Unable|Binding loop|negative' "$C/lobby.log" | head -5)"
