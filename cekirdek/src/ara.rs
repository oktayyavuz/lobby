//! Arama: Türkçe harfleri tanıyan eşleştirme ve hesap makinesi.

/// Küçük harf, aksansız: "Şarkı" ve "sarki" aynı sayılır.
pub fn sade(s: &str) -> String {
    s.chars().flat_map(|c| {
        let c = match c { 'İ' | 'I' | 'ı' => 'i', c => c };
        c.to_lowercase()
    }).filter_map(|c| Some(match c {
        'ç' | 'ć' => 'c', 'ğ' => 'g', 'ö' | 'ó' | 'ô' => 'o', 'ş' => 's', 'ü' | 'ú' | 'û' => 'u', 'â' | 'á' | 'à' | 'ä' => 'a', 'é' | 'è' | 'ê' | 'ë' => 'e', 'î' | 'í' => 'i', 'ñ' => 'n',
        '\u{307}' | '™' | '®' | '©' => return None,
        c => c,
    })).collect()
}
/// Türkçe alfabe sırası.
pub fn siralama(s: &str) -> Vec<u32> {
    s.chars().map(|c| match c { 'I' => 'ı', 'İ' => 'i', c => c.to_lowercase().next().unwrap_or(c) }).map(|c| {
        let k = |t: char, ek| t as u32 * 4 + ek;
        match c { 'ç' => k('c', 1), 'ğ' => k('g', 1), 'ı' => k('i', 0), 'i' => k('i', 1), 'ö' => k('o', 1), 'ş' => k('s', 1), 'ü' => k('u', 1), c => c as u32 * 4 }
    }).collect()
}

/// 0: eşleşmedi. `a` ve `q` sadeleştirilmiş olmalı.
pub fn puan(a: &str, q: &str) -> u32 {
    if q.is_empty() { return 0; }
    if a == q { return 1000; }
    if a.starts_with(q) { return 900 - (a.len() - q.len()).min(80) as u32; }
    let sinir = |i: usize| a[..i].chars().next_back().is_none_or(|c| !c.is_alphanumeric());
    let mut iceride = 0;
    for (i, _) in a.match_indices(q) { if sinir(i) { return 760 - i.min(55) as u32; } if iceride == 0 { iceride = 520 - i.min(100) as u32; } }
    // Baş harfler: "vsc" → "Visual Studio Code"
    let bas: String = a.split(|c: char| !c.is_alphanumeric()).filter_map(|k| k.chars().next()).collect();
    if q.chars().count() > 1 && bas.starts_with(q) { return 700; }
    // Her kelime ayrı ayrı geçiyorsa
    if q.contains(' ') && q.split_whitespace().all(|k| a.contains(k)) { return 480; }
    if iceride > 0 { return iceride; }
    // Harf atlayarak: "dscrd"; ilk harf tutmalı, kısa sorguda çok gürültü olur.
    if q.chars().count() >= 4 && a.chars().next() == q.chars().next() {
        let mut h = a.chars();
        if q.chars().all(|c| h.any(|x| x == c)) && a.chars().count() <= q.chars().count() * 2 { return 240; }
    }
    0
}

/// Aritmetik ise sonucu; sıradan yazıysa `None`.
pub fn hesap(s: &str) -> Option<String> {
    let t: Vec<char> = s.chars().filter(|c| !c.is_whitespace()).map(|c| match c { '×' | 'x' | 'X' => '*', '÷' | ':' => '/', ',' => '.', '−' => '-', c => c }).collect();
    if !t.iter().any(|c| c.is_ascii_digit()) || !t.iter().skip(1).any(|c| "+-*/^%".contains(*c)) || t.iter().any(|c| !(c.is_ascii_digit() || "+-*/^%().".contains(*c))) { return None; }
    let mut c = Cozucu { t: &t, i: 0, derin: 0 };
    let v = c.toplam()?;
    if c.i != t.len() || !v.is_finite() { return None; }
    Some(yaz(v))
}
fn yaz(v: f64) -> String {
    if v != 0.0 && (v.abs() >= 1e15 || v.abs() < 1e-6) { return format!("{v:e}").replace('.', ","); }
    let s = format!("{v:.8}");
    let s = s.trim_end_matches('0').trim_end_matches('.');
    let (eksi, s) = s.strip_prefix('-').map_or(("", s), |s| ("-", s));
    let (tam, kesir) = s.split_once('.').unwrap_or((s, ""));
    let mut g = String::new();
    for (i, c) in tam.chars().enumerate() { if i > 0 && (tam.len() - i) % 3 == 0 { g.push('.'); } g.push(c); }
    let eksi = if g == "0" && kesir.is_empty() { "" } else { eksi };
    format!("{eksi}{g}{}{kesir}", if kesir.is_empty() { "" } else { "," })
}
struct Cozucu<'a> { t: &'a [char], i: usize, derin: u8 }
impl Cozucu<'_> {
    fn bak(&self) -> char { self.t.get(self.i).copied().unwrap_or('\0') }
    fn toplam(&mut self) -> Option<f64> {
        let (mut v, _) = self.carpim()?;
        while let c @ ('+' | '-') = self.bak() {
            self.i += 1;
            let (b, yuzde) = self.carpim()?;
            // 200+10% = 220
            let b = if yuzde { v * b } else { b };
            v += if c == '+' { b } else { -b };
        }
        Some(v)
    }
    fn carpim(&mut self) -> Option<(f64, bool)> {
        let (mut v, mut y) = self.us()?;
        while let c @ ('*' | '/') = self.bak() { self.i += 1; let (b, _) = self.us()?; y = false; if c == '*' { v *= b } else { v /= b } }
        Some((v, y))
    }
    fn us(&mut self) -> Option<(f64, bool)> {
        if self.bak() == '-' || self.bak() == '+' {
            let e = self.bak() == '-'; self.i += 1; self.derin += 1;
            if self.derin > 60 { return None; }
            let (v, y) = self.us()?; self.derin -= 1;
            return Some((if e { -v } else { v }, y));
        }
        let mut v = self.tek()?;
        let mut y = false;
        while self.bak() == '%' { self.i += 1; v /= 100.0; y = true; }
        if self.bak() == '^' { self.i += 1; self.derin += 1; if self.derin > 60 { return None; } v = v.powf(self.us()?.0); self.derin -= 1; y = false; }
        Some((v, y))
    }
    fn tek(&mut self) -> Option<f64> {
        if self.bak() == '(' {
            self.i += 1; self.derin += 1;
            if self.derin > 60 { return None; }
            let v = self.toplam()?; self.derin -= 1;
            // Sondaki parantez unutulabilir
            if self.bak() == ')' { self.i += 1; } else if self.bak() != '\0' { return None; }
            return Some(v);
        }
        let b = self.i;
        while self.bak().is_ascii_digit() || self.bak() == '.' { self.i += 1; }
        self.t[b..self.i].iter().collect::<String>().parse().ok()
    }
}

#[cfg(test)]
mod testler {
    use super::*;
    #[test]
    fn turkce() {
        assert_eq!(sade("ŞARKI İğne™"), "sarki igne");
        let mut l = vec!["Zil", "Çay", "Dolap", "Can", "Şal", "Su", "ısı", "iz"];
        l.sort_by_key(|s| siralama(s));
        assert_eq!(l, ["Can", "Çay", "Dolap", "ısı", "iz", "Su", "Şal", "Zil"]);
    }
    #[test]
    fn sira() {
        let p = |a: &str, q: &str| puan(&sade(a), &sade(q));
        assert!(p("Steam", "ste") > p("Counter Steam", "ste") && p("Counter Steam", "ste") > p("Sistem", "ste"));
        assert!(p("Visual Studio Code", "vsc") > 0 && p("Discord", "dscrd") > 0);
        assert_eq!(p("Dolphin", "xyz"), 0);
        assert!(p("Night City.jpg", "city nig") > 0);
    }
    #[test]
    fn hesaplar() {
        for (s, v) in [("45*12", "540"), ("12,5*4", "50"), ("2+3*4", "14"), ("(2+3)*4", "20"), ("200+10%", "220"), ("2^10", "1.024"), ("10/4", "2,5"), ("-3+1", "-2"), ("1000000*2", "2.000.000"), ("0,1+0,2", "0,3"), ("3 x 4", "12"), ("(5+5", "10"), ("%50", "")] {
            assert_eq!(hesap(s).unwrap_or_default(), v, "{s}");
        }
        for s in ["steam", "2026", "1/0", "3+", "5 elma", "", "-5", "(", "1.2.3+1"] { assert_eq!(hesap(s), None, "{s}"); }
        assert_eq!(hesap(&("(".repeat(5000) + "1+1")), None);
        assert_eq!(hesap(&format!("1+{}1", "-".repeat(5000))), None);
    }
}
