//! Rust ile QML arasındaki tek nesne. Bütün mantık `lobby-cekirdek` içinde.
use core::pin::Pin;
use cxx_qt::Threading;
use cxx_qt_lib::QString;
use lobby_cekirdek::{Lobby, Yollar};
use serde_json::{Value, json};
use std::sync::{Arc, Mutex, OnceLock};

#[cxx_qt::bridge]
pub mod ffi {
    unsafe extern "C++" {
        include!("cxx-qt-lib/qstring.h");
        type QString = cxx_qt_lib::QString;
    }
    unsafe extern "RustQt" {
        #[qobject]
        #[qml_element]
        #[qml_singleton]
        type Arka = super::ArkaRust;
        /// Arka plandan haber (JSON).
        #[qsignal]
        fn olay(self: Pin<&mut Arka>, veri: QString);
        #[qinvokable]
        fn cagir(self: Pin<&mut Arka>, istek: &QString) -> QString;
        /// Haberleri almaya başlar; Lobby açılmayı bekliyorsa `true`.
        #[qinvokable]
        fn hazir(self: Pin<&mut Arka>) -> bool;
    }
    impl cxx_qt::Threading for Arka {}
}

#[derive(Default)]
pub struct ArkaRust;

type Yayici = Box<dyn Fn(String) + Send>;
static YAYICI: Mutex<Option<Yayici>> = Mutex::new(None);
static LOBBY: OnceLock<Arc<Lobby>> = OnceLock::new();
/// Arayüz hazır olmadan açılması istendiyse
pub static ACILACAK: Mutex<bool> = Mutex::new(false);

pub fn yay(v: Value) { if let Ok(y) = YAYICI.lock() { if let Some(f) = y.as_ref() { f(v.to_string()); } } }
pub fn ac(jeton: &str) {
    let hazir = YAYICI.lock().is_ok_and(|y| y.is_some());
    if hazir { yay(json!({ "o": "ac", "jeton": jeton })) } else if let Ok(mut a) = ACILACAK.lock() { *a = true; }
}

impl ffi::Arka {
    fn cagir(self: Pin<&mut Self>, istek: &QString) -> QString {
        let l = LOBBY.get_or_init(|| Lobby::yeni(Yollar::sistem(), yay));
        QString::from(&serde_json::from_str(&istek.to_string()).map_or_else(|_| json!({ "hata": "istek anlaşılamadı" }), |i| l.cagir(i)).to_string())
    }
    fn hazir(self: Pin<&mut Self>) -> bool {
        let t = self.qt_thread();
        *YAYICI.lock().unwrap() = Some(Box::new(move |s| { let _ = t.queue(move |a| a.olay(QString::from(&s))); }));
        std::mem::take(&mut *ACILACAK.lock().unwrap())
    }
}
