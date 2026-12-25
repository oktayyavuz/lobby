import QtQuick
import QtQuick.Effects
import org.kde.kirigami as Kirigami

// Bütün uygulamalar tek ekranda, A'dan Z'ye. Yazınca eşleşenler yanık kalır.
Item {
    id: kok
    property real o: 1
    property string sorgu: ""
    property bool gizliler: false
    property var secili: null
    property var eslesen: null          // null: arama yok
    signal calistir(var oge, string is)

    readonly property var gorunen: Depo.uygulamalar.filter(u => Depo.gizli.includes(u.kimlik) === gizliler)
    readonly property var satirlar: {
        const l = []; let son = ""
        for (const u of gorunen) {
            const h = u.ad[0].toLocaleUpperCase("tr-TR"), H = /\d/.test(h) ? "0-9" : h
            if (H !== son) { l.push({ harf: H }); son = H }
            l.push({ harf: "", u: u })
        }
        return l
    }
    // Hepsi sığana dek satırlar biraz sıkışır; yine sığmazsa yana kayar.
    readonly property var yerlesim: {
        const G = alan.width, Y = alan.height
        let en = null
        for (const b of [40, 36, 33, 30]) {
            const sb = b * o, k = Math.max(4, Math.floor(Y / sb)); let x = 0, y = 0; const l = []
            satirlar.forEach((s, i) => { if (y >= k || (s.harf && y >= k - 1)) { x++; y = 0 } l.push([x, y]); y++ })
            en = { l: l, b: sb, sutun: x + 1, w: Math.max(196 * o, Math.min(330 * o, G / (x + 1))) }
            if (en.w * en.sutun <= G + 1) break
        }
        return en
    }
    function kimlikler() { return eslesen ?? satirlar.filter(s => !s.harf).map(s => s.u.kimlik) }
    function sec(u) { secili = u ? Depo.uygulama(u) : null }
    function ara(s) {
        sorgu = s
        if (s.trim() === "") { eslesen = null; secili = null; return }
        const y = Depo.cagir({ k: "ara", s: s }).sonuclar.filter(x => x.t === "uygulama").map(x => x.v.kimlik)
        const g = new Set(gorunen.map(u => u.kimlik))
        eslesen = y.filter(k => g.has(k))
        sec(gorunen.find(u => u.kimlik === eslesen[0]))
    }
    function gez(dx, dy) {
        if (eslesen) { const i = eslesen.indexOf(secili?.kimlik); if (eslesen.length) sec(gorunen.find(u => u.kimlik === eslesen[(i + dx + dy + eslesen.length) % eslesen.length])); return }
        const Y = yerlesim.l, S = satirlar, i = S.findIndex(s => s.u && s.u.kimlik === secili?.kimlik)
        if (i < 0) return sec(S.find(s => s.u)?.u)
        if (dy) { let j = i + dy; while (S[j]?.harf) j += dy; if (S[j]) sec(S[j].u); return }
        const [x, y] = Y[i]; let en = -1
        Y.forEach((p, j) => { if (S[j].u && p[0] === x + dx && (en < 0 || Math.abs(p[1] - y) < Math.abs(Y[en][1] - y))) en = j })
        if (en >= 0) sec(S[en].u)
    }
    onSeciliChanged: { const i = satirlar.findIndex(s => s.u && s.u.kimlik === secili?.kimlik); if (i < 0) return; const x = yerlesim.l[i][0] * yerlesim.w; if (x < alan.contentX) alan.contentX = x; else if (x + yerlesim.w > alan.contentX + alan.width) alan.contentX = x + yerlesim.w - alan.width }

    Rectangle { anchors.fill: parent; color: Tema.zemin }
    Image {
        anchors.fill: parent; source: kok.visible ? Depo.adres(Depo.duvar) : ""; sourceSize.width: 480; fillMode: Image.PreserveAspectCrop; asynchronous: true
        layer.enabled: true; layer.effect: MultiEffect { blurEnabled: true; blur: 1; blurMax: 64; autoPaddingEnabled: false }
    }
    Rectangle { anchors.fill: parent; color: "#b805070d" }
    Flickable {
        id: alan
        anchors { fill: parent; leftMargin: 88 * kok.o; rightMargin: 88 * kok.o; topMargin: 150 * kok.o; bottomMargin: 104 * kok.o }
        contentWidth: kok.yerlesim.sutun * kok.yerlesim.w; contentHeight: height; flickableDirection: Flickable.HorizontalFlick; clip: contentWidth > width + 1
        Behavior on contentX { NumberAnimation { duration: Tema.sure(180) } }
        Repeater {
            model: kok.satirlar
            Item {
                id: satir
                required property var modelData
                required property int index
                readonly property var u: modelData.u ?? null
                readonly property bool yanik: !kok.eslesen || (u ? kok.eslesen.includes(u.kimlik) : false)
                readonly property bool secili: u !== null && kok.secili?.kimlik === u.kimlik
                x: (kok.yerlesim.l[index]?.[0] ?? 0) * kok.yerlesim.w; y: (kok.yerlesim.l[index]?.[1] ?? 0) * kok.yerlesim.b
                width: kok.yerlesim.w - 12 * kok.o; height: kok.yerlesim.b
                opacity: yanik ? 1 : .14
                Behavior on opacity { NumberAnimation { duration: Tema.sure(120) } }
                Yazi { visible: !satir.u; anchors { left: parent.left; leftMargin: 10 * kok.o; bottom: parent.bottom } text: satir.modelData.harf; color: Tema.harf; font.pixelSize: 24 * kok.o; font.weight: Font.Bold }
                Rectangle { visible: satir.u !== null; anchors { fill: parent; topMargin: 1; bottomMargin: 1 } radius: 9 * kok.o; color: satir.secili ? "#ffffff" : fare.containsMouse ? "#29ffffff" : "transparent" }
                Kirigami.Icon { visible: satir.u !== null; id: s; x: 10 * kok.o; anchors.verticalCenter: parent.verticalCenter; width: Math.round(Math.min(28 * kok.o, parent.height - 6)); height: width; source: satir.u?.simge || "application-x-executable"; fallback: "application-x-executable" }
                Yazi { visible: satir.u !== null; anchors { left: s.right; leftMargin: 12 * kok.o; right: parent.right; rightMargin: 8 * kok.o; verticalCenter: parent.verticalCenter } text: satir.u?.ad ?? ""; color: satir.secili ? Tema.murekkep : Tema.yazi; font.pixelSize: 17 * kok.o }
                MouseArea { id: fare; enabled: satir.u !== null; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: kok.calistir(Depo.uygulama(satir.u), "") ; acceptedButtons: Qt.LeftButton | Qt.RightButton; onPressed: m => { if (m.button === Qt.RightButton) { kok.sec(satir.u) } } }
            }
        }
    }
    Yazi { visible: kok.satirlar.length === 0 || (kok.eslesen && kok.eslesen.length === 0); anchors.centerIn: parent; text: kok.eslesen ? "Bu adla bir uygulama yok." : "Gizlediğin uygulama yok."; font.pixelSize: 28 * kok.o; font.weight: Font.DemiBold }
    Row {
        anchors { left: parent.left; leftMargin: 96 * kok.o; bottom: parent.bottom; bottomMargin: 28 * kok.o }
        spacing: 12 * kok.o
        Repeater {
            model: kok.secili ? Depo.isler(kok.secili).map(i => i[0] === "#gizle" && kok.gizliler ? ["#goster", "Listeye geri al"] : i) : []
            Dugme { required property var modelData; required property int index; o: kok.o * .84; ana: index === 0; metin: modelData[1]; tus: index === 0 ? "Enter" : ""; onTiklandi: kok.calistir(kok.secili, modelData[0]) }
        }
    }
    Dugme {
        visible: Depo.gizli.length > 0 || kok.gizliler
        anchors { right: parent.right; rightMargin: 96 * kok.o; bottom: parent.bottom; bottomMargin: 28 * kok.o }
        o: kok.o * .84; metin: kok.gizliler ? "Görünenlere dön" : "Gizlediklerin (" + Depo.gizli.length + ")"
        onTiklandi: { kok.secili = null; kok.gizliler = !kok.gizliler }
    }
}
