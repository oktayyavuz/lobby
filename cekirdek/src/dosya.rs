//! Son kullanılan dosyalar, ev klasöründe ad araması ve küçük resimler.
use md5::{Digest, Md5};
use serde::Serialize;
use std::{collections::HashSet, fs, path::{Path, PathBuf}, process::{Command, Stdio}, time::UNIX_EPOCH};

#[derive(Clone, Debug, Default, PartialEq, Serialize)]
pub struct Dosya {
    pub kimlik: String,
    pub ad: String,
    /// Bulunduğu klasörün adı
    pub yer: String,
    /// resim, video, ses, belge, kod, arsiv, klasor, proje, diger
    pub cesit: String,
    pub son: i64,
    pub resim: String,
}

pub fn cesit(y: &Path) -> &'static str {
    let u = y.extension().and_then(|u| u.to_str()).unwrap_or("").to_lowercase();
    match u.as_str() {
        "png" | "jpg" | "jpeg" | "webp" | "gif" | "bmp" | "svg" | "avif" | "heic" | "tif" | "tiff" => "resim",
        "mp4" | "mkv" | "webm" | "mov" | "avi" | "m4v" | "ts" | "flv" => "video",
        "mp3" | "flac" | "ogg" | "opus" | "wav" | "m4a" | "aac" => "ses",
        "pdf" | "doc" | "docx" | "odt" | "xls" | "xlsx" | "ods" | "ppt" | "pptx" | "odp" | "txt" | "md" | "epub" | "csv" | "rtf" => "belge",
        "rs" | "js" | "mjs" | "jsx" | "tsx" | "py" | "qml" | "html" | "css" | "json" | "toml" | "yml" | "yaml" | "sh" | "php" | "c" | "cpp" | "h" | "go" | "java" | "kt" | "sql" | "xml" => "kod",
        "zip" | "rar" | "7z" | "gz" | "xz" | "zst" | "tar" | "iso" | "deb" | "rpm" | "apk" => "arsiv",
        _ => "diger",
    }
}
pub fn kur(y: &Path, son: i64) -> Dosya {
    let klasor = y.is_dir();
    let c = if !klasor { cesit(y) } else if y.join(".git").exists() { "proje" } else { "klasor" };
    Dosya {
        kimlik: y.to_string_lossy().into(), ad: y.file_name().map_or(String::new(), |a| a.to_string_lossy().into()),
        yer: y.parent().and_then(|p| p.file_name()).map_or("/".into(), |a| a.to_string_lossy().into()),
        cesit: c.into(), son, resim: if c == "resim" { y.to_string_lossy().into() } else { hazir_kucuk(y).unwrap_or_default() },
    }
}

/// Dosya adresi: Freedesktop küçük resimleri bunun MD5'iyle saklanır.
pub fn adres(y: &Path) -> String {
    use std::os::unix::ffi::OsStrExt;
    y.as_os_str().as_bytes().iter().fold(String::from("file://"), |mut s, b| {
        if b.is_ascii_alphanumeric() || b"/-_.~!$&'()*+,;=:@".contains(b) { s.push(*b as char) } else { s += &format!("%{b:02X}") }
        s
    })
}
fn onbellek() -> PathBuf {
    std::env::var_os("XDG_CACHE_HOME").filter(|s| !s.is_empty()).map_or_else(|| PathBuf::from(std::env::var_os("HOME").unwrap_or_default()).join(".cache"), PathBuf::from)
}
fn md5(s: &str) -> String { Md5::digest(s.as_bytes()).iter().map(|b| format!("{b:02x}")).collect() }
fn yeni_mi(kucuk: &Path, asil: &Path) -> bool {
    let z = |y: &Path| fs::metadata(y).and_then(|m| m.modified()).ok();
    matches!((z(kucuk), z(asil)), (Some(k), Some(a)) if k >= a)
}
fn hazir_kucuk(y: &Path) -> Option<String> {
    let (o, m) = (onbellek(), md5(&adres(y)));
    let mut l: Vec<PathBuf> = ["xx-large", "x-large", "large"].iter().map(|b| o.join("thumbnails").join(b).join(format!("{m}.png"))).collect();
    l.insert(0, o.join("lobby/kucuk").join(format!("{m}.jpg")));
    l.into_iter().find(|k| yeni_mi(k, y)).map(|k| k.to_string_lossy().into())
}
/// Video ve PDF için küçük resim yoksa üretir.
pub fn kucuk_uret(y: &Path) -> Option<String> {
    if let Some(k) = hazir_kucuk(y) { return Some(k); }
    let d = onbellek().join("lobby/kucuk");
    fs::create_dir_all(&d).ok()?;
    let m = md5(&adres(y));
    let (hedef, gecici) = (d.join(format!("{m}.jpg")), d.join(format!("{m}.{}.jpg", std::process::id())));
    let calis = |c: &mut Command| c.stdin(Stdio::null()).stdout(Stdio::null()).stderr(Stdio::null()).status().is_ok_and(|s| s.success());
    let oldu = match cesit(y) {
        "video" => ["3", "0"].iter().any(|an| calis(Command::new("timeout").args(["12", "ffmpeg", "-y", "-v", "error", "-ss", an, "-i"]).arg(y).args(["-frames:v", "1", "-vf", "scale=720:-2", "-q:v", "4", "-update", "1"]).arg(&gecici)) && gecici.exists()),
        "belge" if y.extension().is_some_and(|u| u.eq_ignore_ascii_case("pdf")) => calis(Command::new("timeout").args(["12", "pdftoppm", "-f", "1", "-l", "1", "-singlefile", "-jpeg", "-scale-to", "720"]).arg(y).arg(gecici.with_extension(""))),
        _ => false,
    };
    if oldu && fs::rename(&gecici, &hedef).is_ok() { Some(hedef.to_string_lossy().into()) } else { let _ = fs::remove_file(gecici); None }
}

const ATLA: [&str; 16] = ["Sdk", "go", "fvm", "Games", "bin", "node_modules", "target", "dist", "build", "__pycache__", "venv", "vendor", "site-packages", "steamapps", "drive_c", "snap"];
const EN_COK: usize = 150_000;

/// Ev klasöründeki adların listesi. Gizli klasörlere ve derleme artıklarına girmez, bağlantıları izlemez.
#[derive(Default)]
pub struct Dizin { l: Vec<(String, PathBuf)> }
impl Dizin {
    pub fn tara(ev: &Path) -> Dizin {
        let (mut l, mut sira) = (vec![], std::collections::VecDeque::from([(ev.to_path_buf(), 0)]));
        // Enine gezilir: sınıra takılınca önce en derindekiler dışarıda kalır.
        while let Some((d, n)) = sira.pop_front() {
            for e in fs::read_dir(&d).into_iter().flatten().flatten() {
                let ad = e.file_name(); let ad = ad.to_string_lossy();
                if ad.starts_with('.') || ATLA.contains(&ad.as_ref()) { continue; }
                let Ok(t) = e.file_type() else { continue };
                if t.is_symlink() { continue; }
                if t.is_dir() && n < 9 { sira.push_back((e.path(), n + 1)); }
                l.push((crate::ara::sade(&ad), e.path()));
                if l.len() >= EN_COK { return Dizin { l }; }
            }
        }
        Dizin { l }
    }
    pub fn boyu(&self) -> usize { self.l.len() }
    /// (puan, dosya): kısa yol ve klasör bir adım önde.
    pub fn ara(&self, q: &str, kac: usize) -> Vec<(u32, Dosya)> {
        if q.chars().count() < 2 { return vec![]; }
        let mut p: Vec<(u32, &PathBuf)> = self.l.iter().filter_map(|(a, y)| { let p = crate::ara::puan(a, q); (p >= 380).then(|| (p.saturating_sub(y.components().count() as u32 * 14), y)) }).collect();
        p.sort_by(|a, b| b.0.cmp(&a.0).then_with(|| a.1.cmp(b.1)));
        p.into_iter().filter(|(_, y)| y.exists()).take(kac).map(|(p, y)| (p, kur(y, degisme(y)))).collect()
    }
}
fn degisme(y: &Path) -> i64 { fs::metadata(y).ok().and_then(|m| m.modified().ok()?.duration_since(UNIX_EPOCH).ok()).map_or(0, |d| d.as_secs() as i64) }

/// KDE'nin tuttuğu son kullanım kaydından: silinmişler, gizliler ve geçiciler atlanır.
pub fn son(l: &[(String, i64)], ev: &Path, kac: usize) -> Vec<Dosya> {
    let mut gorulen = HashSet::new();
    l.iter().filter_map(|(y, z)| {
        let p = Path::new(y);
        let ic = p.strip_prefix(ev).ok()?;
        if ic.as_os_str().is_empty() || ic.components().any(|c| c.as_os_str().to_string_lossy().starts_with('.')) || !gorulen.insert(y) || !p.exists() { return None; }
        let d = kur(p, *z);
        // Masaüstü, İndirilenler gibi her gün geçilen klasörler listeyi doldurmasın.
        (d.cesit != "klasor" || ic.components().count() > 1).then_some(d)
    }).take(kac).collect()
}

#[cfg(test)]
mod testler {
    use super::*;
    fn gecici(ad: &str) -> PathBuf { let d = std::env::temp_dir().join(format!("lobby-{ad}-{}", std::process::id())); let _ = fs::remove_dir_all(&d); fs::create_dir_all(&d).unwrap(); d }
    #[test]
    fn adresler() { assert_eq!(adres(Path::new("/ev/Masaüstü/a b#.png")), "file:///ev/Masa%C3%BCst%C3%BC/a%20b%23.png"); }
    #[test]
    fn dizin() {
        let d = gecici("dizin");
        for y in ["Projeler/lobby/.git", "Projeler/lobby/node_modules/lobby-x", ".gizli/lobby", "Belgeler"] { fs::create_dir_all(d.join(y)).unwrap(); }
        fs::write(d.join("Belgeler/Şarkı sözleri.txt"), "x").unwrap();
        let z = Dizin::tara(&d);
        let l = z.ara("lobby", 9);
        assert_eq!(l.len(), 1); assert_eq!(l[0].1.cesit, "proje"); assert_eq!(l[0].1.yer, "Projeler");
        assert_eq!(z.ara("sarki", 9)[0].1.ad, "Şarkı sözleri.txt");
        fs::remove_dir_all(d).unwrap();
    }
    #[test]
    fn sonlar() {
        let d = gecici("son");
        fs::create_dir_all(d.join("a/b")).unwrap(); fs::write(d.join("a/x.png"), "").unwrap();
        let y = |s: &str| (d.join(s).to_string_lossy().into_owned(), 5);
        let l = son(&[y("a/x.png"), y("a/yok.png"), y("a/x.png"), y("a"), y("a/b"), ("/etc/passwd".into(), 9)], &d, 9);
        assert_eq!(l.iter().map(|d| d.ad.as_str()).collect::<Vec<_>>(), ["x.png", "b"]);
        assert!(l[0].resim.ends_with("x.png"));
        fs::remove_dir_all(d).unwrap();
    }
}
