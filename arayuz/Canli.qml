import QtQuick
import org.kde.taskmanager as TM
import org.kde.pipewire as PW

// Bir pencerenin canlı görüntüsü.
Item {
    id: kok
    property string pencere
    readonly property bool hazir: gor.ready
    TM.ScreencastingRequest { id: istek; uuid: kok.pencere }
    PW.PipeWireSourceItem { id: gor; anchors.fill: parent; nodeId: istek.nodeId; visible: nodeId > 0; opacity: ready ? 1 : 0 }
}
