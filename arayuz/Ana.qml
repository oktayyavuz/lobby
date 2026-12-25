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
        ara.text = ""; tumu = false; hataYazi.text = ""
        vitrin.kur(Depo.anaRaflar(pencereler))
        acik = true; visible = true
        ara.forceActiveFocus()
    }
    function kapan() { if (!acik) return; acik = false; if (Tema.duragan) visible = false; else kapanis.restart() }
    Timer { id: kapanis; interval: 150; onTriggered: { kok.visible = false; vitrin.kur([]); hepsi.ara("") } }

    function yenile(koru) {
        if (!acik) return
        const s = ara.text
        if (tumu) hepsi.ara(s)
        else vitrin.kur(s.trim() ? Depo.aramaRaflari(s, pencereler) : Depo.anaRaflar(pencereler), koru)
    }
    function tumuneGec(t) { tumu = t; hepsi.gizliler = false; yenile(true); ara.forceActiveFocus() }
    function calistir(x, is) {
        if (!x) return
        if (x.t === "tumu") return tumuneGec(true)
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
    Component.onCompleted: { Depo.al(Depo.cagir({ k: "ac" })); if (Arka.hazir()) Qt.callLater(ac); else { isinma = true; vitrin.kur(Depo.anaRaflar([])); visible = true; soguma.start() } }
    Timer { id: soguma; interval: 700; onTriggered: { if (!kok.acik) { kok.visible = false; vitrin.kur([]) } kok.isinma = false } }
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

        Vitrin { id: vitrin; anchors.fill: parent; o: kok.o; acik: kok.acik && !kok.tumu; visible: !kok.tumu; aramada: ara.text !== ""; onCalistir: (x, is) => kok.calistir(x, is) }
        Tumu { id: hepsi; anchors.fill: parent; o: kok.o; visible: kok.tumu; onCalistir: (x, is) => kok.calistir(x, is) }

        TextInput {
            id: ara
            x: 96 * kok.o; y: 58 * kok.o; width: 1100 * kok.o
            color: Tema.yazi; font { family: "Onest"; pixelSize: 36 * kok.o; weight: Font.Medium }
            selectionColor: "#ffffff"; selectedTextColor: Tema.murekkep; clip: true
            Accessible.role: Accessible.EditableText; Accessible.name: "Ara"
            cursorDelegate: Rectangle { width: Math.max(2, 3 * kok.o); color: "#ffffff"; visible: ara.cursorVisible && ara.text !== "" }
            onTextEdited: kok.yenile(false)
            Yazi { visible: ara.text === ""; text: kok.tumu ? "Uygulama ara" : "Yazmaya başla: uygulama, oyun, dosya, hesap"; font: ara.font; color: "#b3ffffff" }
            Keys.onPressed: e => {
                const s = kok.tumu, D = { [Qt.Key_Left]: [-1, 0], [Qt.Key_Right]: [1, 0], [Qt.Key_Up]: [0, -1], [Qt.Key_Down]: [0, 1] }[e.key]
                e.accepted = true
                if (D && !(e.modifiers & Qt.ShiftModifier)) s ? hepsi.gez(...D) : D[0] ? vitrin.yana(D[0]) : vitrin.dikey(D[1])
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
            spacing: 26 * kok.o
            Dugme { o: kok.o * .82; metin: kok.tumu ? "Vitrine dön" : "Tüm uygulamalar"; tus: "Tab"; anchors.verticalCenter: parent.verticalCenter; onTiklandi: kok.tumuneGec(!kok.tumu) }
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
