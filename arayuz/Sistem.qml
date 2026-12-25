import QtQuick

// Ayarlar, kilit ve kapatma düğmeleri. Oturumu bitirenler doğrudan yapmaz, Plasma'nın onay ekranını açar.
Row {
    id: kok
    property real b: 44
    property bool ipucuAltta: false
    signal calistir(var oge)
    Repeater { model: Depo.sistemler; Simge { required property var modelData; b: kok.b; ipucuAltta: kok.ipucuAltta; simge: modelData.simge; ad: modelData.ad; onTiklandi: kok.calistir(modelData) } }
}
