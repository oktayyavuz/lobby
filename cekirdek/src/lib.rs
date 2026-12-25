//! Lobby'nin mantığı. Arayüzle tek kapıdan konuşur: JSON istek girer, JSON yanıt çıkar; uzun işler `olay` ile haber verir.
pub mod ara;
pub mod desktop;
pub mod dosya;
pub mod durum;
pub mod kde;
pub mod oyun;

use desktop::Uygulama;
use dosya::{Dizin, Dosya};
use durum::Durum;
use oyun::Oyun;
use serde_json::{Value, json};
use std::{collections::HashSet, path::{Path, PathBuf}, process::{Command, Stdio}, sync::{Arc, Mutex, MutexGuard}, thread, time::{Instant, SystemTime, UNIX_EPOCH}};

pub struct Yollar { pub ev: PathBuf, pub veri: PathBuf, pub ayar: PathBuf, pub durum: PathBuf, pub onbellek: PathBuf, pub uygulamalar: Vec<PathBuf> }
impl Yollar {
    pub fn sistem() -> Yollar {
        let ev = PathBuf::from(std::env::var_os("HOME").unwrap_or_default());
        let k = |d: &str, y: &str| std::env::var_os(d).filter(|s| !s.is_empty()).map_or_else(|| ev.join(y), PathBuf::from);
        Yollar { veri: k("XDG_DATA_HOME", ".local/share"), ayar: k("XDG_CONFIG_HOME", ".config"), durum: k("XDG_STATE_HOME", ".local/state").join("lobby/durum.json"), onbellek: k("XDG_CACHE_HOME", ".cache").join("lobby"), uygulamalar: desktop::klasorler(), ev }
    }
}

#[derive(Default)]
struct Veri { uygulamalar: Vec<Uygulama>, damga: u64, oyunlar: Vec<Oyun>, sonlar: Vec<Dosya>, sik: Vec<String>, duvar: String, kullanim: kde::Kullanim, oyunlar_okundu: bool }

type Yay = Box<dyn Fn(Value) + Send + Sync>;
pub struct Lobby { y: Yollar, v: Mutex<Veri>, durum: Mutex<Durum>, dizin: Mutex<(Arc<Dizin>, Option<Instant>)>, tazeleniyor: Mutex<bool>, uretilen: Mutex<HashSet<String>>, olay: Yay }

fn kilit<T>(m: &Mutex<T>) -> MutexGuard<'_, T> { m.lock().unwrap_or_else(|e| e.into_inner()) }
pub fn simdi() -> i64 { SystemTime::now().duration_since(UNIX_EPOCH).map_or(0, |d| d.as_secs() as i64) }

impl Lobby {
    pub fn yeni(y: Yollar, olay: impl Fn(Value) + Send + Sync + 'static) -> Arc<Lobby> {
        let durum = Durum::oku(&y.durum);
        let l = Arc::new(Lobby { y, v: Mutex::default(), durum: Mutex::new(durum), dizin: Mutex::default(), tazeleniyor: Mutex::new(false), uretilen: Mutex::default(), olay: Box::new(olay) });
        l.hizli();
        l
    }
    /// Birkaç milisaniyede okunanlar: açılışta hemen istenir.
    fn hizli(&self) {
        let damga = desktop::damga(&self.y.uygulamalar);
        let k = kde::kullanim(&self.y.veri);
        let sonlar = dosya::son(&k.dosya, &self.y.ev, 30);
        let mut v = kilit(&self.v);
        if v.damga != damga || v.uygulamalar.is_empty() { v.uygulamalar = desktop::tara(&self.y.uygulamalar, &desktop::dil()); v.damga = damga; }
        v.sonlar = sonlar; v.kullanim = k;
        let (d, s) = (kilit(&self.durum), simdi());
        let mut p: Vec<(f64, &Uygulama)> = v.uygulamalar.iter().filter(|u| !u.ayar && !u.oyun && !d.gizli.contains(&u.kimlik) && !u.kimlik.ends_with(".lobby")).map(|u| (v.puan(&d, u, s), u)).filter(|x| x.0 > 0.0).collect();
        p.sort_by(|a, b| b.0.total_cmp(&a.0));
        v.sik = p.into_iter().take(18).map(|(_, u)| u.kimlik.clone()).collect();
    }
    /// Oyunlar, duvar kâğıdı ve dosya adları arka planda tazelenir.
    fn tazele(self: &Arc<Self>) {
        if std::mem::replace(&mut *kilit(&self.tazeleniyor), true) { return; }
        let l = self.clone();
        thread::spawn(move || {
            let (mut o, duvar) = (oyun::hepsi(&l.y.ev), l.duvar());
            { let d = kilit(&l.durum); for o in &mut o { o.son = o.son.max(d.son(&o.kimlik)); } }
            o.sort_by_key(|o| (!o.kurulu, -o.son));
            let degisti = { let mut v = kilit(&l.v); let d = !v.oyunlar_okundu || v.oyunlar != o || v.duvar != duvar; v.oyunlar = o; v.duvar = duvar; v.oyunlar_okundu = true; d };
            if degisti { (l.olay)(json!({ "o": "veri" })); }
            let eski = kilit(&l.dizin).1.is_none_or(|z| z.elapsed().as_secs() > 300);
            if eski { let d = Arc::new(Dizin::tara(&l.y.ev)); *kilit(&l.dizin) = (d, Some(Instant::now())); (l.olay)(json!({ "o": "dizin" })); }
            *kilit(&l.tazeleniyor) = false;
        });
    }
    fn duvar(&self) -> String {
        let yazi = |y: &Path| y.to_string_lossy().into_owned();
        let Some((y, kapak)) = kde::duvar(&self.y.ayar) else { return String::new() };
        if dosya::cesit(&y) != "video" { return yazi(&y); }
        // Videodan tam boy bir kare; ffmpeg yoksa kapağıyla yetinilir.
        let hedef = self.y.onbellek.join(format!("duvar-{}.jpg", y.file_stem().map_or("x".into(), |a| a.to_string_lossy())));
        if !hedef.exists() {
            let _ = std::fs::create_dir_all(&self.y.onbellek);
            for e in std::fs::read_dir(&self.y.onbellek).into_iter().flatten().flatten() { if e.file_name().to_string_lossy().starts_with("duvar-") { let _ = std::fs::remove_file(e.path()); } }
            let _ = Command::new("timeout").args(["15", "ffmpeg", "-y", "-v", "error", "-i"]).arg(&y).args(["-frames:v", "1", "-vf", "scale='min(1920,iw)':-2", "-q:v", "3", "-update", "1"]).arg(&hedef).stdin(Stdio::null()).stderr(Stdio::null()).status();
        }
        if hedef.exists() { yazi(&hedef) } else { kapak.map_or(String::new(), |k| yazi(&k)) }
    }

    pub fn cagir(self: &Arc<Self>, i: Value) -> Value {
        let m = |a: &str| i[a].as_str().unwrap_or("");
        match m("k") {
            "ac" => { self.hizli(); self.tazele(); self.hepsi() }
            "veri" => self.hepsi(),
            "ara" => self.ara(m("s"), &i["pencereler"]),
            "calistir" => self.calistir(m("tur"), m("kimlik"), m("eylem"), m("jeton")),
            "gizle" => { kilit(&self.durum).gizle(m("kimlik"), i["deger"] == true); self.hizli(); self.hepsi() }
            "kip" => { kilit(&self.durum).kip(i["deger"] == true); self.hepsi() }
            "kart" => { if let Some(k) = i["deger"].as_object() { kilit(&self.durum).kart(k.clone()); } Value::Null }
            "kucuk" => { self.kucuk(m("kimlik")); Value::Null }
            _ => json!({ "hata": "bilinmeyen istek" }),
        }
    }
    fn hepsi(&self) -> Value {
        let (v, d) = (kilit(&self.v), kilit(&self.durum));
        json!({ "uygulamalar": v.uygulamalar.iter().filter(|u| !u.ayar).collect::<Vec<_>>(), "oyunlar": v.oyunlar, "sonlar": v.sonlar, "sik": v.sik, "duvar": v.duvar, "gizli": d.gizli, "pencereli": d.pencereli, "kart": d.kart, "kisi": kisi(), "okundu": v.oyunlar_okundu })
    }
    fn ara(&self, s: &str, pencereler: &Value) -> Value {
        let (q, zaman) = (ara::sade(s.trim()), simdi());
        let dizin = kilit(&self.dizin).0.clone();
        let (v, d) = (kilit(&self.v), kilit(&self.durum));
        let mut l: Vec<(f64, Value)> = vec![];
        for u in &v.uygulamalar {
            if d.gizli.contains(&u.kimlik) || (u.oyun && v.oyunlar.iter().any(|o| ara::sade(&o.ad) == ara::sade(&u.ad))) { continue; }
            let p = ara::puan(&ara::sade(&u.ad), &q) as f64;
            // Anahtar kelimelerde yalnız kelime başı sayılır: "ste", "system" geçen her şeyi getirmesin.
            let a = if q.chars().count() > 1 { ara::puan(&ara::sade(&u.anahtar), &q) } else { 0 };
            let p = if a >= 640 { p.max(a as f64 * 0.55) } else { p };
            if p <= 0.0 { continue; }
            let p = p + (v.puan(&d, u, zaman).ln_1p() * 28.0).min(120.0) - if u.ayar { 90.0 } else { 0.0 };
            l.push((p, json!({ "t": "uygulama", "v": u })));
        }
        for o in &v.oyunlar {
            let p = ara::puan(&ara::sade(&o.ad), &q) as f64;
            if p > 0.0 { l.push((p + if o.kurulu { 45.0 } else { -40.0 }, json!({ "t": "oyun", "v": o }))); }
        }
        if q.chars().count() > 1 {
            for (k, ad, anahtar) in SISTEM {
                let p = ara::puan(&ara::sade(ad), &q).max(ara::puan(anahtar, &q)) as f64;
                if p >= 640.0 { l.push((p + 20.0, json!({ "t": "sistem", "v": { "kimlik": k } }))); }
            }
        }
        for w in pencereler.as_array().into_iter().flatten() {
            let y = |k: &str| ara::sade(w[k].as_str().unwrap_or(""));
            let p = (ara::puan(&y("ad"), &q) as f64 * 0.9).max(ara::puan(&y("prog"), &q) as f64);
            if p > 0.0 { l.push((p + 60.0, json!({ "t": "pencere", "v": w }))); }
        }
        l.sort_by(|a, b| b.0.total_cmp(&a.0));
        l.truncate(18);
        // Son kullanılanlar dizinden önce gelir.
        let mut dl: Vec<(u32, Dosya)> = v.sonlar.iter().filter_map(|d| { let p = ara::puan(&ara::sade(&d.ad), &q); (p > 0).then(|| (p + 60, d.clone())) }).collect();
        drop((v, d));
        for x in dizin.ara(&q, 18) { if !dl.iter().any(|(_, y)| y.kimlik == x.1.kimlik) { dl.push(x); } }
        dl.sort_by(|a, b| b.0.cmp(&a.0));
        dl.truncate(18);
        json!({ "hesap": ara::hesap(s), "sonuclar": l.into_iter().map(|x| x.1).collect::<Vec<_>>(), "dosyalar": dl.into_iter().map(|x| x.1).collect::<Vec<_>>() })
    }
    fn calistir(&self, tur: &str, kimlik: &str, eylem: &str, jeton: &str) -> Value {
        let c = match (tur, eylem) {
            ("uygulama", "") => {
                let ayar = kilit(&self.v).uygulamalar.iter().any(|u| u.kimlik == kimlik && u.ayar);
                Some(if ayar { komut("systemsettings", [kimlik]) } else { komut("kstart", ["--application", kimlik]) })
            }
            ("uygulama", e) => {
                let yol = kilit(&self.v).uygulamalar.iter().find(|u| u.kimlik == kimlik).map(|u| u.yol.clone());
                yol.and_then(|y| desktop::eylem_komutu(&y, e)).map(|l| komut(&l[0], &l[1..]))
            }
            ("oyun", e) => kilit(&self.v).oyunlar.iter().find(|o| o.kimlik == kimlik).and_then(|o| match e {
                "klasor" => (!o.kitaplik.is_empty()).then(|| komut("kde-open", [&o.kitaplik])),
                "kitaplik" => Some(if let Some(id) = o.kimlik.strip_prefix("steam:") { komut("kde-open", [&format!("steam://nav/games/details/{id}")]) } else { komut("kstart", ["--application", "com.heroicgameslauncher.hgl"]) }),
                _ => Some(komut("kde-open", [&o.adres])),
            }),
            ("dosya", e) if Path::new(kimlik).exists() => Some(match e {
                "klasor" => komut("busctl", ["--user", "call", "org.freedesktop.FileManager1", "/org/freedesktop/FileManager1", "org.freedesktop.FileManager1", "ShowItems", "ass", "1", &dosya::adres(Path::new(kimlik)), ""]),
                "konsol" => komut("konsole", ["--workdir", kimlik]),
                "kod" => komut("code", [kimlik]),
                _ => komut("kde-open", [kimlik]),
            }),
            ("sistem", _) => sistem(kimlik),
            ("web", _) => Some(komut("kde-open", [&format!("https://www.google.com/search?q={}", kimlik.bytes().map(|b| if b.is_ascii_alphanumeric() { (b as char).to_string() } else { format!("%{b:02X}") }).collect::<String>())])),
            _ => None,
        };
        let Some(mut c) = c else { return json!({ "hata": "Bu artık yerinde değil." }) };
        if !jeton.is_empty() { c.env("XDG_ACTIVATION_TOKEN", jeton); }
        match c.stdin(Stdio::null()).spawn() {
            // Bitince temizlensin, süreç artığı kalmasın.
            Ok(mut p) => { thread::spawn(move || p.wait()); }
            Err(e) => return json!({ "hata": format!("Açılamadı: {e}") }),
        }
        if matches!(tur, "uygulama" | "oyun") && eylem != "klasor" { kilit(&self.durum).acildi(kimlik, simdi()); }
        Value::Null
    }
    fn kucuk(self: &Arc<Self>, k: &str) {
        if !kilit(&self.uretilen).insert(k.into()) { return; }
        let (l, k) = (self.clone(), k.to_string());
        thread::spawn(move || {
            static SIRA: Mutex<()> = Mutex::new(());
            let _s = kilit(&SIRA);
            if let Some(r) = dosya::kucuk_uret(Path::new(&k)) { (l.olay)(json!({ "o": "kucuk", "kimlik": k, "resim": r })); }
        });
    }
}
impl Veri { fn puan(&self, d: &Durum, u: &Uygulama, s: i64) -> f64 { self.kullanim.uygulama.get(&u.kimlik).copied().unwrap_or(0.0) + 4.0 * d.puan(&u.kimlik, s) } }

/// Aramada çıkan sistem işleri: kimlik, ad, sadeleştirilmiş öbür sözcükler
const SISTEM: [(&str, &str, &str); 6] = [
    ("ayarlar", "Sistem Ayarları", "ayarlar settings"), ("kilitle", "Kilitle", "ekrani kilitle lock"), ("uyut", "Uyut", "uyku moduna al sleep suspend"),
    ("cikis", "Oturumu kapat", "cikis yap logout"), ("yeniden", "Yeniden başlat", "restart reboot"), ("kapat", "Kapat", "bilgisayari kapat shutdown"),
];
/// Oturumu bitirenler Plasma'nın onay ekranını çağırır; o ekran Epilogue da olabilir.
fn sistem(k: &str) -> Option<Command> {
    let sor = |y| komut("busctl", ["--user", "call", "org.kde.LogoutPrompt", "/LogoutPrompt", "org.kde.LogoutPrompt", y]);
    Some(match k {
        "ayarlar" => komut("systemsettings", [] as [&str; 0]),
        "hesabim" => komut("systemsettings", ["kcm_users"]),
        "kilitle" => komut("busctl", ["--user", "call", "org.freedesktop.ScreenSaver", "/ScreenSaver", "org.freedesktop.ScreenSaver", "Lock"]),
        "uyut" => komut("systemctl", ["suspend"]),
        "cikis" => sor("promptLogout"), "yeniden" => sor("promptReboot"), "kapat" => sor("promptShutDown"),
        _ => return None,
    })
}
/// Oturumu açan kişinin adı ve resmi
fn kisi() -> Value {
    static K: std::sync::OnceLock<Value> = std::sync::OnceLock::new();
    K.get_or_init(|| {
        let (kul, ev) = (std::env::var("USER").unwrap_or_default(), std::env::var("HOME").unwrap_or_default());
        let s = std::fs::read_to_string("/etc/passwd").unwrap_or_default();
        let ad = s.lines().find_map(|l| { let a: Vec<_> = l.split(':').collect(); (a.len() > 4 && a[0] == kul).then(|| a[4].split(',').next().unwrap_or("").to_string()) }).filter(|a| !a.is_empty()).unwrap_or_else(|| kul.clone());
        let resim = [format!("{ev}/.face.icon"), format!("{ev}/.face"), format!("/var/lib/AccountsService/icons/{kul}")].into_iter().find(|y| Path::new(y).is_file()).unwrap_or_default();
        json!({ "ad": ad, "resim": resim })
    }).clone()
}

/// Açılan program Lobby'nin süreç grubunda kalmasın: Lobby kapanınca o da kapanırdı.
fn komut<S: AsRef<std::ffi::OsStr>>(ad: &str, arg: impl IntoIterator<Item = S>) -> Command {
    use std::os::unix::process::CommandExt;
    let mut c = Command::new("systemd-run");
    c.args(["--user", "--quiet", "--collect", "--slice=app.slice", "--property=ExitType=cgroup"]);
    for k in ["XDG_ACTIVATION_TOKEN"] { c.arg(format!("--setenv={k}")); }
    c.arg("--").arg(ad).args(arg);
    c.process_group(0);
    c
}
