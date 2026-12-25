pragma Singleton
import QtQuick
import org.kde.kirigami.platform as Platform

QtObject {
    readonly property color zemin: "#05070d"
    readonly property color yuzey: "#121824"
    readonly property color yazi: "#f4f5f7"
    readonly property color soluk: "#c9ced8"
    readonly property color harf: "#8fc0ff"
    readonly property color murekkep: "#0a0d14"
    readonly property color dugme: "#2effffff"
    readonly property bool duragan: Platform.Units.longDuration <= 1
    function sure(ms) { return duragan ? 0 : ms }
    property list<FontLoader> _yazilar: [
        FontLoader { source: Qt.resolvedUrl("yazi/Onest_500Medium.ttf") },
        FontLoader { source: Qt.resolvedUrl("yazi/Onest_600SemiBold.ttf") },
        FontLoader { source: Qt.resolvedUrl("yazi/Onest_700Bold.ttf") }
    ]
}
