//! KDE'nin kayıtları: ne sık açılıyor, son hangi dosyalar kullanıldı, masaüstünde hangi resim var. Hepsi salt okunur.
use rusqlite::{Connection, OpenFlags};
use std::{collections::HashMap, fs, path::{Path, PathBuf}};

#[derive(Default)]
pub struct Kullanim { pub uygulama: HashMap<String, f64>, pub dosya: Vec<(String, i64)> }

pub fn kullanim(veri: &Path) -> Kullanim { oku(&veri.join("kactivitymanagerd/resources/database")).unwrap_or_default() }

fn oku(y: &Path) -> rusqlite::Result<Kullanim> {
    let c = Connection::open_with_flags(y, OpenFlags::SQLITE_OPEN_READ_ONLY)?;
    c.busy_timeout(std::time::Duration::from_millis(200))?;
    let mut k = Kullanim::default();
    let mut s = c.prepare("select targettedResource, sum(cachedScore) from ResourceScoreCache where targettedResource like 'applications:%' group by 1")?;
    for r in s.query_map([], |r| Ok((r.get::<_, String>(0)?, r.get::<_, f64>(1)?)))?.flatten() {
        k.uygulama.insert(r.0.trim_start_matches("applications:").trim_end_matches(".desktop").into(), r.1);
    }
    let mut s = c.prepare("select targettedResource, max(lastUpdate) m from ResourceScoreCache where targettedResource like '/%' group by 1 order by m desc limit 400")?;
    k.dosya = s.query_map([], |r| Ok((r.get(0)?, r.get(1)?)))?.flatten().collect();
    Ok(k)
}

/// Masaüstündeki duvar kâğıdı: (resim ya da video, video ise kapağı)
pub fn duvar(ayar: &Path) -> Option<(PathBuf, Option<PathBuf>)> {
    duvar_coz(&fs::read_to_string(ayar.join("plasma-org.kde.plasma.desktop-appletsrc")).ok()?)
}
fn duvar_coz(s: &str) -> Option<(PathBuf, Option<PathBuf>)> {
    let mut b: HashMap<&str, HashMap<&str, &str>> = HashMap::new();
    let mut ad = "";
    for l in s.lines() { if l.starts_with('[') { ad = l.trim(); } else if let Some((k, v)) = l.split_once('=') { b.entry(ad).or_default().insert(k, v); } }
    let ek = b.iter().filter(|(k, v)| k.matches('[').count() == 2 && k.starts_with("[Containments]") && v.get("plugin").is_some_and(|p| *p == "org.kde.plasma.folder" || *p == "org.kde.desktopcontainment"))
        .max_by_key(|(_, v)| v.get("lastScreen") == Some(&"0"))?;
    let e = *ek.1.get("wallpaperplugin")?;
    let g = b.get(format!("{}[Wallpaper][{e}][General]", ek.0).as_str())?;
    let yol = |s: &str| PathBuf::from(coz_adres(s));
    if let Some(o) = g.get("Oynat") {
        // Vantage'ın canlı duvar kâğıdı
        let v: serde_json::Value = serde_json::from_str(&o.replace("\\\\", "\\")).ok()?;
        let i = &v["ogeler"][0]; let y = yol(i["yol"].as_str()?);
        let kapak = y.parent()?.parent()?.join("onizleme").join(format!("{}.jpg", i["id"].as_str().unwrap_or("")));
        return y.is_file().then(|| (y, kapak.is_file().then_some(kapak)));
    }
    let y = yol(g.get("Image")?);
    if y.is_file() { return Some((y, None)); }
    // Plasma'nın çok boyutlu paketi
    let mut l: Vec<_> = fs::read_dir(y.join("contents/images")).ok()?.flatten().map(|e| e.path()).collect();
    l.sort_by_key(|p| fs::metadata(p).map_or(0, |m| m.len()));
    l.pop().map(|y| (y, None))
}
fn coz_adres(s: &str) -> String {
    let Some(s) = s.strip_prefix("file://") else { return s.into() };
    let (b, mut c, mut i) = (s.as_bytes(), vec![], 0);
    while i < b.len() {
        if b[i] == b'%' && let Some(h) = s.get(i + 1..i + 3).and_then(|h| u8::from_str_radix(h, 16).ok()) { c.push(h); i += 3; } else { c.push(b[i]); i += 1; }
    }
    String::from_utf8_lossy(&c).into_owned()
}

#[cfg(test)]
mod testler {
    use super::*;
    #[test]
    fn duvar_resmi() {
        let y = std::env::temp_dir().join(format!("lobby duvar {}.jpg", std::process::id())); fs::write(&y, "x").unwrap();
        let a = y.to_string_lossy().replace(' ', "%20");
        let s = format!("[Containments][5]\nplugin=org.kde.panel\nwallpaperplugin=org.kde.image\n[Containments][1]\nlastScreen=0\nplugin=org.kde.plasma.folder\nwallpaperplugin=org.kde.image\n[Containments][1][Wallpaper][org.kde.image][General]\nImage=file://{a}\n");
        assert_eq!(duvar_coz(&s), Some((y.clone(), None)));
        assert_eq!(duvar_coz("[Containments][1]\nplugin=x\n"), None);
        fs::remove_file(y).unwrap();
    }
}
