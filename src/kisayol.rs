//! Genel kısayol: KGlobalAccel'e D-Bus üzerinden kaydolur. Tuş, Sistem Ayarları'ndan değiştirilebilir.
use ordered_stream::OrderedStreamExt;
use zbus::{MatchRule, MessageStream, block_on, connection::Connection};

const HIZMET: &str = "org.kde.kglobalaccel";
const EYLEM: &str = "ac";
/// Tek başına Meta (Qt::Key_Meta)
const META: i32 = 0x0100_0022;
/// Plasma'nın kendi başlatıcısı; Meta önceden onundur.
const PLASMA: [&str; 4] = ["plasmashell", "activate application launcher", "plasmashell", "Uygulama Başlatıcısını Etkinleştir"];

fn kimlik() -> Vec<&'static str> { vec![crate::KIMLIK, EYLEM, "Lobby", "Lobby'yi aç"] }

fn cagir<T, Y>(hat: &Connection, uye: &str, govde: T) -> zbus::Result<Y>
where T: serde::Serialize + zbus::zvariant::DynamicType, Y: serde::de::DeserializeOwned + zbus::zvariant::Type {
    let y = block_on(hat.call_method(Some(HIZMET), "/kglobalaccel", Some("org.kde.KGlobalAccel"), uye, &govde))?;
    y.body().deserialize::<Y>()
}

/// Kısayolu kaydeder ve basıldıkça `basildi` çağırır; dönmez.
pub fn dinle(basildi: impl Fn()) -> zbus::Result<()> {
    let hat = block_on(Connection::session())?;
    let hat = &hat;
    cagir::<_, ()>(hat, "doRegister", (kimlik(),))?;
    let bos: bool = cagir(hat, "isGlobalShortcutAvailable", (META, crate::KIMLIK))?;
    // 8: varsayılan değer. 2: etkinleştir; önceden seçilmiş tuş varsa o geçerli kalır.
    let _: Vec<i32> = cagir(hat, "setShortcut", (kimlik(), vec![META], 8u32))?;
    let _: Vec<i32> = cagir(hat, "setShortcut", (kimlik(), if bos { vec![META] } else { vec![] }, 2u32))?;
    let yol: zbus::OwnedObjectPath = cagir(hat, "getComponent", (crate::KIMLIK,))?;
    let kural = MatchRule::builder().msg_type(zbus::message::Type::Signal).interface("org.kde.kglobalaccel.Component").member("globalShortcutPressed").path(yol).build()?;
    let mut l = block_on(MessageStream::for_match_rule(kural, hat, None))?;
    while let Some(m) = block_on(l.next()) {
        if m?.body().deserialize::<(String, String, i64)>().is_ok_and(|(_, e, _)| e == EYLEM) { basildi(); }
    }
    Ok(())
}

/// Meta'yı Plasma'dan alır ya da ona geri verir. Plasma'nın öbür tuşlarına (Alt+F1) dokunmaz.
pub fn meta(al: bool) -> zbus::Result<bool> {
    let hat = &block_on(Connection::session())?;
    let mut p: Vec<i32> = cagir(hat, "shortcut", (PLASMA.to_vec(),))?;
    p.retain(|t| *t != META && *t != 0);
    if al {
        cagir::<_, ()>(hat, "setForeignShortcut", (PLASMA.to_vec(), p))?;
        cagir::<_, ()>(hat, "doRegister", (kimlik(),))?;
        // 4: önceki seçimi değil verileni kullan
        let y: Vec<i32> = cagir(hat, "setShortcut", (kimlik(), vec![META], 4u32 | 2))?;
        Ok(y.contains(&META))
    } else {
        let _: bool = cagir(hat, "unregister", (crate::KIMLIK, EYLEM))?;
        p.insert(0, META);
        cagir::<_, ()>(hat, "setForeignShortcut", (PLASMA.to_vec(), p))?;
        Ok(true)
    }
}
