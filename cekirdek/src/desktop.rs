//! .desktop dosyaları: kurulu uygulamalar ve sistem ayarı sayfaları.
use serde::Serialize;
use std::{collections::{HashMap, HashSet}, fs, path::{Path, PathBuf}};

#[derive(Clone, Debug, Default, Serialize)]
pub struct Eylem { pub kimlik: String, pub ad: String }

#[derive(Clone, Debug, Default, Serialize)]
pub struct Uygulama {
    pub kimlik: String,
    pub ad: String,
    pub aciklama: String,
    pub simge: String,
    pub eylemler: Vec<Eylem>,
    /// Sistem Ayarları'nın bir sayfası mı
    pub ayar: bool,
    /// Steam ya da Heroic'in oyun kısayolu mu (oyun rafında zaten var)
    pub oyun: bool,
    #[serde(skip)] pub anahtar: String,
    #[serde(skip)] pub yol: PathBuf,
}

type Bolumler = HashMap<String, HashMap<String, String>>;

fn bolumler(s: &str) -> Bolumler {
    let (mut b, mut ad) = (Bolumler::new(), String::new());
    for l in s.lines().map(str::trim) {
        if l.starts_with('#') { continue; }
        if let Some(a) = l.strip_prefix('[').and_then(|l| l.strip_suffix(']')) { ad = a.to_string(); }
        else if let Some((k, v)) = l.split_once('=') { b.entry(ad.clone()).or_default().insert(k.trim().into(), kacis(v.trim())); }
    }
    b
}
fn kacis(s: &str) -> String {
    if !s.contains('\\') { return s.into(); }
    let (mut c, mut h) = (String::new(), s.chars());
    while let Some(x) = h.next() {
        if x != '\\' { c.push(x); continue; }
        match h.next() { Some('s') => c.push(' '), Some('n') => c.push('\n'), Some('t') => c.push('\t'), Some('r') => {} Some(y) => { if y != '\\' && y != ';' { c.push('\\'); } c.push(y) } None => {} }
    }
    c
}
fn yerel<'a>(b: &'a HashMap<String, String>, k: &str, dil: &str) -> &'a str {
    b.get(&format!("{k}[{dil}]")).or_else(|| b.get(k)).map_or("", |s| s.as_str())
}

pub fn dil() -> String {
    ["LC_ALL", "LC_MESSAGES", "LANG"].iter().filter_map(|k| std::env::var(k).ok()).find(|s| !s.is_empty()).and_then(|s| s.get(..2).map(str::to_string)).unwrap_or_else(|| "tr".into())
}

/// Görünmemesi gereken dosya için `None`.
pub fn coz(kimlik: &str, yol: &Path, s: &str, dil: &str) -> Option<Uygulama> {
    let b = bolumler(s);
    let g = b.get("Desktop Entry")?;
    let var = |k: &str| g.get(k).map_or("", |s| s.as_str());
    if var("Type") != "Application" || var("Hidden") == "true" { return None; }
    let calistir = var("Exec");
    let ayar = var("NoDisplay") == "true" && kimlik.starts_with("kcm_");
    if var("NoDisplay") == "true" && !ayar { return None; }
    let kde = |k: &str| var(k).split(';').any(|x| x == "KDE");
    if (!var("OnlyShowIn").is_empty() && !kde("OnlyShowIn")) || kde("NotShowIn") { return None; }
    if calistir.is_empty() && var("DBusActivatable") != "true" { return None; }
    let dene = var("TryExec");
    if !dene.is_empty() && !bulunur(dene) { return None; }
    let ad = yerel(g, "Name", dil);
    if ad.is_empty() { return None; }
    let (genel, yorum) = (yerel(g, "GenericName", dil), yerel(g, "Comment", dil));
    let eylemler = var("Actions").split(';').filter_map(|k| {
        let e = b.get(&format!("Desktop Action {k}"))?;
        (!e.get("Exec").map_or("", |s| s.as_str()).is_empty()).then(|| Eylem { kimlik: k.into(), ad: yerel(e, "Name", dil).into() })
    }).take(4).collect();
    Some(Uygulama {
        kimlik: kimlik.into(), ad: ad.into(),
        aciklama: if genel.is_empty() || genel == ad { yorum } else { genel }.into(),
        simge: var("Icon").into(), eylemler, ayar,
        oyun: calistir.contains("steam://rungameid/") || calistir.contains("heroic://launch"),
        anahtar: format!("{genel} {yorum} {} {} {}", yerel(g, "Keywords", dil).replace(';', " "), var("Name"), kimlik.rsplit('.').next().unwrap_or("")),
        yol: yol.into(),
    })
}

fn bulunur(k: &str) -> bool {
    if k.starts_with('/') { return Path::new(k).exists(); }
    std::env::var_os("PATH").is_some_and(|p| std::env::split_paths(&p).any(|d| d.join(k).is_file()))
}

pub fn klasorler() -> Vec<PathBuf> {
    let ev = PathBuf::from(std::env::var_os("HOME").unwrap_or_default());
    let mut l = vec![std::env::var_os("XDG_DATA_HOME").filter(|s| !s.is_empty()).map_or_else(|| ev.join(".local/share"), PathBuf::from)];
    let s = std::env::var("XDG_DATA_DIRS").ok().filter(|s| !s.is_empty()).unwrap_or_else(|| "/usr/local/share:/usr/share".into());
    l.extend(s.split(':').filter(|s| !s.is_empty()).map(PathBuf::from));
    l.into_iter().map(|p| p.join("applications")).collect()
}

fn gez(kok: &Path, d: &Path, derin: u8, f: &mut impl FnMut(String, PathBuf)) {
    for e in fs::read_dir(d).into_iter().flatten().flatten() {
        let y = e.path();
        if y.is_dir() { if derin > 0 { gez(kok, &y, derin - 1, f); } }
        else if let Some(k) = y.strip_prefix(kok).ok().and_then(|k| k.to_str()).and_then(|k| k.strip_suffix(".desktop")) { f(k.replace('/', "-"), y.clone()); }
    }
}

/// Aynı kimlik birden çok yerdeyse ilk klasördeki geçerlidir (kullanıcının klasörü önce gelir).
pub fn tara(klasorler: &[PathBuf], dil: &str) -> Vec<Uygulama> {
    let (mut gorulen, mut l) = (HashSet::new(), vec![]);
    for k in klasorler {
        gez(k, k, 3, &mut |kimlik, yol| {
            if !gorulen.insert(kimlik.clone()) { return; }
            if let Some(u) = fs::read(&yol).ok().and_then(|s| coz(&kimlik, &yol, &String::from_utf8_lossy(&s), dil)) { l.push(u); }
        });
    }
    l.sort_by_key(|u| crate::ara::siralama(&u.ad));
    l
}

/// Klasörlerden biri değiştiyse liste yeniden okunur.
pub fn damga(klasorler: &[PathBuf]) -> u64 {
    klasorler.iter().filter_map(|k| fs::metadata(k).ok()?.modified().ok()?.duration_since(std::time::UNIX_EPOCH).ok()).map(|d| d.as_millis() as u64).fold(0, |a, b| a.wrapping_mul(31).wrapping_add(b))
}

/// Eylemin komutu; dosya ve adres yer tutucuları atılır.
pub fn eylem_komutu(yol: &Path, eylem: &str) -> Option<Vec<String>> {
    let b = bolumler(&String::from_utf8_lossy(&fs::read(yol).ok()?));
    let l = ayir(b.get(&format!("Desktop Action {eylem}"))?.get("Exec")?);
    (!l.is_empty()).then_some(l)
}
pub fn ayir(s: &str) -> Vec<String> {
    let (mut l, mut p, mut tirnak, mut dolu) = (vec![], String::new(), false, false);
    let mut h = s.chars();
    while let Some(c) = h.next() {
        match c {
            '"' => { tirnak = !tirnak; dolu = true; }
            '\\' if tirnak => p.extend(h.next()),
            c if c.is_whitespace() && !tirnak => { if dolu { l.push(std::mem::take(&mut p)); dolu = false; } }
            c => { p.push(c); dolu = true; }
        }
    }
    if dolu { l.push(p); }
    l.into_iter().filter(|x| !(x.len() == 2 && x.starts_with('%') && x != "%%")).map(|x| x.replace("%%", "%")).collect()
}

#[cfg(test)]
mod testler {
    use super::*;
    const S: &str = "[Desktop Entry]\nType=Application\nName=Files\nName[tr]=Dosyalar\nGenericName[tr]=Dosya yöneticisi\nExec=\"/bin/true\" %U\nIcon=x\nActions=yeni;bos;\nKeywords[tr]=klasör;gez;\n[Desktop Action yeni]\nName[tr]=Yeni pencere\nName=New\nExec=dolphin --new \"bir iki\" %u\n[Desktop Action bos]\nName=B\n";
    #[test]
    fn okur() {
        let u = coz("org.kde.dolphin", Path::new("/x"), S, "tr").unwrap();
        assert_eq!((u.ad.as_str(), u.aciklama.as_str(), u.eylemler.len()), ("Dosyalar", "Dosya yöneticisi", 1));
        assert!(u.anahtar.contains("klasör") && u.anahtar.contains("dolphin") && u.anahtar.contains("Files"));
        assert_eq!(coz("a", Path::new("/x"), S, "de").unwrap().ad, "Files");
    }
    #[test]
    fn gizlenenler() {
        for ek in ["NoDisplay=true", "Hidden=true", "OnlyShowIn=GNOME;", "NotShowIn=KDE;", "TryExec=/yok/boyle"] {
            assert!(coz("a", Path::new("/x"), &S.replace("Icon=x", ek), "tr").is_none(), "{ek}");
        }
        assert!(coz("kcm_kwin", Path::new("/x"), &S.replace("Icon=x", "NoDisplay=true"), "tr").unwrap().ayar);
    }
    #[test]
    fn komut() {
        assert_eq!(ayir("env A=1 \"/bir yol/x\" %U --a=%%"), ["env", "A=1", "/bir yol/x", "--a=%"]);
        assert_eq!(ayir("x \"\" y"), ["x", "", "y"]);
    }
}
