import QtQuick
import org.kde.kirigami as Kirigami

// Yalnız simgeden oluşan düğme; ne yaptığı üstüne gelince yazar.
Rectangle {
    id: kok
    property string simge
    property string ad
    property real b: 44
    property bool ipucuAltta: false
    signal tiklandi
    width: b; height: b; radius: b * .22
    color: fare.containsMouse ? "#33ffffff" : "transparent"
    z: fare.containsMouse ? 9 : 0
    Accessible.role: Accessible.Button; Accessible.name: ad
    Kirigami.Icon { anchors.centerIn: parent; width: Math.round(kok.b * .52); height: width; source: kok.simge; isMask: true; color: "#ffffff" }
    MouseArea { id: fare; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: kok.tiklandi() }
    Rectangle {
        visible: fare.containsMouse
        anchors.horizontalCenter: parent.horizontalCenter
        y: kok.ipucuAltta ? parent.height + 8 : -height - 8
        width: y1.implicitWidth + 22; height: y1.implicitHeight + 14; radius: 8; color: "#0a0d14"; border { width: 1; color: "#33ffffff" }
        Yazi { id: y1; anchors.centerIn: parent; text: kok.ad; font.pixelSize: Math.max(13, kok.b * .33) }
    }
}
