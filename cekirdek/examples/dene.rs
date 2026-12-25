//! Bu bilgisayardaki gerçek veriyi yazdırır: cargo run --example dene -- <arama>
fn main() {
    let t = std::time::Instant::now();
    let l = lobby_cekirdek::Lobby::yeni(lobby_cekirdek::Yollar::sistem(), |_| {});
    println!("hızlı okuma {:?}", t.elapsed());
    l.cagir(serde_json::json!({"k": "ac"}));
    let t = std::time::Instant::now();
    while l.cagir(serde_json::json!({"k": "veri"}))["okundu"] != true { std::thread::sleep(std::time::Duration::from_millis(5)); }
    println!("oyunlar {:?}", t.elapsed());
    std::thread::sleep(std::time::Duration::from_secs(6));
    let v = l.cagir(serde_json::json!({"k": "veri"}));
    println!("{} uygulama, sık: {}, duvar: {}", v["uygulamalar"].as_array().unwrap().len(), v["sik"], v["duvar"]);
    for o in v["oyunlar"].as_array().unwrap() { println!("  {} | {} | kurulu={} son={} sure={} kapak={} genis={}", o["ad"], o["yer"], o["kurulu"], o["son"], o["sure"], o["kapak"] != "", o["genis"] != ""); }
    for d in v["sonlar"].as_array().unwrap().iter().take(8) { println!("  {} {} resim={}", d["cesit"], d["ad"], d["resim"] != ""); }
    for q in std::env::args().skip(1) {
        let t = std::time::Instant::now();
        let r = l.cagir(serde_json::json!({"k": "ara", "s": q}));
        println!("{q} ({:?}) hesap={}", t.elapsed(), r["hesap"]);
        println!("   {:?}", r["sonuclar"].as_array().unwrap().iter().take(7).map(|x| format!("{}:{}", x["t"].as_str().unwrap(), x["v"]["ad"].as_str().unwrap())).collect::<Vec<_>>());
        println!("   {:?}", r["dosyalar"].as_array().unwrap().iter().take(6).map(|x| x["kimlik"].as_str().unwrap()).collect::<Vec<_>>());
    }
}
