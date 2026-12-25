import QtQuick
import QtQuick.Effects
import org.kde.kirigami as Kirigami

/* Pencereli mod: dock'un üstünde açılan kart. Ekranın kalanı görünür kalır, dışına tıklayınca kapanır. */
Item {
    id: kok
    property real olcek: 1
    readonly property real o: Math.max(.85, olcek)
    // ---- ince ayar ----
    readonly property var varsayilan: ({ g: 880, y: 700, kx: .5, ky: null, simge: 52, sutun: 7, yazi: 100, saydam: 2, kose: 20, renk: "#10151f", gorunum: "izgara", adlar: true, sik: true, sekmeler: true, alt: true })
    readonly property var ayar: Object.assign({}, varsayilan, Depo.kart)
    readonly property real t: o * ayar.yazi / 100
    property bool duzen: false
    readonly property real bosluk: 12
    function ayarla(d) { Depo.kartAyarla(Object.assign({}, ayar, d)) }
    function sifirla() { Depo.kartAyarla({}) }
    function duzenle() { menu.oge = null; duzen = true; forceActiveFocus() }
    function bitir() { if (!duzen) return; duzen = false; Depo.kartKaydet(); duzenBitti() }
    signal duzenBitti
    Keys.onPressed: e => { e.accepted = true; if (e.key === Qt.Key_Escape || e.key === Qt.Key_Return || e.key === Qt.Key_Enter) bitir() }
    /** Kartın köşesi ve boyu, ekranın boş payına oranlanarak saklanır: ekran değişince de yerinde durur. */
    function yerlestir(x, y, w, h) {
        const X = width - w - 2 * bosluk, Y = height - h - 2 * bosluk, p = (v, T) => T > 0 ? Math.max(0, Math.min(1, (v - bosluk) / T)) : 0
        const orta = Math.abs(x + w / 2 - width / 2) < 12
        ayarla({ g: w / o, y: h / o, kx: orta ? .5 : p(x, X), ky: p(y, Y) })
    }
    // Arama yazısı çalıştığı anda okunur; yoksa açılışta eski arama geri gelir.
    function tazele() { kur(sorgu, true) }
    onAyarChanged: Qt.callLater(tazele)

    property var pencereler: []
    property string sorgu: ""
    property int sekme: 0
    readonly property var sekmeler: ["Uygulamalar", "Oyunlar", "Açık pencereler", "Son dosyalar"]
    property var ogeler: []
    property int sik: 0                 // başta duran "sık açtıkların" sayısı
    property int i: 0
    property bool acik: false
    property string anahtar: ""
    readonly property bool izgara: sorgu === "" && sekme === 0 && ayar.gorunum !== "liste" && !vitrinde
    // Vitrinde "Tüm uygulamalar" açılınca kart geçici olarak ızgaraya döner.
    property bool hepsi: false
    readonly property bool vitrinli: ayar.gorunum === "vitrin"
    readonly property bool vitrinde: vitrinli && !hepsi
    readonly property bool sekmeli: ayar.sekmeler && !vitrinli
    readonly property int sutun: Math.max(1, Math.min(ayar.sutun, Math.floor((panel.width - 40 * o) / ((ayar.simge + 12) * o))))
    readonly property var secili: vitrinde ? vit.secili : ogeler[i] ?? null
    readonly property bool menuAcik: menu.oge !== null
    readonly property rect arama: Qt.rect(panel.x + 66 * o, panel.y, panel.width - (vitrinli ? 236 : 190) * o, 76 * o)
    signal calistir(var oge, string is)
    signal kapat
    signal kipDegis

    function kur(s, koru) {
        const eski = secili?.kimlik, yeni = s.trim()
        sorgu = yeni; menu.oge = null; if (!sekmeli) sekme = 0
        if (vitrinde) {
            const R = yeni ? Depo.aramaRaflari(s, pencereler) : Depo.anaRaflar(pencereler)
            const a = "vitrin|" + yeni + "|" + R.map(r => r.ad + r.l.map(x => x.kimlik + x.ad + x.kapak + x.meta).join("|")).join("|")
            if (a !== anahtar || !koru) { anahtar = a; vit.kur(R, koru) }
            return
        }
        let l, n = 0
        if (yeni) { l = [].concat(...Depo.aramaRaflari(s, pencereler).map(r => r.l)); l = [...l.filter(x => x.t !== "web"), ...l.filter(x => x.t === "web")] }
        else if (sekme === 0) {
            const g = Depo.uygulamalar.filter(u => !Depo.gizli.includes(u.kimlik)), h = new Map(g.map(u => [u.kimlik, u]))
            const S = Depo.sik.map(k => h.get(k)).filter(Boolean).slice(0, ayar.sik ? sutun : 0); n = S.length; l = [...S, ...g].map(Depo.uygulama)
        }
        else l = sekme === 1 ? Depo.oyunlar.map(Depo.oyun) : sekme === 2 ? pencereler.map(Depo.pencere) : Depo.sonlar.map(Depo.dosya)
        // Aynı liste yeniden çizilmesin; açılış böylece beklemez.
        const a = sekme + "|" + ayar.gorunum + "|" + yeni + "|" + n + "|" + l.map(x => x.kimlik + x.ad + x.kapak + x.meta).join("|")
        if (a !== anahtar) { anahtar = a; sik = n; ogeler = l }
        i = koru && eski ? Math.max(0, ogeler.findIndex(x => x.kimlik === eski)) : 0
        if (!koru) { kaydir.contentY = 0; dizi.positionViewAtBeginning() }
    }
    function bosalt() { if (vitrinli) { anahtar = ""; vit.kur([]) } }
    function hepsineGec(h) { hepsi = h; anahtar = ""; kur(sorgu, false) }
    function sekmeSec(n) { sekme = (n + sekmeler.length) % sekmeler.length; kur("", false) }
    function sec(n) { if (ogeler.length) i = Math.max(0, Math.min(ogeler.length - 1, n)) }
    function gez(dx, dy) {
        menu.oge = null
        if (vitrinde) return dx ? vit.yana(dx) : vit.dikey(dy)
        if (!izgara) return sec(i + dy)
        if (dx) return sec(i + dx)
        const s = sutun, n = sik
        if (dy > 0) sec(i < n ? n + i : i + s)
        else if (i >= n + s) i -= s
        else if (i >= n && n) i = Math.min(n - 1, i - n)
    }
    function menuAc(x, oge, p) { if (!Depo.isler(oge).length) return; i = x; menu.x = Math.min(p.x, width - menu.width - 8); menu.oge = oge; menu.y = Math.min(p.y, height - menu.height - 8) }
    function menuKapat() { menu.oge = null }
    onIChanged: {
        if (!izgara) return
        const y = i < sik ? 0 : tumBas.y + tumBas.height + Math.floor((i - sik) / sutun) * hucre.height
        if (i < sutun) kaydir.contentY = 0
        else if (y < kaydir.contentY) kaydir.contentY = y
        else if (y + hucre.height > kaydir.contentY + kaydir.height) kaydir.contentY = y + hucre.height - kaydir.height
    }
    readonly property size hucre: Qt.size(Math.floor((panel.width - 40 * o) / sutun), (22 + ayar.simge) * o + (ayar.adlar ? 6 * o + 36 * t : 0))

    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: kok.duzen ? kok.bitir() : kok.menuAcik ? kok.menuKapat() : kok.kapat() }

    RectangularShadow { anchors.fill: panel; radius: panel.radius; blur: 46; offset.y: 14; color: "#8c000000"; visible: kok.ayar.saydam < 12 }
    Rectangle {
        id: panel
        width: Math.round(Math.min(kok.ayar.g * kok.o, parent.width - 2 * kok.bosluk)); height: Math.round(Math.min(kok.ayar.y * kok.o, parent.height - 2 * kok.bosluk))
        x: Math.round(kok.bosluk + kok.ayar.kx * (parent.width - width - 2 * kok.bosluk))
        // Yer seçilmediyse dock'un üstünde durur.
        y: Math.round(kok.ayar.ky === null ? Math.max(kok.bosluk, parent.height - height - 112) : kok.bosluk + kok.ayar.ky * (parent.height - height - 2 * kok.bosluk))
        radius: kok.ayar.kose * kok.o; color: kok.vitrinde ? "transparent" : Qt.alpha(kok.ayar.renk, 1 - kok.ayar.saydam / 100); border { width: 1; color: "#2effffff" }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: kok.menuKapat() }

        // ---- vitrin: tam ekrandakinin aynısı, kartın köşelerine göre kesilir ----
        Rectangle { id: vitMaske; anchors.fill: parent; radius: panel.radius; visible: false; layer.enabled: kok.vitrinde }
        Item {
            anchors.fill: parent; visible: kok.vitrinde
            layer.enabled: kok.vitrinde
            layer.effect: MultiEffect { maskEnabled: true; maskSource: vitMaske; maskThresholdMin: .5; maskSpreadAtMin: 1 }
            Vitrin {
                id: vit
                readonly property real bos: height - ustPay - altPay
                anchors.fill: parent
                ustPay: 76 * kok.o; altPay: alt.height
                o: Math.max(.45, Math.min(1, bos / 790, width / 1150))
                ro: Math.max(.2, Math.min(o * kok.ayar.simge / 52, bos / 372))
                t: Math.max(.62, o) * kok.ayar.yazi / 100
                kenar: 30 * kok.o
                zeminSaydam: kok.ayar.saydam / 100
                enCokDugme: Math.max(1, Math.floor((width - 2 * kenar) / (250 * t)))
                acik: kok.acik && kok.vitrinde && kok.visible; aramada: kok.sorgu !== ""
                onCalistir: (x, is) => kok.calistir(x, is)
            }
        }
        Rectangle { visible: kok.vitrinde; anchors.fill: parent; radius: panel.radius; color: "transparent"; border { width: 1; color: "#2effffff" } }

        Kirigami.Icon { x: 28 * kok.o; y: 26 * kok.o; width: 24 * kok.o; height: width; source: "search"; isMask: true; color: Tema.soluk }
        Simge { anchors { right: parent.right; rightMargin: 16 * kok.o } y: 16 * kok.o; b: 44 * kok.o; ipucuAltta: true; simge: "view-fullscreen"; ad: "Tam ekran  F11"; onTiklandi: kok.kipDegis() }
        Simge { anchors { right: parent.right; rightMargin: 62 * kok.o } y: 16 * kok.o; b: 44 * kok.o; ipucuAltta: true; simge: "document-edit"; ad: "Görünümü ayarla  Ctrl ,"; onTiklandi: kok.duzenle() }
        Simge { visible: kok.vitrinli; anchors { right: parent.right; rightMargin: 108 * kok.o } y: 16 * kok.o; b: 44 * kok.o; ipucuAltta: true; simge: kok.hepsi ? "go-previous" : "view-list-icons"; ad: kok.hepsi ? "Vitrine dön  Tab" : "Tüm uygulamalar  Tab"; onTiklandi: kok.hepsineGec(!kok.hepsi) }
        Rectangle { visible: !kok.vitrinde; y: 76 * kok.o; width: parent.width; height: 1; color: "#1fffffff" }

        Row {
            id: sekmeSira
            // Dar kartta dört sekme de sığsın
            readonly property real d: Math.min(1, (panel.width - 40 * kok.o) / (545 * kok.t))
            visible: kok.sorgu === "" && kok.sekmeli
            height: kok.sekmeli ? 38 * kok.t : 0
            x: 20 * kok.o; y: (kok.sekmeli ? 90 : 78) * kok.o; spacing: 6 * kok.o * d
            Repeater {
                model: kok.sekmeler
                Rectangle {
                    required property string modelData
                    required property int index
                    readonly property bool secili: kok.sekme === index
                    width: sy.implicitWidth + 30 * kok.o * sekmeSira.d; height: 38 * kok.t; radius: 10 * kok.o
                    color: secili ? "#ffffff" : sf.containsMouse ? "#29ffffff" : "transparent"
                    Accessible.role: Accessible.PageTab; Accessible.name: modelData
                    Yazi { id: sy; anchors.centerIn: parent; text: parent.modelData; color: parent.secili ? Tema.murekkep : Tema.yazi; font { pixelSize: 16 * kok.t * sekmeSira.d; weight: Font.DemiBold } }
                    MouseArea { id: sf; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: kok.sekmeSec(parent.index) }
                }
            }
        }

        // ---- uygulamalar ----
        Flickable {
            id: kaydir
            visible: kok.izgara
            anchors { left: parent.left; right: parent.right; top: sekmeSira.bottom; bottom: alt.top; leftMargin: 20 * kok.o; rightMargin: 20 * kok.o; topMargin: 8 * kok.o }
            contentHeight: tumIzgara.y + tumIzgara.height + 12 * kok.o; clip: true; boundsBehavior: Flickable.StopAtBounds
            Behavior on contentY { enabled: !kaydir.moving; NumberAnimation { duration: Tema.sure(140) } }
            component Baslik: Yazi { x: 12 * kok.o; height: 40 * kok.t; verticalAlignment: Text.AlignVCenter; color: Tema.soluk; font { pixelSize: 15 * kok.t; weight: Font.DemiBold } }
            component Hucre: Rectangle {
                id: h
                required property var modelData
                required property int index
                property int bas: 0
                readonly property int sira: bas + index
                width: kok.hucre.width; height: kok.hucre.height; radius: 12 * kok.o
                color: kok.i === sira ? "#33ffffff" : hf.containsMouse ? "#1affffff" : "transparent"
                Accessible.role: Accessible.Button; Accessible.name: modelData.ad
                Kirigami.Icon { anchors.horizontalCenter: parent.horizontalCenter; y: 12 * kok.o; width: Math.round(kok.ayar.simge * kok.o); height: width; source: h.modelData.simge || "application-x-executable"; fallback: "application-x-executable" }
                Yazi { visible: kok.ayar.adlar; anchors { left: parent.left; right: parent.right; margins: 5 * kok.o } y: (18 + kok.ayar.simge) * kok.o; horizontalAlignment: Text.AlignHCenter; text: h.modelData.ad; wrapMode: Text.Wrap; maximumLineCount: 2; lineHeight: .95; font.pixelSize: 13.5 * kok.t }
                MouseArea { id: hf; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: m => { if (m.button === Qt.RightButton) kok.menuAc(h.sira, h.modelData, mapToItem(kok, m.x, m.y)); else kok.calistir(h.modelData, "") } }
            }
            Baslik { id: sikBas; visible: kok.sik > 0; height: visible ? 40 * kok.t : 0; text: "Sık açtıkların" }
            Grid { id: sikIzgara; anchors.top: sikBas.bottom; columns: kok.sutun; Repeater { model: kok.izgara ? kok.ogeler.slice(0, kok.sik) : []; Hucre {} } }
            Baslik { id: tumBas; anchors.top: sikIzgara.bottom; text: "Tümü"; visible: kok.sik > 0; height: visible ? 40 * kok.t : 8 * kok.o }
            Grid { id: tumIzgara; anchors.top: tumBas.bottom; columns: kok.sutun; Repeater { model: kok.izgara ? kok.ogeler.slice(kok.sik) : []; Hucre { bas: kok.sik } } }
        }

        // ---- oyunlar, pencereler, dosyalar ve arama ----
        ListView {
            id: dizi
            visible: !kok.izgara && !kok.vitrinde
            anchors { left: parent.left; right: parent.right; bottom: alt.top; top: kok.sorgu === "" ? sekmeSira.bottom : sekmeSira.top; leftMargin: 20 * kok.o; rightMargin: 20 * kok.o; topMargin: kok.sorgu === "" ? 12 * kok.o : 0 }
            clip: true; boundsBehavior: Flickable.StopAtBounds; spacing: 2
            model: kok.izgara || kok.vitrinde ? [] : kok.ogeler
            currentIndex: kok.i; highlightMoveDuration: Tema.sure(120); highlightFollowsCurrentItem: true
            bottomMargin: 12 * kok.o
            delegate: Rectangle {
                id: r
                required property var modelData
                required property int index
                width: ListView.view.width; height: (30 + Math.max(36 * kok.ayar.yazi / 100, kok.ayar.simge * .7)) * kok.o; radius: 12 * kok.o
                color: kok.i === index ? "#33ffffff" : rf.containsMouse ? "#1affffff" : "transparent"
                Accessible.role: Accessible.Button; Accessible.name: modelData.ad
                Kirigami.ShadowedImage { id: rk; visible: status === Image.Ready; x: 12 * kok.o; anchors.verticalCenter: parent.verticalCenter; width: Math.round(kok.ayar.simge * .88 * kok.o); height: width; radius: 8 * kok.o; color: "transparent"; source: r.modelData.kapak ?? ""; sourceSize.width: 110 * kok.o; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                Kirigami.Icon { visible: !rk.visible; anchors.centerIn: rk; width: Math.round(kok.ayar.simge * .8 * kok.o); height: width; source: r.modelData.t === "hesap" ? "accessories-calculator" : r.modelData.simge || "unknown"; fallback: "unknown" }
                Column {
                    anchors { left: rk.right; leftMargin: 16 * kok.o; right: parent.right; rightMargin: 16 * kok.o; verticalCenter: parent.verticalCenter }
                    spacing: 2 * kok.o
                    Yazi { width: parent.width; text: r.modelData.ad; font { pixelSize: 17 * kok.t; weight: Font.DemiBold } }
                    Yazi { width: parent.width; visible: text !== ""; text: r.modelData.meta ?? ""; color: Tema.soluk; font.pixelSize: 14 * kok.t }
                }
                MouseArea { id: rf; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: m => { if (m.button === Qt.RightButton) kok.menuAc(r.index, r.modelData, mapToItem(kok, m.x, m.y)); else kok.calistir(r.modelData, "") } }
            }
        }
        Yazi { visible: kok.acik && !kok.vitrinde && kok.ogeler.length === 0; anchors.centerIn: parent; color: Tema.soluk; text: ["Uygulama yok", "Kurulu oyun yok", "Açık pencere yok", "Son açılan dosya yok"][kok.sekme]; font.pixelSize: 18 * kok.t }

        // ---- alt sıra ----
        Item {
            id: alt
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            visible: kok.ayar.alt; height: kok.ayar.alt ? 68 * kok.o : 0
            Rectangle { visible: !kok.vitrinde; width: parent.width; height: 1; color: "#1fffffff" }
            Rectangle {
                x: 14 * kok.o; anchors.verticalCenter: parent.verticalCenter; width: ks.width + 20 * kok.o; height: 50 * kok.o; radius: 11 * kok.o; color: kf.containsMouse ? "#29ffffff" : "transparent"
                Accessible.role: Accessible.Button; Accessible.name: "Hesap ayarları"
                Row {
                    id: ks
                    anchors.centerIn: parent; spacing: 12 * kok.o
                    Kirigami.ShadowedImage { visible: status === Image.Ready; width: 36 * kok.o; height: width; radius: width / 2; color: "transparent"; source: Depo.adres(Depo.kisi.resim); sourceSize.width: 96; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                    Yazi { anchors.verticalCenter: parent.verticalCenter; text: Depo.kisi.ad; font { pixelSize: 16 * kok.t; weight: Font.DemiBold } }
                }
                MouseArea { id: kf; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: kok.calistir({ t: "sistem", kimlik: "hesabim" }, "") }
            }
            Sistem { anchors { right: parent.right; rightMargin: 16 * kok.o; verticalCenter: parent.verticalCenter } spacing: 4 * kok.o; b: 44 * kok.o; onCalistir: x => kok.calistir(x, "") }
        }
    }

    // ---- ayar kipi: sürükle, boyutlandır ----
    Item {
        visible: kok.duzen; x: panel.x; y: panel.y; width: panel.width; height: panel.height
        Rectangle { anchors { fill: parent; margins: -3 } radius: panel.radius + 3; color: "transparent"; border { width: 3; color: "#ffffff" } }
        component Tut: MouseArea {
            property var bas: null
            property point ilk
            preventStealing: true
            onPressed: m => { ilk = mapToItem(kok, m.x, m.y); bas = { x: panel.x, y: panel.y, w: panel.width, h: panel.height } }
            onReleased: bas = null
        }
        Tut {
            id: tasi
            anchors.fill: parent; cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            onPositionChanged: m => { if (!bas) return; const p = mapToItem(kok, m.x, m.y); kok.yerlestir(bas.x + p.x - ilk.x, bas.y + p.y - ilk.y, bas.w, bas.h) }
        }
        Repeater {
            model: [[-1, -1], [0, -1], [1, -1], [1, 0], [1, 1], [0, 1], [-1, 1], [-1, 0]]
            Tut {
                id: kose
                required property var modelData
                readonly property int dx: modelData[0]
                readonly property int dy: modelData[1]
                readonly property bool kenar: dx === 0 || dy === 0
                width: dy !== 0 && dx === 0 ? parent.width - 60 : 30; height: dx !== 0 && dy === 0 ? parent.height - 60 : 30
                x: (dx + 1) / 2 * parent.width - width / 2; y: (dy + 1) / 2 * parent.height - height / 2
                cursorShape: kenar ? (dx ? Qt.SizeHorCursor : Qt.SizeVerCursor) : dx === dy ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor
                onPositionChanged: m => {
                    if (!bas) return
                    const p = mapToItem(kok, m.x, m.y), b = bas, e = kok.bosluk, s = (v, a, u) => Math.max(a, Math.min(u, v))
                    const w = dx ? s(b.w + dx * (p.x - ilk.x), 480 * kok.o, dx > 0 ? kok.width - e - b.x : b.x + b.w - e) : b.w
                    const h = dy ? s(b.h + dy * (p.y - ilk.y), 360 * kok.o, dy > 0 ? kok.height - e - b.y : b.y + b.h - e) : b.h
                    kok.yerlestir(dx < 0 ? b.x + b.w - w : b.x, dy < 0 ? b.y + b.h - h : b.y, w, h)
                }
                Rectangle { visible: !kose.kenar; anchors.centerIn: parent; width: 18; height: 18; radius: 9; color: "#ffffff" }
                Rectangle { visible: kose.kenar; anchors.centerIn: parent; width: kose.dx ? 8 : 46; height: kose.dx ? 46 : 8; radius: 4; color: "#ffffff" }
            }
        }
    }
    Loader {
        active: kok.duzen
        // Kartın yanında durur; iki yanda da yer yoksa kartın üstüne biner.
        readonly property real w: item?.width ?? 0
        x: panel.x + panel.width + 20 + w + 8 <= kok.width ? panel.x + panel.width + 20 : panel.x - 20 - w >= 8 ? panel.x - 20 - w : kok.width - w - 24
        y: Math.max(8, Math.min(kok.height - (item?.height ?? 0) - 8, panel.y + panel.height - (item?.height ?? 0)))
        sourceComponent: Ayarla { kart: kok; onBitti: kok.bitir() }
    }

    // Sağ tık menüsü
    Rectangle {
        id: menu
        property var oge: null
        visible: oge !== null
        width: mk.width + 12; height: mk.height + 12; radius: 12; color: "#fc1b2230"; border { width: 1; color: "#33ffffff" }
        Column {
            id: mk
            x: 6; y: 6
            Repeater {
                model: menu.oge ? Depo.isler(menu.oge) : []
                Rectangle {
                    required property var modelData
                    width: 230 * kok.o; height: 40 * kok.o; radius: 8; color: mf.containsMouse ? "#33ffffff" : "transparent"
                    Accessible.role: Accessible.MenuItem; Accessible.name: modelData[1]
                    Yazi { anchors { left: parent.left; right: parent.right; margins: 14 * kok.o; verticalCenter: parent.verticalCenter } text: parent.modelData[1]; font.pixelSize: 15 * kok.t }
                    MouseArea { id: mf; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { const x = menu.oge, is = parent.modelData[0]; menu.oge = null; kok.calistir(x, is) } }
                }
            }
        }
    }
}
