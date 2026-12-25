import QtQuick
import QtQuick.Effects

// Ana ekran: seçilenin resmi arkayı kaplar, raflar altta kayar.
Item {
    id: kok
    property real o: 1
    // Pencereli kartta kutular, yazılar ve kenarlar ayrı ölçeklenir; tam ekranda hepsi `o`dan gelir.
    property real ro: o
    property real t: o
    property real kenar: 96 * o
    property real ustPay: 0
    property real altPay: 0
    property real zeminSaydam: 0
    property int enCokDugme: 9
    readonly property real rafBoy: 440 * ro
    readonly property real bilgiBoy: Math.min(300 * t, height - ustPay - altPay - rafBoy - 48 * o)
    property var raflar: []
    property int r: 0
    property var s: []
    property bool acik: false
    property bool aramada: false
    readonly property var secili: raflar[r]?.l[s[r] ?? 0] ?? null
    signal calistir(var oge, string is)

    /** `koru`: aynı öğeler duruyorsa seçim yerinde kalır. */
    function kur(l, koru) {
        const eski = koru ? raflar.map((x, i) => [x.ad, x.l[s[i]]?.kimlik]) : [], R = koru ? raflar[r]?.ad : null
        s = l.map(x => { const k = eski.find(e => e[0] === x.ad)?.[1]; return k ? Math.max(0, x.l.findIndex(y => y.kimlik === k)) : 0 })
        raflar = l
        r = Math.max(0, R ? l.findIndex(x => x.ad === R) : 0)
    }
    function sec(i, j) { const n = raflar[i]?.l.length ?? 0; if (!n) return; const y = s.slice(); y[i] = Math.max(0, Math.min(n - 1, j)); s = y; r = i }
    function yana(d) { sec(r, (s[r] ?? 0) + d) }
    function dikey(d) { r = Math.max(0, Math.min(raflar.length - 1, r + d)) }

    Arkaplan { anchors.fill: parent; layer.enabled: kok.zeminSaydam > 0; opacity: 1 - kok.zeminSaydam; oge: kok.secili; acik: kok.acik }

    Item {
        id: bilgi
        x: kok.kenar; width: Math.min(1080 * kok.o, parent.width - 2 * kok.kenar); anchors { bottom: parent.bottom; bottomMargin: kok.altPay + kok.rafBoy + 48 * kok.o }
        height: Math.max(0, kok.bilgiBoy)
        // Alçak kartta sırayla düğmeler, açıklama ve ad çekilir; raf hep kalır.
        visible: kok.secili !== null && kok.bilgiBoy >= 82 * kok.t
        Column {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            spacing: 14 * kok.t
            Yazi {
                width: parent.width; text: kok.secili?.ad ?? ""
                wrapMode: Text.Wrap; maximumLineCount: kok.bilgiBoy >= 285 * kok.t ? 2 : 1; lineHeight: .98
                font { pixelSize: ((kok.secili?.ad.length ?? 0) > 26 ? 56 : 82) * kok.t; weight: Font.Bold; letterSpacing: -1.4 * kok.t }
            }
            Yazi { visible: kok.bilgiBoy >= 125 * kok.t; width: parent.width; text: kok.secili?.meta ?? ""; font.pixelSize: 23 * kok.t; color: "#e4e7ec" }
            Row {
                visible: kok.bilgiBoy >= 205 * kok.t
                topPadding: 12 * kok.t; spacing: 12 * kok.t
                Repeater {
                    model: kok.secili ? Depo.isler(kok.secili).slice(0, kok.enCokDugme) : []
                    Dugme { required property var modelData; required property int index; o: kok.t; ana: index === 0; metin: modelData[1]; tus: index === 0 ? "Enter" : index === 1 ? "Ctrl Enter" : ""; onTiklandi: kok.calistir(kok.secili, modelData[0]) }
                }
            }
        }
    }

    Item {
        anchors { left: parent.left; right: parent.right; top: parent.bottom; topMargin: -kok.rafBoy - kok.altPay }
        height: kok.rafBoy; clip: kok.altPay > 0
        Item {
            width: parent.width
            y: -kok.r * 402 * kok.ro
            Behavior on y { NumberAnimation { duration: Tema.sure(340); easing.type: Easing.OutCubic } }
            Repeater {
                model: kok.raflar
                Item {
                    id: raf
                    required property var modelData
                    required property int index
                    readonly property bool etkin: index === kok.r
                    // Uzaktaki raflar yüklenmez; canlı pencere görüntüsü yalnız etkin rafta akar.
                    readonly property bool yakin: Math.abs(index - kok.r) <= 1
                    y: index * 402 * kok.ro; width: parent.width; height: 402 * kok.ro
                    opacity: index < kok.r ? 0 : etkin ? 1 : .38
                    Behavior on opacity { NumberAnimation { duration: Tema.sure(220) } }
                    Yazi { x: kok.kenar; text: raf.modelData.ad; font.pixelSize: 22 * kok.t; font.weight: Font.DemiBold }
                    ListView {
                        id: dizi
                        y: 40 * kok.ro; width: parent.width; height: 312 * kok.ro
                        orientation: ListView.Horizontal; spacing: 20 * kok.ro; clip: false
                        interactive: false; cacheBuffer: Math.max(0, 300 * kok.ro)
                        model: raf.yakin ? raf.modelData.l : []
                        header: Item { width: kok.kenar; height: 1 }
                        footer: Item { width: 400 * kok.ro; height: 1 }
                        currentIndex: kok.s[raf.index] ?? 0
                        onCountChanged: Qt.callLater(positionViewAtIndex, currentIndex, ListView.Contain)
                        highlightFollowsCurrentItem: true; highlightRangeMode: ListView.ApplyRange
                        preferredHighlightBegin: kok.kenar; preferredHighlightEnd: width - 240 * kok.ro
                        highlightMoveDuration: Tema.sure(260)
                        delegate: Kutu {
                            required property var modelData
                            required property int index
                            y: 10 * kok.ro
                            o: kok.ro; oge: modelData; canli: kok.acik && raf.etkin
                            secili: raf.etkin && index === kok.s[raf.index]
                            onTiklandi: { kok.sec(raf.index, index); if (modelData.t !== "tumu" || true) kok.calistir(modelData, "") }
                            onUstunde: if (!secili && raf.etkin) kok.sec(raf.index, index)
                        }
                    }
                }
            }
        }
    }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        property real birikim: 0
        onWheel: e => {
            const yan = Math.abs(e.angleDelta.x) > Math.abs(e.angleDelta.y) || (e.modifiers & Qt.ShiftModifier)
            birikim += yan ? (e.angleDelta.x || e.angleDelta.y) : e.angleDelta.y
            if (Math.abs(birikim) < 100) return
            const y = birikim > 0 ? -1 : 1; birikim = 0
            if (yan) kok.yana(y); else kok.dikey(y)
        }
    }
}
