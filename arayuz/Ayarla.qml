import QtQuick
import QtQuick.Effects

// Pencereli modun ince ayarları. Her değişiklik karta anında yansır ve kaydedilir.
Rectangle {
    id: kok
    required property var kart
    readonly property real o: kart.o
    readonly property var a: kart.ayar
    signal bitti
    width: 350 * o; height: ic.height + 40 * o; radius: 18 * o
    color: "#fb1a2130"; border { width: 1; color: "#40ffffff" }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: e => e.accepted = true }

    component Surgu: Item {
        id: s
        property string ad
        property string k
        property real az
        property real cok
        property string birim: ""
        property real adim: 1
        readonly property real deger: kok.a[k]
        width: ic.width; height: 46 * kok.o
        Accessible.role: Accessible.Slider; Accessible.name: ad
        function ver(v) { const y = Math.max(az, Math.min(cok, Math.round(v / adim) * adim)); if (y !== deger) kok.kart.ayarla({ [k]: y }) }
        Yazi { text: s.ad; font.pixelSize: 15 * kok.o }
        Yazi { anchors.right: parent.right; text: Math.round(s.deger) + s.birim; color: Tema.soluk; font.pixelSize: 15 * kok.o }
        Rectangle {
            id: yol
            y: 29 * kok.o; width: parent.width; height: 6 * kok.o; radius: height / 2; color: "#33ffffff"
            readonly property real p: Math.max(0, Math.min(1, (s.deger - s.az) / (s.cok - s.az)))
            Rectangle { width: Math.max(parent.height, tut.x + tut.width / 2); height: parent.height; radius: height / 2; color: "#ffffff" }
            Rectangle { id: tut; width: 18 * kok.o; height: width; radius: width / 2; color: "#ffffff"; anchors.verticalCenter: parent.verticalCenter; x: parent.p * (parent.width - width) }
        }
        MouseArea {
            anchors { fill: yol; margins: -12 * kok.o; leftMargin: 0; rightMargin: 0 }
            cursorShape: Qt.PointingHandCursor; preventStealing: true
            function g(m) { s.ver(s.az + (m.x - tut.width / 2) / (width - tut.width) * (s.cok - s.az)) }
            onPressed: m => g(m)
            onPositionChanged: m => g(m)
            onWheel: e => s.ver(s.deger + (e.angleDelta.y > 0 ? s.adim : -s.adim))
        }
    }
    component Secim: Rectangle {
        id: b
        property string ad
        property bool secili: false
        signal tiklandi
        height: 36 * kok.o; radius: 9 * kok.o; color: secili ? "#ffffff" : bf.containsMouse ? "#3dffffff" : "#1fffffff"
        Accessible.role: Accessible.Button; Accessible.name: ad
        Yazi { anchors.centerIn: parent; text: b.ad; color: b.secili ? Tema.murekkep : Tema.yazi; font.pixelSize: 14 * kok.o }
        MouseArea { id: bf; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.tiklandi() }
    }

    Column {
        id: ic
        x: 20 * kok.o; y: 20 * kok.o; width: parent.width - 40 * kok.o; spacing: 4 * kok.o
        Yazi { text: "Görünümü ayarla"; font { pixelSize: 19 * kok.o; weight: Font.DemiBold } }
        Yazi { width: parent.width; wrapMode: Text.Wrap; bottomPadding: 8 * kok.o; color: Tema.soluk; font.pixelSize: 14 * kok.o; text: "Kartı sürükleyerek taşı, kenarından tutup boyutlandır." }

        Row {
            id: yerler
            spacing: 6 * kok.o; bottomPadding: 10 * kok.o
            Repeater {
                model: [["Alt", .5, null], ["Orta", .5, .5], ["Sol alt", 0, null], ["Sağ alt", 1, null]]
                Secim { required property var modelData; width: (ic.width - 18 * kok.o) / 4; ad: modelData[0]; secili: kok.a.kx === modelData[1] && kok.a.ky === modelData[2]; onTiklandi: kok.kart.ayarla({ kx: modelData[1], ky: modelData[2] }) }
            }
        }
        Row {
            spacing: 6 * kok.o; bottomPadding: 10 * kok.o
            Repeater {
                model: [["Izgara", "izgara"], ["Liste", "liste"], ["Vitrin", "vitrin"]]
                Secim { required property var modelData; width: (ic.width - 12 * kok.o) / 3; ad: modelData[0]; secili: kok.a.gorunum === modelData[1]; onTiklandi: kok.kart.ayarla({ gorunum: modelData[1] }) }
            }
        }
        Surgu { ad: "Genişlik"; k: "g"; az: 480; cok: 1600; adim: 10 }
        Surgu { ad: "Yükseklik"; k: "y"; az: 360; cok: 1000; adim: 10 }
        Surgu { ad: "Sütun"; k: "sutun"; az: 3; cok: 12; visible: kok.a.gorunum === "izgara" }
        Surgu { ad: kok.a.gorunum === "vitrin" ? "Kutu boyu" : "Simge boyu"; k: "simge"; az: 28; cok: 96; adim: 2 }
        Surgu { ad: "Yazı boyu"; k: "yazi"; az: 80; cok: 140; birim: "%"; adim: 5 }
        Surgu { ad: "Saydamlık"; k: "saydam"; az: 0; cok: 50; birim: "%" }
        Surgu { ad: "Köşe yuvarlaklığı"; k: "kose"; az: 0; cok: 40 }
        // Vitrinde zemin seçilenin resmidir, renk ızgara ve listede işe yarar.
        Row {
            visible: kok.a.gorunum !== "vitrin"
            spacing: 10 * kok.o; topPadding: 2 * kok.o; bottomPadding: 12 * kok.o
            Repeater {
                model: [["Gece", "#10151f"], ["Siyah", "#08080a"], ["Lacivert", "#0f2145"], ["Mor", "#24153f"], ["Yeşil", "#0d2a21"], ["Bordo", "#34121d"], ["Gri", "#2a2d34"]]
                Rectangle {
                    required property var modelData
                    width: 35 * kok.o; height: width; radius: width / 2; color: modelData[1]
                    border { width: kok.a.renk === modelData[1] ? 3 * kok.o : 1; color: kok.a.renk === modelData[1] ? "#ffffff" : "#66ffffff" }
                    Accessible.role: Accessible.Button; Accessible.name: modelData[0]
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: kok.kart.ayarla({ renk: parent.modelData[1] }) }
                }
            }
        }
        Grid {
            columns: 2; spacing: 6 * kok.o; bottomPadding: 14 * kok.o
            Repeater {
                model: kok.a.gorunum === "vitrin" ? [["Alt sıra", "alt"]] : [["Uygulama adları", "adlar"], ["Sık açtıkların", "sik"], ["Sekmeler", "sekmeler"], ["Alt sıra", "alt"]]
                Secim {
                    required property var modelData
                    width: (ic.width - 6 * kok.o) / 2; ad: modelData[0]; secili: kok.a[modelData[1]]
                    onTiklandi: kok.kart.ayarla({ [modelData[1]]: !kok.a[modelData[1]] })
                }
            }
        }
        Row {
            spacing: 6 * kok.o
            Secim { width: (ic.width - 6 * kok.o) / 2; height: 42 * kok.o; ad: "Varsayılana dön"; onTiklandi: kok.kart.sifirla() }
            Secim { width: (ic.width - 6 * kok.o) / 2; height: 42 * kok.o; ad: "Bitti"; secili: true; onTiklandi: kok.bitti() }
        }
    }
}
