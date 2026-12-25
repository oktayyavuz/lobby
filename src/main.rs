//! Lobby: Meta tuşuyla açılan başlatıcı. Arka planda bekler, kısayolla ya da `lobby ac` ile görünür.
mod kisayol;
mod kopru;

use cxx_qt_lib::{QGuiApplication, QQmlApplicationEngine, QString, QUrl};
use std::{env, fs, io::{BufRead, BufReader, Write}, os::unix::net::{UnixListener, UnixStream}, path::{Path, PathBuf}, process::ExitCode, thread, time::Duration};

pub const KIMLIK: &str = "io.github.oktayyavuz.lobby";
const YARDIM: &str = "Lobby: uygulamalar, oyunlar, açık pencereler ve son dosyalar tek ekranda

  lobby              arka planda başlat
  lobby ac           aç ya da kapat (gerekirse başlatır)
  lobby kapat        arka plandan da çık
  lobby meta-al      Meta tuşunu Plasma'nın menüsünden al
  lobby meta-birak   Meta tuşunu Plasma'nın menüsüne geri ver
  lobby --surum";

fn soket() -> Option<PathBuf> { env::var_os("XDG_RUNTIME_DIR").map(|d| Path::new(&d).join("lobby.sock")) }

fn gonder(m: &str) -> bool {
    let Some(mut s) = soket().and_then(|y| UnixStream::connect(y).ok()) else { return false };
    let _ = s.set_write_timeout(Some(Duration::from_secs(2)));
    writeln!(s, "{m} {}", env::var("XDG_ACTIVATION_TOKEN").unwrap_or_default()).is_ok()
}
fn dinle() {
    let Some(y) = soket() else { return };
    let _ = fs::remove_file(&y);
    let Ok(d) = UnixListener::bind(&y) else { return };
    thread::spawn(move || for s in d.incoming().flatten() {
        let _ = s.set_read_timeout(Some(Duration::from_secs(2)));
        let mut l = String::new();
        if BufReader::new(s).read_line(&mut l).is_err() { continue; }
        let (k, jeton) = l.trim().split_once(' ').unwrap_or((l.trim(), ""));
        match k { "ac" => kopru::ac(jeton), "kapat" => { let _ = fs::remove_file(&y); std::process::exit(0) } _ => {} }
    });
}

fn main() -> ExitCode {
    let a = env::args().nth(1).unwrap_or_default();
    let meta = |al| match kisayol::meta(al) {
        Ok(true) => ExitCode::SUCCESS,
        Ok(false) => { eprintln!("lobby: Meta tuşu alınamadı; Sistem Ayarları > Kısayollar > Lobby'den seçebilirsin."); ExitCode::FAILURE }
        Err(e) => { eprintln!("lobby: kısayol değiştirilemedi: {e}"); ExitCode::FAILURE }
    };
    match a.as_str() {
        "" | "ac" => {}
        "kapat" => { gonder("kapat"); return ExitCode::SUCCESS }
        "meta-al" => return meta(true),
        "meta-birak" => return meta(false),
        "--surum" | "--version" => { println!("lobby {}", env!("CARGO_PKG_VERSION")); return ExitCode::SUCCESS }
        "-h" | "--yardim" | "--help" => { println!("{YARDIM}"); return ExitCode::SUCCESS }
        x => { eprintln!("Bilinmeyen komut: {x}\n\n{YARDIM}"); return ExitCode::FAILURE }
    }
    if gonder(if a == "ac" { "ac" } else { "yokla" }) { return ExitCode::SUCCESS; }
    if a == "ac" { kopru::ac(""); }
    dinle();
    // Deneme oturumunda kısayola dokunulmaz.
    if env::var_os("LOBBY_KISAYOLSUZ").is_none() {
        thread::spawn(|| if let Err(e) = kisayol::dinle(|| kopru::ac("")) { eprintln!("lobby: kısayol kaydedilemedi: {e}"); });
    }
    let mut app = QGuiApplication::new();
    QGuiApplication::set_desktop_file_name(&QString::from(KIMLIK));
    if let Some(a) = app.as_mut() { a.set_application_name(&QString::from("lobby")); }
    let mut m = QQmlApplicationEngine::new();
    if let Some(m) = m.as_mut() { m.load(&QUrl::from("qrc:/qt/qml/lobby/arayuz/Ana.qml")); }
    let kod = app.as_mut().map_or(1, |a| a.exec());
    if let Some(y) = soket() { let _ = fs::remove_file(y); }
    std::process::exit(kod);
}
