# Pencereli mod ve sistem düğmeleri: SAHTE=1 testler/oturum.sh <lobby> <dene> <çıktı> testler/pencereli.sh
mkdir -p "$XDG_STATE_HOME/lobby"
renk() { magick "$C/$1.png" -format "%[hex:p{$2}]" info: 2>/dev/null | cut -c1-6; }
is() { son | sed 's/.*-- //'; }
pencere "Birinci"; sleep .7
"$LOBBY" >"$C/lobby.log" 2>&1 & sleep 1.8
ac() { lobby ac; sleep .5; }
soru() { echo "busctl --user call org.kde.LogoutPrompt /LogoutPrompt org.kde.LogoutPrompt $1"; }
ac; yaz "yeniden"; sleep .3; tus enter; sleep .3; esit "tam ekranda aranınca çıkar, onay ekranını açar" "$(soru promptReboot)" "$(is)"
ac; tus f11; sleep .5; cek kart; tus esc; sleep .4; ac; cek kart2; esit "F11 pencereli moda geçer, seçim hatırlanır" "$(renk kart 540,700)" "$(renk kart2 540,700)"
esit "ekranın kalanı görünür kalır" 256D85 "$(renk kart2 430,400)"
tus enter; sleep .3; esit "Enter seçileni açar" kstart "$(is | cut -d' ' -f1)"
ac; yaz "cizim"; sleep .3; tus enter; sleep .3; esit "arama" "kstart --application ornek.cizim" "$(is)"
ac; yaz "boya"; sleep .3; tus ctrl+enter; sleep .3; esit "ikinci iş" "cizim --yeni iki kelime" "$(is)"
ac; tus sag sag enter; sleep .3; esit "yeniden açılınca eski arama kalmaz" kstart "$(is | cut -d" " -f1)"
ac; tus tab; sleep .2; tus enter; sleep .3; esit "Tab oyunlara geçer" "kde-open steam://rungameid/10" "$(is)"
ac; yaz "kapat"; sleep .3; tus enter; sleep .3; esit "kapat onay ekranını açar" "$(soru promptShutDown)" "$(is)"
ac; fare 1362 934 :80 sol :300; esit "Kapat düğmesi" "$(soru promptShutDown)" "$(is)"
ac; fare 1266 934 :80 sol :300; esit "Oturumu kapat düğmesi" "$(soru promptLogout)" "$(is)"
ac; fare 1218 934 :80 sol :300; esit "Uyut düğmesi" "systemctl suspend" "$(is)"
ac; fare 1170 934 :80 sol :300; esit "Kilitle düğmesi" "busctl --user call org.freedesktop.ScreenSaver /ScreenSaver org.freedesktop.ScreenSaver Lock" "$(is)"
n=$(wc -l < "$C/baslatilan.txt"); ac; fare 200 300 :60 sol :400; tus enter; sleep .2; cek disari; esit "dışına tıklayınca kapanır" "$n" "$(wc -l < "$C/baslatilan.txt")"
esit "günlükte hata yok" "" "$(grep -E 'TypeError|ReferenceError|undefined|Unable|Binding loop' "$C/lobby.log" | head -5)"
