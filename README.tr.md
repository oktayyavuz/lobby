# Lobby

KDE Plasma 6 (Wayland) için tam ekran ya da pencereli başlatıcı. Meta tuşuna basınca açık pencerelerin, uygulamaların, oyunların ve son dosyaların tek ekrana gelir; seçtiğinin görseli arka planı kaplar.

[English](README.md)

## Neler yapıyor

- **İlk ekran:** en çok açtığın uygulamalar, altında oyunlar, açık pencereler (canlı görüntüyle) ve son dosyalar.
- **Tüm uygulamalar:** Tab'a basınca kurulu her şey A'dan Z'ye tek ekranda. Yazmaya başlayınca eşleşenler yanık kalır. Kullanmadıklarını listeden gizleyebilirsin.
- **Oyunlar:** Steam ve Heroic kitaplıklarını diskten okur; kapak, oynama süresi ve son oynama tarihi görünür. Kurulu olmayanı seçince kurulum sayfası açılır.
- **Arama:** doğrudan yaz. Uygulamalar ve kısayolları, Sistem Ayarları sayfaları, oyunlar, pencereler ve ev klasöründeki dosya adları. Türkçe harf şart değil: `sarki` yazınca `Şarkı` bulunur.
- **Pencereli mod:** F11 tam ekranla dock'un üstünde duran küçük kart arasında geçer, seçimin hatırlanır.
- **İnce ayar:** pencereli modda kalem düğmesi ya da Ctrl+virgül. Kartı sürükleyip taşı, kenarından boyutlandır; sütun, simge ve yazı boyu, saydamlık, köşe, renk ve hangi bölümlerin görüneceği yanındaki panelden ayarlanır.
- **Üç görünüm:** pencereli kart ızgara, liste ya da vitrin olabilir. Vitrin tam ekrandakinin aynısıdır; Tab bütün uygulamaları açar, yine Tab vitrine döner.
- **Sistem düğmeleri:** ayarlar, kilitle, uyut, oturumu kapat, yeniden başlat, kapat. Son üçü önce Plasma'nın onay ekranını açar.
- **Hesap makinesi:** `12,5*4` yazınca sonucu gösterir, Enter kopyalar.

Web araması sonucunu kendin seçmedikçe hiçbir şey internete çıkmaz.

## Tuşlar

| Tuş | |
|---|---|
| Meta | aç ya da kapat |
| F11 | tam ekran ya da pencereli |
| Oklar, fare tekerleği | gez |
| Enter | aç |
| Ctrl+Enter | ikinci düğme (yeni pencere, klasörünü aç, pencereyi kapat…) |
| Tab | tüm uygulamalar |
| Esc | önce aramayı siler, sonra kapatır |

## Kurulum

Wayland'da Plasma 6 ve Rust gerekir. Arch ya da CachyOS'ta:

```bash
sudo pacman -S --needed rust plasma-workspace layer-shell-qt kirigami kpipewire ffmpeg poppler
```

```bash
./kur.sh --otomatik --meta
```

Yalnız senin kullanıcına kurulur, yönetici yetkisi istemez. `--otomatik` oturum açılınca başlatır, `--meta` Meta tuşunu Plasma'nın menüsünden Lobby'ye geçirir. Plasma'nın menüsü Alt+F1'de kalır.

`./kaldir.sh` kaldırır ve Meta tuşunu geri verir.

## Nasıl yapıldı

cxx-qt ile QML arayüzü barındıran tek bir Rust programı. Mantık `cekirdek/` içinde ve Qt'ye bağlı değil. KWin, pencere listesini ve canlı görüntüleri kimin görebileceğine programa göre karar verdiği için `qml6` ile çalışan bir betik değil, gerçek bir program.

## Testler

```bash
cargo test -p lobby-cekirdek
```

`testler/oturum.sh` sahte bir ev klasörüyle görünmez bir KWin oturumu açar, gerçek tuşlara basar ve neyin başlatıldığına bakar. [Stash](https://github.com/oktayyavuz/stash)'teki `dene` yardımcısını kullanır.

## Lisans

[GPL-3.0](LICENSE)
