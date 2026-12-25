import QtQuick
import QtQuick.Effects

// Seçilen oyunun, pencerenin ya da resmin tam ekran hâli; yoksa masaüstünün duvar kâğıdı.
Item {
    id: kok
    property var oge
    property bool acik: false
    readonly property string kaynak: !acik ? "" : oge?.genis || Depo.adres(Depo.duvar)
    Rectangle { anchors.fill: parent; color: Tema.zemin }
    onKaynakChanged: bekle.restart()
    // Hızlı gezerken her resim açılmasın.
    Timer { id: bekle; interval: 70; onTriggered: { const a = kok.ust, b = kok.alt; if (kok.kaynak === String(a.adres)) return; b.adres = kok.kaynak; if (b.status === Image.Ready || kok.kaynak === "") kok.degis() } }
    property Item ust: r1
    property Item alt: r2
    function degis() { const e = ust; ust = alt; alt = e; if (kaynak === "") { r1.adres = ""; r2.adres = "" } }
    component Resim: Image {
        property string adres
        anchors.fill: parent; source: adres; fillMode: Image.PreserveAspectCrop; asynchronous: true
        sourceSize.width: 1920; mipmap: true
        opacity: kok.ust === this && status === Image.Ready ? 1 : 0
        z: kok.ust === this ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Tema.sure(380) } }
        onStatusChanged: if (status === Image.Ready && kok.alt === this && adres === kok.kaynak) kok.degis()
    }
    Resim { id: r1 }
    Resim { id: r2 }
    Loader {
        anchors.fill: parent; z: 2
        active: kok.acik && kok.oge?.t === "pencere" && !kok.oge.kucuk
        sourceComponent: Item {
            Canli {
                id: c
                pencere: kok.oge.kimlik
                readonly property real b: Math.max(parent.width / kok.oge.oran, parent.height)
                height: b; width: b * kok.oge.oran; anchors.centerIn: parent
                opacity: hazir ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Tema.sure(300) } }
            }
        }
    }
    Rectangle { z: 3; anchors.fill: parent; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#eb05070d" } GradientStop { position: .4; color: "#a305070d" } GradientStop { position: .75; color: "#1405070d" } } }
    Rectangle { z: 3; anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: "#8005070d" } GradientStop { position: .2; color: "#0005070d" } GradientStop { position: .42; color: "#1405070d" } GradientStop { position: .7; color: "#a605070d" } GradientStop { position: 1; color: "#f705070d" } } }
}
