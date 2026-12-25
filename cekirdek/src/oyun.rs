//! Oyun kitaplıkları: Steam ve Heroic (Epic, GOG, Amazon, elle eklenenler). Yalnız diskten okur, ağa çıkmaz.
use serde::Serialize;
use serde_json::Value;
use sha2::{Digest, Sha256};
use std::{collections::{HashMap, HashSet}, fs, path::{Path, PathBuf}};

#[derive(Clone, Debug, Default, PartialEq, Serialize)]
pub struct Oyun {
    pub kimlik: String,
    pub ad: String,
    pub yer: String,
    pub kurulu: bool,
    /// Son oynanma, saniye
    pub son: i64,
    /// Toplam oynanma, dakika
    pub sure: u64,
    /// Dik kapak; yoksa yatay resim
    pub kapak: String,
    pub genis: String,
    #[serde(skip)] pub adres: String,
    #[serde(skip)] pub kitaplik: String,
}

// ---- Valve'ın metin biçimi ----
#[derive(Debug, Default, PartialEq)]
pub struct Vdf { pub deger: String, pub alt: Vec<(String, Vdf)> }
impl Vdf {
    pub fn coz(s: &str) -> Vdf {
        let mut yigin = vec![(String::new(), Vdf::default())];
        let mut anahtar: Option<String> = None;
        let mut h = s.chars().peekable();
        while let Some(c) = h.next() {
            match c {
                '"' => {
                    let mut m = String::new();
                    while let Some(c) = h.next() { match c { '"' => break, '\\' => m.extend(h.next()), c => m.push(c) } }
                    match anahtar.take() { None => anahtar = Some(m), Some(k) => yigin.last_mut().unwrap().1.alt.push((k, Vdf { deger: m, alt: vec![] })) }
                }
                '{' => { if yigin.len() > 60 { break; } yigin.push((anahtar.take().unwrap_or_default(), Vdf::default())) }
                '}' if yigin.len() > 1 => { let (k, v) = yigin.pop().unwrap(); yigin.last_mut().unwrap().1.alt.push((k, v)); }
                '/' if h.peek() == Some(&'/') => while h.next_if(|c| *c != '\n').is_some() {},
                _ => {}
            }
        }
        while yigin.len() > 1 { let (k, v) = yigin.pop().unwrap(); yigin.last_mut().unwrap().1.alt.push((k, v)); }
        yigin.pop().unwrap().1
    }
    pub fn al(&self, yol: &[&str]) -> Option<&Vdf> {
        yol.iter().try_fold(self, |v, k| v.alt.iter().find(|(a, _)| a.eq_ignore_ascii_case(k)).map(|(_, v)| v))
    }
    fn yazi(&self, k: &str) -> &str { self.al(&[k]).map_or("", |v| &v.deger) }
}

fn oku(y: &Path) -> String { fs::read(y).map(|b| String::from_utf8_lossy(&b).into_owned()).unwrap_or_default() }

/// Steam'in ikili bilgi dosyasından istenen oyunların adı ve türü.
fn appinfo(b: &[u8], istenen: &HashSet<u32>) -> HashMap<u32, (String, String)> {
    let u32_ = |i: usize| b.get(i..i + 4).map(|x| u32::from_le_bytes(x.try_into().unwrap()));
    let mut l = HashMap::new();
    let Some(sihir) = u32_(0) else { return l };
    // v28: anahtarlar yerinde. v29: anahtarlar dosyanın sonundaki tabloda.
    let mut tablo: Vec<&[u8]> = vec![];
    let mut i = 8;
    if sihir == 0x0756_4429 {
        let Some(t) = b.get(8..16).map(|x| u64::from_le_bytes(x.try_into().unwrap()) as usize) else { return l };
        let Some(n) = u32_(t) else { return l };
        tablo = b.get(t + 4..).unwrap_or_default().split(|c| *c == 0).take(n as usize).collect();
        i = 16;
    } else if sihir != 0x0756_4428 { return l; }
    while let (Some(id), Some(boy)) = (u32_(i), u32_(i + 4)) {
        if id == 0 { break; }
        let son = i.saturating_add(8).saturating_add(boy as usize);
        if istenen.contains(&id) && let Some(v) = b.get(i + 68..son) {
            let (mut ad, mut tur) = (String::new(), String::new());
            ikili(v, &tablo, &mut |yol, d| match yol { ["appinfo", "common", "name"] => ad = d.into(), ["appinfo", "common", "type"] => tur = d.to_lowercase(), _ => {} });
            l.insert(id, (ad, tur));
        }
        if son <= i { break; }
        i = son;
    }
    l
}
fn ikili(b: &[u8], tablo: &[&[u8]], f: &mut impl FnMut(&[&str], &str)) {
    let (mut i, mut yol): (usize, Vec<&str>) = (0, vec![]);
    let yazi = |i: &mut usize| -> Option<&str> { let s = b.get(*i..)?; let n = s.iter().position(|c| *c == 0)?; *i += n + 1; std::str::from_utf8(&s[..n]).ok().or(Some("")) };
    while let Some(t) = b.get(i).copied() {
        i += 1;
        if t == 8 { if yol.pop().is_none() || yol.is_empty() { return; } continue; }
        let k = if tablo.is_empty() { yazi(&mut i) } else {
            let n = b.get(i..i + 4).map(|x| u32::from_le_bytes(x.try_into().unwrap()) as usize); i += 4;
            n.and_then(|n| tablo.get(n)).and_then(|s| std::str::from_utf8(s).ok())
        };
        let Some(k) = k else { return };
        match t {
            0 => yol.push(k),
            1 => { let Some(d) = yazi(&mut i) else { return }; yol.push(k); f(&yol, d); yol.pop(); }
            2 | 3 | 4 | 6 => i += 4,
            7 | 10 => i += 8,
            _ => return,
        }
    }
}

fn resim(d: &Path, adlar: &[&str]) -> String {
    let mut yerler = vec![d.to_path_buf()];
    yerler.extend(fs::read_dir(d).into_iter().flatten().flatten().map(|e| e.path()).filter(|p| p.is_dir()));
    adlar.iter().find_map(|a| yerler.iter().map(|y| y.join(a)).find(|y| y.is_file())).map_or(String::new(), |y| y.to_string_lossy().into())
}

pub fn steam(kok: &Path) -> Vec<Oyun> {
    let mut l: HashMap<u32, Oyun> = HashMap::new();
    let mut kitapliklar = vec![kok.to_path_buf()];
    let v = Vdf::coz(&oku(&kok.join("steamapps/libraryfolders.vdf")));
    if let Some(k) = v.al(&["libraryfolders"]) { for (_, k) in &k.alt { let y = PathBuf::from(k.yazi("path")); if !y.as_os_str().is_empty() && !kitapliklar.contains(&y) { kitapliklar.push(y); } } }
    for k in &kitapliklar {
        for e in fs::read_dir(k.join("steamapps")).into_iter().flatten().flatten() {
            let a = e.file_name(); let a = a.to_string_lossy();
            if !(a.starts_with("appmanifest_") && a.ends_with(".acf")) { continue; }
            let v = Vdf::coz(&oku(&e.path()));
            let Some(v) = v.al(&["AppState"]) else { continue };
            let Ok(id) = v.yazi("appid").parse::<u32>() else { continue };
            // Bit 2: tamamen kurulu
            let kurulu = v.yazi("StateFlags").parse::<u32>().is_ok_and(|f| f & 4 != 0);
            let klasor = k.join("steamapps/common").join(v.yazi("installdir"));
            l.insert(id, Oyun { ad: v.yazi("name").into(), kurulu, son: v.yazi("LastPlayed").parse().unwrap_or(0), kitaplik: klasor.to_string_lossy().into(), ..Default::default() });
        }
    }
    for e in fs::read_dir(kok.join("userdata")).into_iter().flatten().flatten() {
        let v = Vdf::coz(&oku(&e.path().join("config/localconfig.vdf")));
        let Some(a) = v.al(&["UserLocalConfigStore", "Software", "Valve", "Steam", "apps"]) else { continue };
        for (id, a) in &a.alt {
            let (Ok(id), son) = (id.parse::<u32>(), a.yazi("LastPlayed").parse::<i64>().unwrap_or(0)) else { continue };
            if son <= 0 && !l.contains_key(&id) { continue; }
            let o = l.entry(id).or_default();
            o.son = o.son.max(son); o.sure += a.yazi("Playtime").parse::<u64>().unwrap_or(0);
        }
    }
    let bilgi = fs::read(kok.join("appcache/appinfo.vdf")).map(|b| appinfo(&b, &l.keys().copied().collect())).unwrap_or_default();
    l.into_iter().filter_map(|(id, mut o)| {
        if let Some((ad, tur)) = bilgi.get(&id) {
            // Proton, çalışma ortamı ve sunucular oyun değildir.
            if !matches!(tur.as_str(), "game" | "demo" | "beta" | "") { return None; }
            if !ad.is_empty() { o.ad = ad.clone(); }
        } else if o.ad.starts_with("Proton") || o.ad.starts_with("Steam Linux Runtime") || o.ad.starts_with("Steamworks") { return None; }
        if o.ad.is_empty() { return None; }
        let d = kok.join("appcache/librarycache").join(id.to_string());
        o.kapak = resim(&d, &["library_600x900.jpg", "library_600x900_2x.jpg", "library_capsule.jpg", "header.jpg", "library_header.jpg"]);
        o.genis = resim(&d, &["library_hero.jpg", "library_hero_2x.jpg", "header.jpg", "library_600x900.jpg"]);
        o.adres = format!("steam://{}/{id}", if o.kurulu { "rungameid" } else { "install" });
        o.kimlik = format!("steam:{id}"); o.yer = "Steam".into();
        Some(o)
    }).collect()
}

fn ozet(s: &str) -> String { Sha256::digest(s.as_bytes()).iter().map(|b| format!("{b:02x}")).collect() }

/// Heroic resimleri adresin özetiyle saklar; boyut ekleri sürüme göre değişir.
fn heroic_resmi(d: &Path, adresler: &[&str]) -> String {
    for a in adresler.iter().filter(|a| !a.is_empty()) {
        if let Some(y) = a.strip_prefix("file://") { if Path::new(y).is_file() { return y.into(); } }
        for ek in ["", "?h=800&resize=1&w=600", "?h=400&resize=1&w=300"] {
            let y = d.join(ozet(&format!("{a}{ek}")));
            if y.is_file() { return y.to_string_lossy().into(); }
        }
    }
    String::new()
}
/// Resim başına en büyük kopya geniş arka plan olur.
pub fn heroic(kok: &Path) -> Vec<Oyun> {
    let json = |y: &str| serde_json::from_str::<Value>(&oku(&kok.join(y))).unwrap_or_default();
    let (zaman, resimler) = (json("store/timestamp.json"), kok.join("images-cache"));
    let mut l = vec![];
    for (dosya, alan, tur) in [("store_cache/legendary_library.json", "library", "legendary"), ("store_cache/gog_library.json", "games", "gog"), ("store_cache/nile_library.json", "library", "nile"), ("sideload_apps/library.json", "games", "sideload")] {
        let v = json(dosya);
        for g in v[alan].as_array().into_iter().flatten() {
            let y = |k: &str| g[k].as_str().unwrap_or("");
            let id = y("app_name");
            if id.is_empty() || y("title").is_empty() || g["install"]["is_dlc"] == true || id == "gog-redist" { continue; }
            let kurulu = g["is_installed"] == true || tur == "sideload";
            let z = &zaman[id];
            let kapak = heroic_resmi(&resimler, &[y("art_square"), y("art_cover")]);
            let genis = heroic_resmi(&resimler, &[y("art_background"), y("art_cover"), y("art_square")]);
            l.push(Oyun {
                kimlik: format!("heroic:{id}"), ad: y("title").into(), kurulu, yer: "Heroic".into(),
                son: z["lastPlayed"].as_str().map_or(0, iso), sure: z["totalPlayed"].as_f64().unwrap_or(0.0) as u64,
                genis: if genis.is_empty() { kapak.clone() } else { genis }, kapak,
                adres: format!("heroic://launch?appName={id}&runner={tur}"), kitaplik: g["install"]["install_path"].as_str().unwrap_or("").into(),
            });
        }
    }
    l
}
/// "2026-12-01T18:20:05.123Z" → saniye
fn iso(s: &str) -> i64 {
    let r: Vec<i64> = s.split(|c: char| !c.is_ascii_digit()).filter_map(|p| p.parse().ok()).collect();
    let [y, a, g, sa, dk, sn, ..] = r[..] else { return 0 };
    let (y, a) = if a <= 2 { (y - 1, a + 9) } else { (y, a - 3) };
    let cag = y.div_euclid(400); let yc = y.rem_euclid(400);
    (cag * 146_097 + yc * 365 + yc / 4 - yc / 100 + (153 * a + 2) / 5 + g - 1 - 719_468) * 86400 + sa * 3600 + dk * 60 + sn
}

/// Kurulular önce, sonra en son oynanan.
pub fn hepsi(ev: &Path) -> Vec<Oyun> {
    let steam_kok = [".local/share/Steam", ".steam/steam", ".var/app/com.valvesoftware.Steam/.local/share/Steam"].iter().map(|y| ev.join(y)).find(|y| y.join("steamapps").is_dir());
    let mut l = steam_kok.map(|k| steam(&k)).unwrap_or_default();
    for y in [".config/heroic", ".var/app/com.heroicgameslauncher.hgl/config/heroic"] { if ev.join(y).is_dir() { l.extend(heroic(&ev.join(y))); break; } }
    l.sort_by_key(|o| (!o.kurulu, -o.son, crate::ara::siralama(&o.ad)));
    l
}

#[cfg(test)]
mod testler {
    use super::*;
    #[test]
    fn vdf() {
        let v = Vdf::coz("\"a\"\n{\n \"B\" \"1 \\\"x\\\"\" // not\n \"c\" { \"d\" \"2\" }\n}");
        assert_eq!(v.al(&["A", "b"]).unwrap().deger, "1 \"x\"");
        assert_eq!(v.al(&["a", "c", "d"]).unwrap().deger, "2");
        assert_eq!(Vdf::coz("}}}\"a\" {").alt.len(), 1);
        Vdf::coz(&"\"a\"{".repeat(100_000));
    }
    #[test]
    fn zaman() { assert_eq!(iso("2026-12-25T00:00:01.5Z"), 1_798_156_801); assert_eq!(iso("bozuk"), 0); }
    #[test]
    fn ikili_bilgi() {
        // v28: tek oyun, anahtarlar yerinde
        let govde: Vec<u8> = [&b"\0appinfo\0\0common\0\x01name\0Oyun\0\x01type\0Game\0"[..], &[2], b"x\0", &[1, 0, 0, 0, 8, 8, 8]].concat();
        let mut b = [0x0756_4428u32.to_le_bytes(), 1u32.to_le_bytes(), 730u32.to_le_bytes(), (60 + govde.len() as u32).to_le_bytes()].concat();
        b.extend([0; 60]); b.extend(&govde); b.extend([0; 4]);
        assert_eq!(appinfo(&b, &HashSet::from([730]))[&730], ("Oyun".to_string(), "game".to_string()));
        for n in 0..b.len() { appinfo(&b[..n], &HashSet::from([730])); }
    }
}
