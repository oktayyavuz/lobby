# oturum.sh içinde, sahte evle çalışır: SAHTE=1 testler/oturum.sh <lobby> <dene> <çıktı> testler/davranis.sh
pencere "Birinci"; sleep .5; pencere "İkinci"; sleep .7
kisayol() { busctl --user call org.kde.kglobalaccel /kglobalaccel org.kde.KGlobalAccel shortcut as 4 "$1" "$2" "" "" 2>&1; }
etkin() { qdbus6 org.kde.KWin /KWin org.kde.KWin.queryWindowInfo >/dev/null 2>&1 & true; }
# Lobby'nin klavyeyi bıraktığını, alttaki pencerenin tuşu almasından anlarız.
"$LOBBY" >"$C/lobby.log" 2>&1 & LP=$!; sleep 1.8
lobby meta-al; esit "Meta Lobby'de" "ai 1 16777250" "$(kisayol io.github.oktayyavuz.lobby ac)"
ara() { tus meta; sleep .35; yaz "$1"; sleep .25; }
tus meta; sleep .5; cek ilk-ekran; tus enter; sleep .4; tus sag; sleep .1; tus asagi enter; sleep .3; esit "ilk sırada uygulamalar, Enter hepsini açar" "kstart --application ornek.isik" "$(son | sed 's/.*-- //')"
ara "cizim"; tus enter; sleep .3; esit "Türkçe harf yazmadan bulur, Enter açar" "kstart --application ornek.cizim" "$(son | sed 's/.*-- //')"
ara "boya"; tus ctrl+enter; sleep .3; esit "anahtar kelime ve ikinci iş" "cizim --yeni iki kelime" "$(son | sed 's/.*-- //')"
ara "yildiz"; tus enter; sleep .3; esit "kurulu oyunu başlatır" "kde-open steam://rungameid/10" "$(son | sed 's/.*-- //')"
ara "eski"; tus enter; sleep .3; esit "kurulu olmayanı kurmaya götürür" "kde-open steam://install/20" "$(son | sed 's/.*-- //')"
ara "sarki"; tus enter; sleep .3; esit "dosyayı açar" "kde-open $HOME/Belgeler/Şarkı listesi.txt" "$(son | sed 's/.*-- //')"
ara "12,5*4"; tus enter; sleep .4; esit "hesap sonucu panoda" "50" "$("$DENE" oku 'text/plain;charset=utf-8')"
tus meta; sleep .35; tus tab; sleep .3; tus sag; sleep .1; tus asagi enter; sleep .3; esit "tüm uygulamalarda oklarla gezer" "kstart --application ornek.isik" "$(son | sed 's/.*-- //')"
n=$(wc -l < "$C/baslatilan.txt"); tus meta; sleep .35; tus esc; sleep .4; tus enter; sleep .2; esit "Esc'ten sonra tuşlar Lobby'ye gitmez" "$n" "$(wc -l < "$C/baslatilan.txt")"
ara "birinci"; tus enter; sleep .5; cek pencere-gecis
lobby ac; sleep .4; cek ac-komutu; lobby ac; sleep .4
kill -0 $LP && esit "ayakta" 1 1
lobby meta-birak; esit "Meta geri verildi" "ai 0" "$(kisayol io.github.oktayyavuz.lobby ac)"
esit "günlükte hata yok" "" "$(grep -E 'Error|error|undefined|Unable|not a|Binding loop' "$C/lobby.log" | head -5)"
