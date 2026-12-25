import QtQuick

Rectangle {
    id: kok
    property string metin
    property string tus
    property bool ana: false
    property real o: 1
    signal tiklandi
    implicitWidth: sira.implicitWidth + 52 * o; implicitHeight: 56 * o; radius: 12 * o
    color: ana ? (fare.containsMouse ? "#dfe4ec" : "#ffffff") : fare.containsMouse ? "#4dffffff" : Tema.dugme
    Accessible.role: Accessible.Button; Accessible.name: metin
    Row {
        id: sira
        anchors.centerIn: parent; spacing: 12 * kok.o
        Yazi { text: kok.metin; font.pixelSize: 19 * kok.o; font.weight: Font.DemiBold; color: kok.ana ? Tema.murekkep : Tema.yazi; anchors.verticalCenter: parent.verticalCenter }
        Yazi { visible: kok.tus !== ""; text: kok.tus; font.pixelSize: 14 * kok.o; color: kok.ana ? "#59606e" : Tema.soluk; anchors.verticalCenter: parent.verticalCenter }
    }
    MouseArea { id: fare; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: kok.tiklandi() }
}
