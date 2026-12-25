import QtQuick
import QtQuick.Effects
import org.kde.kirigami as Kirigami

// Raftaki tek kutu. Yükseklik sabit, genişlik içeriğin oranından gelir.
Item {
    id: kok
    property var oge
    property bool secili: false
    property real o: 1
    property bool canli: true
    signal tiklandi
    signal ustunde
    readonly property bool uyg: oge.t === "uygulama" || oge.t === "tumu"
    readonly property string resim: oge.kapak ?? ""
    readonly property bool resimVar: resim !== "" && gorsel.status === Image.Ready
    readonly property real boy: (uyg ? (secili ? 214 : 184) : secili ? 284 : 248) * o
    readonly property real oran: uyg ? 1 : oge.t === "pencere" ? Math.max(.6, Math.min(2.1, oge.oran)) : resimVar ? Math.max(.6, Math.min(2.1, gorsel.implicitWidth / gorsel.implicitHeight)) : oge.t === "oyun" ? .667 : 1.15
    width: boy * oran; height: 290 * o
    Behavior on width { NumberAnimation { duration: Tema.sure(200); easing.type: Easing.OutCubic } }
    Accessible.role: Accessible.Button; Accessible.name: oge.ad

    Rectangle {
        id: cerceve
        anchors { fill: govde; margins: -7 * kok.o }
        visible: kok.secili; radius: 20 * kok.o; color: "transparent"; border { width: 4 * kok.o; color: "#ffffff" }
    }
    Rectangle {
        id: govde
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: kok.boy; radius: 14 * kok.o; color: kok.uyg ? "#e6121824" : Tema.yuzey
        Behavior on height { NumberAnimation { duration: Tema.sure(200); easing.type: Easing.OutCubic } }

        Kirigami.Icon {
            visible: kok.uyg && kok.oge.t !== "tumu"
            anchors.centerIn: parent; width: 96 * kok.o; height: width
            source: kok.oge.simge || "application-x-executable"; fallback: "application-x-executable"
        }
        // "Tüm uygulamalar": sıradakilerin küçük bir destesi
        Grid {
            visible: kok.oge.t === "tumu"
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 26 * kok.o }
            columns: 3; spacing: 10 * kok.o
            Repeater { model: kok.oge.simgeler ?? []; Kirigami.Icon { required property var modelData; width: 34 * kok.o; height: width; source: modelData; fallback: "application-x-executable" } }
        }
        Yazi { visible: kok.oge.t === "tumu"; anchors { bottom: parent.bottom; bottomMargin: 18 * kok.o; horizontalCenter: parent.horizontalCenter } text: "Tümü"; font.pixelSize: 18 * kok.o; font.weight: Font.DemiBold }

        Kirigami.ShadowedImage {
            anchors.fill: parent; radius: govde.radius; visible: kok.resimVar
            source: kok.resim; fillMode: Image.PreserveAspectCrop; color: "transparent"
            sourceSize.height: 300 * kok.o; asynchronous: true
        }
        Image { id: gorsel; visible: false; source: kok.uyg || kok.resim === "" ? "" : kok.resim; sourceSize.height: 300 * kok.o; asynchronous: true }

        Rectangle { id: maske; anchors.fill: parent; radius: govde.radius; visible: false; layer.enabled: canli.active }
        Loader {
            id: canli
            anchors { fill: parent; margins: 0 }
            active: kok.canli && kok.oge.t === "pencere" && !kok.oge.kucuk
            sourceComponent: Canli {
                pencere: kok.oge.kimlik
                layer.enabled: hazir
                layer.effect: MultiEffect { maskEnabled: true; maskSource: maske; maskThresholdMin: .5; maskSpreadAtMin: 1 }
            }
        }
        // Resmi olmayanlar: simge ve ad
        Column {
            visible: !kok.uyg && !kok.resimVar && !(canli.item?.hazir ?? false)
            anchors { left: parent.left; right: parent.right; margins: 18 * kok.o; verticalCenter: parent.verticalCenter }
            spacing: 14 * kok.o
            Kirigami.Icon { visible: kok.oge.t !== "hesap"; anchors.horizontalCenter: parent.horizontalCenter; width: 72 * kok.o; height: width; source: kok.oge.simge || "unknown"; fallback: "unknown" }
            Yazi { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: kok.oge.ad; wrapMode: Text.Wrap; maximumLineCount: 3; font.pixelSize: (kok.oge.t === "hesap" ? 40 : 17) * kok.o; font.weight: Font.DemiBold }
        }
        // Pencerede hangi programın olduğu köşedeki simgeden anlaşılır.
        Kirigami.Icon { visible: canli.item?.hazir ?? false; anchors { left: parent.left; bottom: parent.bottom; margins: 12 * kok.o } width: 40 * kok.o; height: width; source: kok.oge.simge ?? "" }
        Rectangle {
            visible: kok.oge.t === "oyun" && !kok.oge.v.kurulu
            anchors { right: parent.right; top: parent.top; margins: 10 * kok.o }
            width: kur.implicitWidth + 18 * kok.o; height: 28 * kok.o; radius: 7 * kok.o; color: "#d90a0d14"
            Yazi { id: kur; anchors.centerIn: parent; text: "Kurulu değil"; font.pixelSize: 13 * kok.o }
        }
    }
    MouseArea {
        id: fare
        anchors.fill: govde; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        property point ilk: Qt.point(-1, -1)
        onClicked: kok.tiklandi()
        // Liste farenin altından kayınca değil, fare gerçekten oynayınca seçilsin.
        onPositionChanged: m => { const p = mapToGlobal(m.x, m.y); if (ilk.x >= 0 && (Math.abs(p.x - ilk.x) > 3 || Math.abs(p.y - ilk.y) > 3)) kok.ustunde(); else if (ilk.x < 0) ilk = p }
        onExited: ilk = Qt.point(-1, -1)
    }
}
