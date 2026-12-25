//! Lobby'nin kendi kaydı: neyi ne kadar açtın, neleri gizledin.
use serde::{Deserialize, Serialize};
use std::{collections::{BTreeMap, BTreeSet}, fs, path::{Path, PathBuf}};

#[derive(Clone, Debug, Default, Serialize, Deserialize)]
#[serde(default)]
struct Kayit { puan: f64, son: i64 }

#[derive(Default, Serialize, Deserialize)]
#[serde(default)]
pub struct Durum {
    acma: BTreeMap<String, Kayit>,
    pub gizli: BTreeSet<String>,
    /// Tam ekran yerine küçük pencere
    pub pencereli: bool,
    /// Pencereli modun ince ayarları; anlamlarını arayüz bilir
    pub kart: serde_json::Map<String, serde_json::Value>,
    #[serde(skip)] yol: PathBuf,
}
const YARI_OMUR: f64 = 14.0 * 86400.0;

impl Durum {
    pub fn oku(yol: &Path) -> Durum {
        let mut d: Durum = match fs::read(yol).map(|b| serde_json::from_slice(&b)) {
            Ok(Ok(d)) => d,
            // Bozuk dosyanın üstüne yazmadan önce kenara al.
            Ok(Err(_)) => { let _ = fs::rename(yol, yol.with_extension("bozuk")); Durum::default() }
            Err(_) => Durum::default(),
        };
        d.yol = yol.into(); d
    }
    fn yaz(&self) {
        let g = self.yol.with_extension("yeni");
        let _ = self.yol.parent().map(fs::create_dir_all);
        if let Ok(b) = serde_json::to_vec_pretty(self) && fs::write(&g, b).is_ok() { let _ = fs::rename(g, &self.yol); }
    }
    pub fn puan(&self, k: &str, simdi: i64) -> f64 { self.acma.get(k).map_or(0.0, |x| x.puan * 0.5f64.powf((simdi - x.son).max(0) as f64 / YARI_OMUR)) }
    pub fn son(&self, k: &str) -> i64 { self.acma.get(k).map_or(0, |x| x.son) }
    pub fn acildi(&mut self, k: &str, simdi: i64) {
        let p = self.puan(k, simdi) + 1.0;
        self.acma.insert(k.into(), Kayit { puan: p, son: simdi });
        if self.acma.len() > 600 { let s = simdi; let l: Vec<_> = self.acma.iter().filter(|(_, x)| s - x.son > 90 * 86400).map(|(k, _)| k.clone()).collect(); for k in l { self.acma.remove(&k); } }
        self.yaz();
    }
    pub fn kip(&mut self, pencereli: bool) { self.pencereli = pencereli; self.yaz(); }
    pub fn kart(&mut self, k: serde_json::Map<String, serde_json::Value>) { self.kart = k; self.yaz(); }
    pub fn gizle(&mut self, k: &str, gizli: bool) { if gizli { self.gizli.insert(k.into()); } else { self.gizli.remove(k); } self.yaz(); }
}
#[cfg(test)]
mod testler {
    use super::*;
    #[test]
    fn kayit() {
        let y = std::env::temp_dir().join(format!("lobby-durum-{}.json", std::process::id()));
        let mut d = Durum::oku(&y);
        d.acildi("a", 0); d.acildi("a", 0); d.gizle("b", true); d.kip(true); d.kart([("g".to_string(), 900.into())].into_iter().collect());
        assert!((d.puan("a", 14 * 86400) - 1.0).abs() < 1e-9);
        let d = Durum::oku(&y); assert!(d.gizli.contains("b") && d.pencereli && d.kart["g"] == 900 && d.puan("a", 0) == 2.0);
        fs::write(&y, "{bozuk").unwrap(); assert!(Durum::oku(&y).gizli.is_empty() && y.with_extension("bozuk").exists());
        let _ = fs::remove_file(y.with_extension("bozuk"));
    }
}
