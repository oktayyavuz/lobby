import QtQuick
import org.kde.taskmanager as TM

// Açık pencereler, son kullanılandan başlayarak.
Item {
    id: kok
    property bool acik: false
    readonly property int sayi: model.count
    visible: false
    function liste() {
        const l = []
        for (let i = 0; i < tekrar.count; i++) { const e = tekrar.itemAt(i); if (e?.gecerli) l.push(e.oge()) }
        return l.sort((a, b) => b.son - a.son)
    }
    function bul(k) { for (let i = 0; i < tekrar.count; i++) if (tekrar.itemAt(i)?.kimlik === k) return model.makeModelIndex(i); return null }
    function gec(k) { const i = bul(k); if (i) model.requestActivate(i) }
    function kapat(k) { const i = bul(k); if (i) model.requestClose(i) }
    TM.VirtualDesktopInfo { id: masaustu }
    TM.ActivityInfo { id: etkinlik }
    TM.TasksModel { id: model; groupMode: TM.TasksModel.GroupDisabled; sortMode: TM.TasksModel.SortLastActivated; filterByActivity: true; activity: etkinlik.currentActivity }
    Repeater {
        id: tekrar
        model: model
        Item {
            required property var model
            readonly property string kimlik: String(model.WinIdList?.[0] ?? "")
            readonly property bool gecerli: kimlik !== "" && model.IsWindow === true && !model.SkipTaskbar
            function oge() {
                const g = model.Geometry, simdi = Date.now() / 1000
                // KDE yalnız saati tutar, günü tutmaz: gelecekte görünen, dünden kalmadır.
                let z = model.LastActivated ? Number(model.LastActivated) / 1000 : 0
                if (!(z > 0)) z = simdi - 3600; else if (z > simdi + 60) z -= 86400
                return { t: "pencere", kimlik: kimlik, ad: model.display || model.AppName, prog: model.AppName || "", simge: model.decoration, son: z, oran: g?.width > 0 && g?.height > 0 ? g.width / g.height : 1.6, kucuk: model.IsMinimized === true }
            }
        }
    }
}
