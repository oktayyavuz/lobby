import QtQuick
import QtQuick.Window
import org.kde.layershell as Layer
import lobby

/* Pencere yalnız açıkken vardır. Klavye odağı açılırken alınır, kapanırken hemen bırakılır. */
Window {
    id: kok
    property bool acik: false
    property bool tumu: false
    // İlk açılış beklemesin diye sahne başlangıçta bir kez görünmeden çizilir.
    property bool isinma: false
    readonly property real o: Math.min(width / 1920, height / 1080)
    readonly property bool kartta: Depo.pencereli
    visible: false
    color: "transparent"
    title: "Lobby"
    flags: Qt.FramelessWindowHint | (isinma ? Qt.WindowTransparentForInput : 0)
    width: Screen.width; height: Screen.height
    Layer.Window.scope: "lobby"
    Layer.Window.layer: Layer.Window.LayerOverlay
    Layer.Window.anchors: Layer.Window.AnchorLeft | Layer.Window.AnchorRight | Layer.Window.AnchorTop | Layer.Window.AnchorBottom
    Layer.Window.exclusionZone: -1
    Layer.Window.keyboardInteractivity: acik ? Layer.Window.KeyboardInteractivityExclusive : Layer.Window.KeyboardInteractivityNone

    property var pencereler: []
    function ac() {
        kapanis.stop(); soguma.stop(); isinma = false
        Depo.al(Depo.cagir({ k: "ac" }))
        pencereler = gorevler.liste()
        ara.text = ""; tumu = false; kart.hepsi = false; hataYazi.text = ""
        yenile(false, true)
        acik = true; visible = true
        ara.forceActiveFocus()
    }
    function kapan() { if (!acik) return; kart.bitir(); acik = false; if (Tema.duragan) visible = false; else kapanis.restart() }
    Timer { id: kapanis; interval: 150; onTriggered: { kok.visible = false; vitrin.kur([]); kart.bosalt(); hepsi.ara("") } }

    function yenile(koru, zorla) {
        if (!acik && !zorla) return
        const s = ara.text
        if (kartta) { kart.pencereler = pencereler; kart.kur(s, koru) }
        else if (tumu) hepsi.ara(s)
        else vitrin.kur(s.trim() ? Depo.aramaRaflari(s, pencereler) : Depo.anaRaflar(pencereler), koru)
    }
    /** Tam ekran ile pencereli mod arasında geçer; seçim hatırlanır. */
    function kipDegis() { tumu = false; kart.hepsi = false; Depo.al(Depo.cagir({ k: "kip", deger: !kartta })); yenile(false); ara.forceActiveFocus() }
    function tumuneGec(t) { tumu = t; hepsi.gizliler = false; yenile(true); ara.forceActiveFocus() }
    function calistir(x, is) {
        if (!x) return
        if (x.t === "tumu") return kartta ? kart.hepsineGec(true) : tumuneGec(true)
        if (x.t === "hesap") { pano.text = x.ad.replace(/\./g, ""); pano.selectAll(); pano.copy(); return kapan() }
        if (is === "#gizle" || is === "#goster") { Depo.al(Depo.cagir({ k: "gizle", kimlik: x.kimlik, deger: is === "#gizle" })); hepsi.secili = null; return yenile(true) }
        if (is === "#kapat") { gorevler.kapat(x.kimlik); pencereler = pencereler.filter(p => p.kimlik !== x.kimlik); return yenile(true) }
        if (x.t === "pencere") { kapan(); return gorevler.gec(x.kimlik) }
        const y = Depo.cagir({ k: "calistir", tur: x.t, kimlik: x.kimlik, eylem: is })
        if (y?.hata) { hataYazi.text = y.hata; return }
        kapan()
    }

    Connections {
        target: Depo
        function onAc() { if (kok.acik) kok.kapan(); else kok.ac() }
        function onDegisti() { if (kok.acik && kok.visible) kok.yenile(true) }
        function onKucukGeldi() { if (kok.acik) kucukBekle.restart() }
    }
    Timer { id: kucukBekle; interval: 250; onTriggered: kok.yenile(true) }
    Component.onCompleted: { Depo.al(Depo.cagir({ k: "ac" })); if (Arka.hazir()) Qt.callLater(ac); else { isinma = true; yenile(false, true); visible = true; soguma.start() } }
    Timer { id: soguma; interval: 700; onTriggered: { if (!kok.acik) { kok.visible = false; vitrin.kur([]); kart.bosalt() } kok.isinma = false } }
    // Lobby açıkken başka bir şey öne geçerse yolundan çekil.
    onActiveChanged: if (!active && acik && visible) odak.restart(); else odak.stop()
    Timer { id: odak; interval: 250; onTriggered: if (!kok.active) kok.kapan() }

    Pencereler { id: gorevler; acik: kok.acik }
    TextEdit { id: pano; visible: false }

    Item {
        anchors.fill: parent
        opacity: kok.acik ? 1 : 0
        scale: kok.acik ? 1 : 1.015
        Behavior on opacity { NumberAnimation { duration: Tema.sure(140) } }
        Behavior on scale { NumberAnimation { duration: Tema.sure(220); easing.type: Easing.OutCubic } }

        Vitrin { id: vitrin; anchors.fill: parent; o: kok.o; acik: kok.acik && !kok.tumu && !kok.kartta; visible: !kok.tumu && !kok.kartta; aramada: ara.text !== ""; onCalistir: (x, is) => kok.calistir(x, is) }
        Tumu { id: hepsi; anchors.fill: parent; o: kok.o; visible: kok.tumu && !kok.kartta; onCalistir: (x, is) => kok.calistir(x, is) }
        Kart { id: kart; anchors.fill: parent; olcek: kok.o; acik: kok.acik; visible: kok.kartta; onCalistir: (x, is) => kok.calistir(x, is); onKapat: kok.kapan(); onKipDegis: kok.kipDegis(); onDuzenBitti: ara.forceActiveFocus() }

        TextInput {
            id: ara
            readonly property real by: kok.kartta ? 21 * kart.t : 36 * kok.o
            x: kok.kartta ? kart.arama.x : 96 * kok.o; y: kok.kartta ? kart.arama.y + (kart.arama.height - height) / 2 : 58 * kok.o; width: kok.kartta ? kart.arama.width : 860 * kok.o
            color: Tema.yazi; font { family: "Onest"; pixelSize: ara.by; weight: Font.Medium }
            selectionColor: "#ffffff"; selectedTextColor: Tema.murekkep; clip: true
            enabled: !kart.duzen
            Accessible.role: Accessible.EditableText; Accessible.name: "Ara"
            cursorDelegate: Rectangle { width: kok.kartta ? 2 : Math.max(2, 3 * kok.o); color: "#ffffff"; visible: ara.cursorVisible && ara.text !== "" }
            onTextEdited: kok.yenile(false)
            Yazi { visible: ara.text === ""; width: ara.width; text: kok.kartta ? "Uygulama, oyun, dosya ya da hesap yaz" : kok.tumu ? "Uygulama ara" : "Yazmaya başla: uygulama, oyun, dosya, hesap"; font: ara.font; color: "#b3ffffff" }
            function kartTusu(e, D) {
                if (D && !(e.modifiers & Qt.ShiftModifier) && (D[1] || kart.izgara || kart.vitrinde)) kart.gez(...D)
                else if (e.key === Qt.Key_Escape) { if (kart.menuAcik) kart.menuKapat(); else if (ara.text) { ara.text = ""; kok.yenile(false) } else if (kart.hepsi) kart.hepsineGec(false); else kok.kapan() }
                else if (e.key === Qt.Key_Comma && e.modifiers & Qt.ControlModifier) kart.duzenle()
                else if (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab) { if (kart.vitrinli) return kart.hepsineGec(!kart.hepsi); if (!kart.sekmeli) return; ara.text = ""; kart.sekmeSec(kart.sekme + (e.key === Qt.Key_Tab ? 1 : -1)) }
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { const x = kart.secili; if (x) { const i = Depo.isler(x); kok.calistir(x, (e.modifiers & Qt.ControlModifier ? i[1] : i[0])?.[0] ?? "") } }
                else e.accepted = false
            }
            Keys.onPressed: e => {
                const s = kok.tumu, D = { [Qt.Key_Left]: [-1, 0], [Qt.Key_Right]: [1, 0], [Qt.Key_Up]: [0, -1], [Qt.Key_Down]: [0, 1] }[e.key]
                e.accepted = true
                if (e.key === Qt.Key_F11) kok.kipDegis()
                else if (kok.kartta) return kartTusu(e, D)
                else if (D && !(e.modifiers & Qt.ShiftModifier)) s ? hepsi.gez(...D) : D[0] ? vitrin.yana(D[0]) : vitrin.dikey(D[1])
                else if (e.key === Qt.Key_Escape) { if (ara.text) { ara.text = ""; kok.yenile(false) } else if (s) kok.tumuneGec(false); else kok.kapan() }
                else if (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab) kok.tumuneGec(!s)
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { const x = s ? hepsi.secili : vitrin.secili; if (x) { const i = Depo.isler(x); kok.calistir(x, (e.modifiers & Qt.ControlModifier ? i[1] : i[0])?.[0] ?? "") } }
                else if (e.key === Qt.Key_PageDown && !s) vitrin.yana(5)
                else if (e.key === Qt.Key_PageUp && !s) vitrin.yana(-5)
                else e.accepted = false
            }
        }
        Row {
            anchors { right: parent.right; rightMargin: 96 * kok.o; verticalCenter: ara.verticalCenter }
            visible: !kok.kartta; spacing: 22 * kok.o
            Dugme { o: kok.o * .82; metin: kok.tumu ? "Vitrine dön" : "Tüm uygulamalar"; tus: "Tab"; anchors.verticalCenter: parent.verticalCenter; onTiklandi: kok.tumuneGec(!kok.tumu) }
            Row {
                anchors.verticalCenter: parent.verticalCenter; spacing: 4 * kok.o
                Simge { b: 46 * kok.o; ipucuAltta: true; simge: "view-restore"; ad: "Pencereli mod  F11"; onTiklandi: kok.kipDegis() }
                Sistem { b: 46 * kok.o; spacing: 4 * kok.o; ipucuAltta: true; onCalistir: x => kok.calistir(x, "") }
            }
            Yazi { id: saat; font.pixelSize: 26 * kok.o; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter; function yaz() { text = new Date().toLocaleTimeString(Qt.locale("tr"), "HH:mm") } Timer { running: kok.visible; interval: 1000; repeat: true; triggeredOnStart: true; onTriggered: saat.yaz() } }
        }
        Rectangle {
            visible: hataYazi.text !== ""
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 130 * kok.o }
            width: hataYazi.implicitWidth + 44 * kok.o; height: 52 * kok.o; radius: 11 * kok.o; color: "#b3261e"
            Yazi { id: hataYazi; anchors.centerIn: parent; font.pixelSize: 18 * kok.o }
        }
    }
}
