# NetTara — Kapsama Alınabilecekler

Bu dosya, **bilerek yapılmayan** ve **doğrulanamayan** işlerin kaydıdır.
Amacı, "acaba şunu atlamış mıydık" sorusunu ortadan kaldırmak ve bir
sonraki sürüm planlanırken elde hazır bir liste bulundurmak.

Son güncelleme: 2026-08-20 · Mevcut sürüm: **v1.2.0** (yayınlanmamış değişiklikler için bkz. CHANGELOG)

**Değer/Efor sütunları:** ⭐ düşük · ⭐⭐ orta · ⭐⭐⭐ yüksek

---

## 1. Bilinçli Olarak Ertelenenler

Bu maddeler değerlendirildi ve bu turda kapsam dışı bırakıldı. Gerekçeleri
kayıtlı; yeniden ele alınırken sıfırdan tartışmaya gerek yok.

| # | İş | Değer | Efor | Neden ertelendi |
|---|---|---|---|---|
| ~~1.1~~ | ~~**mDNS keşfi** (UDP 5353)~~ | ⭐⭐ | ⭐⭐ | ✅ **Yapıldı** (yayınlanmamış) — `mdns_discovery.dart`: yazıcı/AirPlay/Chromecast keşfi, katalogla eşleşen protokol etiketleri, ayarlardan aç/kapa. **Doğrulama bekliyor:** gerçek ağda yazıcı/Chromecast ile test edilmedi (bkz. §2). |
| 1.2 | **LLDP / CDP dinleme** | ⭐⭐⭐ | ⭐⭐⭐ | Switch adı, port numarası ve komşuluk bilgisi verir — topoloji için en değerli veri. Ancak ham soket erişimi ve yükseltilmiş yetki gerektiriyor; Flutter'dan platform kanalı yazmadan yapılamaz. |
| 1.3 | **İngilizce dil desteği (i18n)** | ⭐⭐ | ⭐⭐ | Kullanıcı kararıyla ertelendi: "önce acilleri yapalım". Arayüz ve kılavuz metinleri şu an Türkçe hardcoded. |
| 1.4 | **Ağ topolojisi görselleştirmesi** | ⭐⭐⭐ | ⭐⭐⭐ | Orijinal README roadmap'inde vardı. LLDP/CDP (1.2) olmadan çizilen şema tahmine dayanır; önce o yapılmalı. |

### 1.1 Detay — mDNS keşfi

Eklenecek servis tipleri ve karşılığı:

```
_ipp._tcp          → Yazıcı        (fingerprints.json: mdns_printer)
_printer._tcp      → Yazıcı
_airplay._tcp      → Medya cihazı  (mdns_airplay)
_googlecast._tcp   → Medya cihazı  (mdns_googlecast)
_smb._tcp          → NAS
_rtsp._tcp         → Kamera (nadir)
```

**Not:** `fingerprints.json` içinde `mdns_printer`, `mdns_airplay` ve
`mdns_googlecast` protokol kuralları **zaten tanımlıydı**. mDNS probe'u
yazıldı (`lib/services/probes/mdns_discovery.dart`) ve bu kurallar hiçbir
katalog değişikliği olmadan devreye girdi. NAS (`_smb._tcp`) için ayrı bir
katalog kuralı yok; istenirse eklenebilir.

### 1.3 Detay — i18n için gereken

- `flutter_localizations` + `intl` ARB altyapısı
- ~200 hardcoded Türkçe string'in çıkarılması
- `assets/guides/*.json` için dil başına ayrı dosya (`camera.en.json`)
- `fingerprints.json` içindeki `reason` alanları da çevrilmeli — bunlar
  kullanıcıya gösteriliyor

---

## 2. Doğrulanamayanlar

Kod yazıldı ve derleniyor, ancak **gerçek koşullarda test edilmedi.**
Bunlar "yapılacak iş" değil, "doğrulanacak iş".

| # | Ne | Durum | Nasıl doğrulanır |
|---|---|---|---|
| 2.1 | **Linux derlemesi** | Kod hazır, derlenmedi | Linux makine veya CI (`.github/workflows/ci.yml` zaten derliyor) |
| 2.2 | **macOS derlemesi** | Kod hazır, derlenmedi | Mac veya CI |
| 2.3 | **Android saha testi** | APK derlendi, cihazda çalıştırılmadı | Telefonda gerçek ağ taraması |
| 2.4 | **ONVIF gerçek kamerayla** | Ayrıştırma testli, canlı bağlantı yok | Hikvision/Dahua kamerası olan bir ağda tarama |
| 2.5 | **SNMP gerçek switch'le** | BER kodlaması testli, canlı sorgu yok | Yönetilebilir switch'te SNMP açıkken test |
| 2.6 | **Linux/macOS ARP ayrıştırma** | Birim testli, gerçek çıktı görülmedi | O platformlarda `ip neigh` / `arp -an` çıktısıyla karşılaştırma |

**Öncelik:** 2.4 ve 2.5 en kritik. Parmak izi motorunun tüm değeri bu iki
protokolün gerçekten çalışmasına bağlı.

---

## 3. Orijinal Roadmap'ten Kalanlar

README'deki yol haritasında olup henüz yapılmayanlar.

| # | İş | Değer | Efor | Not |
|---|---|---|---|---|
| 3.1 | **Zamanlanmış / arka plan taraması** | ⭐⭐⭐ | ⭐⭐⭐ | "Her gece 03:00'te tara, yeni cihaz çıkarsa bildir." Masaüstünde servis, mobilde WorkManager gerekir. Değişiklik tespiti (`ScanDiffService`) altyapısı zaten hazır. |
| 3.2 | **Varsayılan parola kontrolü** | ⭐⭐⭐ | ⭐⭐ | Kameralarda fabrika parolası denemesi (admin/12345, admin/admin). **Hukuki dikkat:** yetkisiz ağda kimlik doğrulama denemesi suç olabilir. SNMP gibi varsayılan kapalı + onaylı olmalı. |
| 3.3 | **PDF rapor** | ⭐⭐ | ⭐⭐ | Şu an CSV/JSON/metin var. Müşteri teslimi için PDF daha kurumsal durur. `pdf` paketi gerekir. **Engel:** `pdf` paketinin dahili Helvetica'sı (CP1252) Türkçe ş/ğ/ı/İ karakterlerini render edemez; düzgün rapor için **Türkçe glyph'li bir TTF font** paketlenmeli (ör. Roboto/NotoSans, ~150-500 KB asset). Font eklendiğinde iş küçük. |

---

## 4. Teknik Borç

Çalışmayı engellemiyor ama ileride sorun çıkarabilecek konular.

| # | Konu | Aciliyet | Not |
|---|---|---|---|
| 4.1 | **Play Store imzalama anahtarı** | Yüksek (yayına çıkılacaksa) | Release APK şu an **debug anahtarıyla** imzalı. Test için sorun değil, Play Store'a yüklenemez. Kendi keystore'u + `key.properties` gerekir. |
| ~~4.2~~ | ~~**MAC vendor DB boyutu**~~ | ✅ **v1.2.0'da yapıldı** — 10 MB JSON → 1.6 MB kompakt (%84). **DÜZELTME:** "APK'nın 55 MB olmasının ana sebebi" tespiti YANLIŞTI — APK asset'leri sıkıştırdığı için JSON zaten ~0.86 MB'a düşüyordu; kompakt ~0.55 MB (APK'da net ~0.31 MB kazanç). Gerçek kazançlar: **açılış parse hızı** (10→1.6 MB), **60 günlük indirme boyutu** ve **MA-M/MA-S doğruluk hatası düzeltmesi** (kayıtların %31'i artık doğru çözülüyor). |
| ~~4.7~~ | ~~**APK boyutunu gerçekten küçültme: split-per-abi / app bundle**~~ | ✅ **Yapıldı** (yayınlanmamış) — ⭐⭐⭐ değer, ⭐ efor. APK'nın ~%96'sı native kütüphane (`libflutter.so` + `libapp.so`, 3 ABI). `flutter build apk --split-per-abi` → arm64 için **54.8 MB yerine 19.7 MB** (2026-08-20'de yerelde doğrulandı: arm64 19.7 / v7a 17.4 / x64 21.1 MB). CI'a bağlandı (`.github/workflows/ci.yml`): Android işi artık ABI'ye bölünmüş APK'ları **ve** Play Store için app bundle üretip yapıt olarak yüklüyor (main push / manuel çalıştırmada). **Doğrulanacak:** ilk gerçek CI çalıştırmasında yapıtların üretildiğini görmek. |
| ~~4.3~~ | ~~**Parmak izi kataloğu güncellemesi**~~ | Orta | ✅ **Yapıldı** (yayınlanmamış) — `fingerprint_catalog_service.dart`: MAC DB deseniyle depodan uzaktan güncelleme, 14 günlük aralık, **sürüm kapısı** (yalnızca daha yüksek sürüm kabul edilir; `max(cache, bundled)`), atomik yazma, bozuksa pakete gömülüye geri düşme. **Kalan iş:** katalog `version`'ı bump edip depoya push edildiğinde gerçek indirmenin test edilmesi. |
| ~~4.4~~ | ~~**Riverpod 3.x geçişi**~~ | ✅ **Yapıldı** (yayınlanmamış) — 2.6.1 → 3.4.2. `StateNotifier`×2 → `Notifier` (build() + ref.onDispose), `StateProvider`×8 → tek generic `ValueController` üzerinden `NotifierProvider`, `AsyncValue.valueOrNull` → `.value`, tüm UI mutasyon siteleri `.set(...)`. Ayrıca csv 6→8, cupertino_icons 1.0.9 ve 27 transitive paket güncellendi. |
| ~~4.5~~ | ~~**Ağ maskesi tahmini**~~ | ✅ **Yapıldı** (yayınlanmamış) — `netmask_reader.dart`: gerçek ağ maskesi işletim sisteminden okunuyor (Linux `ip`, macOS `ifconfig`, Windows `ipconfig`; ARP okuyucu deseniyle). Artık /23, /25, /26 ağlar doğru aralıkta taranıyor. **Güvenlik:** yanlış/büyük maske kaçak taramaya yol açmasın diye üst sınır — /22'den geniş ağlar (< prefix) güvenli /24'e düşer. Okunamazsa /24 fallback (regresyon yok). |
| 4.6 | **Inter fontu** | Düşük | Tema `fontFamily: 'Inter'` tanımlıyordu ama font paketlenmemişti; tanım kaldırıldı. İstenirse font eklenip geri konabilir. |

---

## 5. Kullanım Sırasında Fark Edilebilecek Eksikler

Ürünü kullanırken "bu neden yok" dedirtebilecek küçük şeyler.

| # | İş | Değer | Efor |
|---|---|---|---|
| ~~5.1~~ | ~~Kılavuz adımlarına **tamamlandı işareti**~~ | ✅ **v1.2.0'da yapıldı** — kalıcı, ilerleme çubuğu + sıfırla |
| ~~5.2~~ | ~~Kılavuz içinde **arama**~~ | ✅ **v1.2.0'da yapıldı** — başlık/gövde/ipucu üzerinde canlı filtre |
| ~~5.3~~ | ~~Cihaz listesinde **sınıfa göre filtre**~~ | ✅ **v1.2.0'da yapıldı** — araç çubuğunda kaydırılabilir sınıf çipleri |
| ~~5.4~~ | ~~Tarama sonunda **özet**~~ | ✅ **v1.2.0'da yapıldı** — `ScanSummaryCard` |
| ~~5.5~~ | ~~Geçmiş taramaları **yan yana karşılaştırma** ekranı~~ | ✅ **v1.2.0'da yapıldı** — iki tarama seçici + diff, geçmiş app bar'ından açılır |
| ~~5.6~~ | ~~Cihaz notlarına **fotoğraf ekleme** (kameranın montaj konumu)~~ | ✅ **Yapıldı** (yayınlanmamış) — `device_photo_service.dart`: MAC anahtarlı yerel dosya (deterministik yol, atomik yazma). Cihaz detayına "Montaj Fotoğrafı" bölümü (ekle/değiştir/kaldır + tam ekran görüntüle). **Yeni bağımlılık yok** — mevcut `file_selector` kullanıldı (masaüstü dosya diyaloğu, mobil dosya/galeri seçici). **Olası geliştirme:** uygulama-içi kamera çekimi için `image_picker` (native izin gerektirir). **Doğrulanacak:** `file_selector.openFile` mobilde (Android/iOS) yeni bir kod yolu — export yalnızca masaüstünde kaydetme diyaloğunu kullanıyordu; gerçek telefonda görsel seçimi test edilmeli (bkz. §2). Çok açılı incelemede 5 kusur bulundu ve düzeltildi (değiştir sonrası bayat thumbnail, HEIC seçtirme, thumbnail tam-çözünürlük decode, sessiz silme hatası). |
| ~~5.7~~ | ~~**PoE bütçe hesaplayıcı**~~ | ✅ **v1.2.0'da yapıldı** — kamera kılavuzu PoE adımından açılıyor |
| ~~5.8~~ | ~~Yeni ekranların **koyu tema** gözden geçirmesi~~ | ✅ **Yapıldı** (yayınlanmamış) — ekranlar zaten `isDark` ile korunuyordu; ambient tema varsayılanına bağlı kalan 4 metin (kılavuz kod bloğu, kılavuz detay/keyFact, diff şerit satırı) açıkça temaya bağlandı. Koyu-tema render regresyon testi eklendi. |

---

## 6. Önerilen Sıra

Sınırlı zaman varsa şu sırayla ilerlemek en çok değer üretir:

**Önce (doğrulama):**
1. `2.4` ONVIF'i gerçek kamerayla test et → parmak izi motorunun tüm değeri buna bağlı
2. `2.3` Android'i sahada dene
3. `2.5` SNMP'yi gerçek switch'le test et

**Sonra (hızlı kazanç — hepsi ⭐ efor):**
- ~~`5.4` tarama sonu özeti~~ ✅ yapıldı
- ~~`5.3` sınıfa göre filtre~~ ✅ yapıldı
- ~~`5.1` kılavuz adım işaretleme~~ ✅ yapıldı
- `5.2` kılavuz içi arama · `5.7` PoE hesaplayıcı — kalan ⭐ efor işleri

**Ardından (yayın hazırlığı):**
1. `4.1` imzalama anahtarı — Play Store planı varsa
2. ~~`4.2` MAC DB küçültme~~ ✅ yapıldı (ama APK'yı küçültmedi — bkz. düzeltme)
3. `4.7` split-per-abi / app bundle — APK'yı gerçekten küçülten adım (54.8→19.6 MB)

**Uzun vadeli:**
3. `1.2` LLDP/CDP → `1.4` topoloji görselleştirme (ikisi bir paket)
4. `3.1` zamanlanmış tarama
5. `1.3` i18n

---

## 7. Yapılmayacaklar

Kayıt için: bunlar değerlendirildi ve **kapsam dışı** kabul edildi.

- **Aktif zafiyet taraması / exploit denemesi** — NetTara bir keşif ve
  envanter aracı; saldırı aracı değil. Açık portları listelemek ve riskli
  servisleri işaretlemek sınırdır.
- **Paket yakalama (pcap)** — sürücü seviyesi erişim gerektirir, Flutter'ın
  doğal kapsamı dışında.
- **Web sürümü** — tarayıcıda ham TCP/UDP soketi açılamaz; uygulamanın
  çekirdek işlevi web'de teknik olarak imkânsız. `PlatformCapabilities`
  içinde web zaten "tarama yapamaz" olarak işaretli.

---

## Not

Ekran görüntüsünde gönderdiğiniz `site:lastikciomer.com.tr` Google araması
NetTara ile ilgili görünmüyor — farklı bir proje (SEO/indeksleme kontrolü)
gibi duruyor. Bu backlog'a dahil etmedim. Onunla ilgili bir isteğiniz varsa
ayrıca söyleyin.
