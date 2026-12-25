pragma Singleton
import QtQuick
import lobby

// Çekirdekten gelen veri ve raflara dönüşümü.
QtObject {
    id: kok
    property var uygulamalar: []
    property var oyunlar: []
    property var sonlar: []
    property var sik: []
    property var gizli: []
    property string duvar: ""
    property bool pencereli: false
    property var kart: ({})
    property var kisi: ({ ad: "", resim: "" })
    // Kapatan üçü Plasma'nın onay ekranını açar, yanlış tıklama bilgisayarı kapatmaz.
    readonly property var sistemler: [
        ["ayarlar", "configure", "Sistem Ayarları", "Bilgisayarın ayarları"], ["kilitle", "system-lock-screen", "Kilitle", "Programların açık kalır"],
        ["uyut", "system-suspend", "Uyut", "Uyandırınca kaldığın yerden sürer"], ["cikis", "system-log-out", "Oturumu kapat", "Önce sorar"],
        ["yeniden", "system-reboot", "Yeniden başlat", "Önce sorar"], ["kapat", "system-shutdown", "Kapat", "Önce sorar"]
    ].map(x => ({ t: "sistem", kimlik: x[0], simge: x[1], ad: x[2], meta: x[3], kapak: "", genis: "" }))
    property var kucukler: ({})
    signal ac(string jeton)
    signal kucukGeldi(string kimlik, string resim)
    signal degisti

    readonly property var _cesit: ({ resim: "Resim", video: "Video", ses: "Ses", belge: "Belge", kod: "Kod", arsiv: "Arşiv", klasor: "Klasör", proje: "Proje", diger: "Dosya" })
    readonly property var _simge: ({ resim: "image-x-generic", video: "video-x-generic", ses: "audio-x-generic", belge: "x-office-document", kod: "text-x-script", arsiv: "application-zip", klasor: "folder", proje: "folder-git", diger: "unknown" })

    function cagir(i) { return JSON.parse(Arka.cagir(JSON.stringify(i))) }
    function al(v) { if (!v || v.hata) return; uygulamalar = v.uygulamalar; oyunlar = v.oyunlar; sonlar = v.sonlar; sik = v.sik; gizli = v.gizli; duvar = v.duvar; pencereli = v.pencereli; if (!_kartBekle.running) kart = v.kart ?? {}; kisi = v.kisi; degisti() }
    // Sürüklerken her adımda diske yazılmasın.
    property var _kartBekle: Timer { interval: 400; onTriggered: kok.cagir({ k: "kart", deger: kok.kart }) }
    function kartAyarla(d) { kart = d; _kartBekle.restart() }
    function kartKaydet() { if (_kartBekle.running) { _kartBekle.stop(); cagir({ k: "kart", deger: kart }) } }
    function adres(y) { return y ? "file://" + y.split("/").map(encodeURIComponent).join("/") : "" }

    function zaman(s) {
        if (!s) return ""
        const d = new Date(s * 1000), g = Math.floor((new Date().setHours(24, 0, 0, 0) - d) / 864e5)
        return g <= 0 ? "bugün " + d.toLocaleTimeString(Qt.locale("tr"), "HH:mm") : g === 1 ? "dün" : g < 7 ? g + " gün önce" : g < 31 ? Math.floor(g / 7) + " hafta önce" : g < 365 ? Math.floor(g / 30) + " ay önce" : Math.floor(g / 365) + " yıl önce"
    }
    function sure(dk) { return dk < 60 ? dk + " dakika" : Math.floor(dk / 60) + " saat" }

    function uygulama(u) { return { t: "uygulama", kimlik: u.kimlik, ad: u.ad, meta: u.ayar ? "Sistem ayarı" : u.aciklama || "Uygulama", simge: u.simge, kapak: "", genis: "", son: 0, v: u } }
    function oyun(g) {
        const m = [g.yer]
        if (g.sure > 0) m.push(sure(g.sure) + " oynandı")
        if (g.son > 0) m.push("son: " + zaman(g.son))
        return { t: "oyun", kimlik: g.kimlik, ad: g.ad, meta: m.join(", "), simge: "input-gaming", kapak: adres(g.kapak), genis: adres(g.genis), son: g.son, v: g }
    }
    function dosya(d) {
        const r = adres(d.resim || kucukler[d.kimlik] || "")
        if (!r && (d.cesit === "video" || /\.pdf$/i.test(d.ad))) Qt.callLater(() => cagir({ k: "kucuk", kimlik: d.kimlik }))
        return { t: "dosya", kimlik: d.kimlik, ad: d.ad, meta: _cesit[d.cesit] + ", " + d.yer + " klasöründe" + (d.son ? ", " + zaman(d.son) : ""), simge: _simge[d.cesit], kapak: r, genis: d.cesit === "resim" ? r : "", son: d.son, v: d }
    }
    function pencere(p) { return Object.assign({ meta: p.prog + (p.kucuk ? ", simge durumunda" : ", açık"), kapak: "", genis: "", v: p }, p) }

    function anaRaflar(pencereler) {
        const kullanilan = new Map(uygulamalar.map(u => [u.kimlik, u])), P = pencereler.map(pencere), O = oyunlar.map(oyun), S = sonlar.map(dosya)
        const sikL = sik.map(k => kullanilan.get(k)).filter(Boolean).map(uygulama)
        const l = [
            { ad: "Uygulamalar", l: [{ t: "tumu", kimlik: "tumu", ad: "Tüm uygulamalar", meta: uygulamalar.length - gizli.length + " uygulama, A'dan Z'ye", simgeler: uygulamalar.filter(u => !gizli.includes(u.kimlik)).slice(0, 9).map(u => u.simge), kapak: "", genis: "" }, ...sikL] },
            { ad: "Oyunlar", l: O }, { ad: "Açık pencereler", l: P }, { ad: "Son dosyalar", l: S }
        ]
        return l.filter(r => r.l.length)
    }
    function aramaRaflari(s, pencereler) {
        const y = cagir({ k: "ara", s: s, pencereler: pencereler.map(p => ({ kimlik: p.kimlik, ad: p.ad, prog: p.prog })) })
        const P = new Map(pencereler.map(p => [p.kimlik, p])), l = []
        if (y.hesap) l.push({ t: "hesap", kimlik: y.hesap, ad: y.hesap, meta: s.trim() + " =", kapak: "", genis: "" })
        for (const x of y.sonuclar) l.push(x.t === "uygulama" ? uygulama(x.v) : x.t === "oyun" ? oyun(x.v) : x.t === "sistem" ? sistemler.find(y => y.kimlik === x.v.kimlik) : pencere(P.get(x.v.kimlik)))
        const D = y.dosyalar.map(dosya), web = { t: "web", kimlik: s.trim(), ad: "“" + s.trim() + "” ara", meta: "Tarayıcıda Google araması açılır", simge: "internet-web-browser", kapak: "", genis: "" }
        if (l.length) { l.push(web); return [{ ad: "Sonuçlar", l: l }, ...(D.length ? [{ ad: "Dosyalar", l: D }] : [])] }
        return D.length ? [{ ad: "Dosyalar", l: [...D, web] }] : [{ ad: "Bilgisayarında bulunamadı", l: [web] }]
    }
    function isler(x) {
        const klasor = x.v?.cesit === "klasor" || x.v?.cesit === "proje"
        switch (x.t) {
        case "uygulama": return [["", "Aç"], ...x.v.eylemler.slice(0, 3).map(e => [e.kimlik, e.ad]), ...(x.v.ayar ? [] : [["#gizle", "Listeden gizle"]])]
        case "tumu": return [["", "Hepsini göster"]]
        case "oyun": return [["", x.v.kurulu ? "Oyna" : "Kur"], ["kitaplik", x.v.yer + "’de göster"]]
        case "pencere": return [["", "Pencereye geç"], ["#kapat", "Kapat"]]
        case "dosya": return klasor ? [["", "Aç"], ["konsol", "Konsolda aç"], ...(x.v.cesit === "proje" ? [["kod", "VS Code’da aç"]] : [])] : [["", "Aç"], ["klasor", "Klasörünü aç"]]
        case "hesap": return [["", "Sonucu kopyala"]]
        case "web": return [["", "Ara"]]
        case "sistem": return [["", x.ad]]
        }
        return []
    }
    property var _dinle: Connections {
        target: Arka
        function onOlay(s) {
            const o = JSON.parse(s)
            if (o.o === "ac") kok.ac(o.jeton)
            else if (o.o === "veri") kok.al(kok.cagir({ k: "veri" }))
            else if (o.o === "kucuk") { kok.kucukler[o.kimlik] = o.resim; kok.kucukGeldi(o.kimlik, kok.adres(o.resim)) }
        }
    }
}
