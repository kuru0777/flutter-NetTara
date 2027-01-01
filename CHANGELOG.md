# Değişiklik Günlüğü

Bu projenin tüm önemli değişiklikleri bu dosyada belgelenir.

Biçim [Keep a Changelog](https://keepachangelog.com/tr/1.1.0/) standardına,
sürüm numaralandırması [Semantic Versioning](https://semver.org/lang/tr/)
kurallarına dayanır.

## [Yayınlanmamış]

İlk iki deneme sürümü gerçek bir telefonda ve Windows bilgisayarda çalıştırıldı;
bunlar oradan çıktı.

### Eklendi

- **Kameranın adresini değiştirme:** kamerayı seç, yeni adresi ve kameranın
  şifresini yaz; NetTara boş bir adres önerir, yazar ve kamerayı yeni adresinde
  arar. Hikvision, Dahua ve ONVIF kameralar. Şifre saklanmaz ve yalnız bir kez
  denenir. Windows'ta başka ağın adresindeki kameraya da ulaşır: bilgisayara
  yönetici izniyle geçici bir adres verir, iş bitince geri alır. Telefondan
  yalnız aynı ağdaki kamera değiştirilir.
- **Kameralar ekranı:** hangi kamera kayıp, hangisi yanlış ağda, hangisi başka
  bir cihazla aynı adreste, hangisi yerinde. Kayıp kamera son görüldüğü adres ve
  tarihle yazar, her durumda ne yapılacağı anlatılır. Ana ekranda özeti durur.
  Kayıtlar yerine göre ayrılır: bir müşterinin kamerası ötekinde kayıp çıkmaz.
- Hikvision (SADP) ve Dahua (DHIP) kendi dilleriyle aranıyor. ONVIF'i kapalı
  kamera ve fabrika adresinde kalmış kamera da bulunuyor. Arama yalnız
  sorar, ayara dokunmaz.
- Aynı adresi kullanan cihazlar ayrı ayrı gösteriliyor; eskiden biri
  görünmüyordu.
- Ağda hiç cihaz bulunamasa da kameralar aranıyor: tek kabloyla bilgisayara
  takılı kamera böyle bulunabilir.
- Windows bilgisayarların adı (NetBIOS), modem, TV ve yazıcıların UPnP
  duyurusu okunuyor. Telefonda MAC adresi görünmediği için tür çoğu zaman
  yalnız buradan anlaşılıyor.
- mDNS'te Android TV, iPhone, HomeKit, Axis kamera ve bilgisayar duyuruları;
  duyurudaki cihaz adı da gösteriliyor.
- Türü bilinmeyen cihazda web sayfasının başlığı ya da parola penceresinin adı
  gösteriliyor, cihazın neden tanınmadığı yazıyor.
- Taramayı yapan telefon ya da bilgisayar kendini tanıyor.
- Ubiquiti cihazlara (airMAX, UniFi, EdgeMAX) modeli ve adı soruluyor.
- Geçmişteki tarama artık yalnız liste değil: o günün haritası, bağlantıları
  ve adres paneliyle açılıyor.
- Telefonda, MAC adresini kendisi söyleyen cihazların (Windows, Ubiquiti,
  birçok kamera, AirPlay) adresi ve üreticisi okunuyor. SNMP açıksa modemin MAC
  tablosundan bütün ağ okunabiliyor.
- Windows'ta hiçbir kamera, yazıcı ya da modem duyuruya yanıt vermezse güvenlik
  duvarına bakılması gerektiği yazıyor.
- Adından belli olan switch, erişim noktası, modem ve telefonlar türünü alıyor
  (Reyee, TP-Link, Zyxel, MikroTik, Samsung, Huawei ve diğerleri).
- Taranan ağın dışında adres kullanan cihaz raporda ve kendi sayfasında
  belirtiliyor; yanlış adreste kalmış kamera böylece göze çarpıyor.

### Düzeltildi

- Ana ekrandaki harita, tarama bitip türler belli olduktan sonra da bütün
  cihazları soru işaretiyle gösteriyordu.
- Web sayfasının kodunda geçen "switch" ve "wireless" kelimeleri cihaz türü
  sanılıyordu; modem, switch ya da erişim noktası görünebiliyordu.
- Kameranın ONVIF'ten okunan modeli, web sunucusunun adıyla değişebiliyordu.
- PDF raporda MAC okunamayan taramada boş sütun, taranmayan ağ için boş panel
  çiziliyordu.
- Windows'ta açık portu olmayan cihaz, açık olduğu halde "yanıt vermiyor"
  görünüyordu; artık ping ile de soruluyor.
- Taramayı yapan bilgisayarın MAC adresi boş kalıyor, yanıt süresi olduğundan
  çok uzun yazıyordu.
- Windows'ta kapalı tek bir cihaz, bilgisayar adlarını soran aramanın tamamını
  susturuyordu.
- Adı önceki taramadan bilinen cihaz türsüz kalıyordu; HP bilgisayar yazıcı
  görünebiliyordu.
- Haritada bağlantı çizgisi adresin üstünden geçiyordu.

## [2.0.0]

Yeni arayüz, İngilizce ve müşteriye bırakılacak PDF rapor. Etiketlenmeden önce
gerçek kamera ve switch ile denenmesi gerekiyor (docs/SAHA_TESTI.md).

### Eklendi

- **Yeni arayüz.** Ağ, ortasında modem olan canlı bir harita olarak
  çiziliyor; cihazlar türüne göre renkli ve kümeli, tarama ışını taranan
  adreslerin oranı kadar dönüyor. Telefonda altta, geniş pencerede yanda
  gezinme. Sora yazı tipi ve Tabler simgeleri pakete gömülü.
- **Adres paneli:** 256 adres tek bakışta, Harita bölümünde.
- **Logo ve uygulama simgesi**, bütün platformlar için; Android'de uyarlanır ve
  tek renkli simge.
- **PDF rapor:** adres paneli, cihazlar, güvenlik bulguları; müşteri ve
  teknisyen adıyla.
- **İngilizce.** Arayüz, kılavuzlar ve cihaz tanıma nedenleri iki dilde.
- **Düzenli tarama:** uygulama açıkken seçilen aralıkla yeniden tarar.
- **En uzun boş aralık** ana ekranda; dokununca adres paneli açılıyor.
- Xiongmai (34567) ve Dahua (37777) kayıt cihazı portları tanınıyor.
- Yayın anahtarı desteği (`key.properties`) ve taslak sürüm iş akışı.

### Değişti

- Uygulama ilk açılışta koyu temada; Ayarlar'dan açık tema ya da sistem
  teması seçilebiliyor.
- "Ağ Gözlemi" ekranı Geçmiş bölümündeki "Cihazlar" sekmesine taşındı.
- Emin olunmayan tür tahminleri artık "Bilinmiyor" sayılıyor; önceden özette
  kamera ya da switch diye sayılabiliyordu.
- Windows ve Linux'ta uygulama artık `com.example` yerine kendi adını taşıyor;
  eski ayarlar ve cihaz adları ilk açılışta taşınıyor.
- Derleme Flutter 3.50, Gradle 9.5 ve Kotlin 2.4 ile yapılıyor.
- Android hedef sürümü 36'da sabit. 37'de yerel ağ için ayrı izin gerekiyor.
- **Lisans netleşti.** MIT metniyle altındaki ticari kısıt çelişiyordu. Artık tek
  metin var: kişilere ve 10'dan az çalışanı olan işletmelere ücretsiz, daha büyük
  kuruluşlara ücretli.

### Düzeltildi

- Tarama hızı ayarları uygulama yeniden açılana kadar etkisiz kalıyordu.

### Kaldırıldı

- Android'de kullanılmayan konum ve Wi-Fi bilgisi izinleri.

### Bu sürümle gelen önceki çalışmalar

#### Eklendi

- **Cihaz montaj fotoğrafı.** Cihaz detayına "Montaj Fotoğrafı" bölümü
  eklendi: bir cihaza (kameranın fiziksel montaj konumu gibi) fotoğraf
  iliştirilebilir, değiştirilebilir, kaldırılabilir ve tam ekran
  görüntülenebilir. Fotoğraf MAC adresine bağlı yerel bir dosyada saklanır
  (atomik yazma). Yeni bağımlılık gerektirmez; mevcut dosya seçici kullanılır
  (masaüstünde dosya diyaloğu, mobilde dosya/galeri seçici). Müşteri teslimi
  ve bakım kayıtları için. (BACKLOG 5.6)

- **Parmak izi kataloğu uzaktan güncelleme.** `fingerprints.json` artık MAC
  üretici veritabanıyla aynı desende depodan uzaktan güncelleniyor: yeni cihaz
  imzaları (üretici/port/protokol) eklemek için mağaza güncellemesi beklemek
  gerekmiyor. 14 günde bir kontrol edilir; yalnızca **daha yüksek sürümlü**
  bir katalog kabul edilir (`max(önbellek, pakete gömülü)` sürümünü geçmeli),
  atomik yazılır ve bozuk/eski indirme pakete gömülü kataloğun yerine geçemez.
  (BACKLOG 4.3)

- **mDNS (Bonjour) keşfi.** UDP 5353 çok noktaya yayınla yazıcı, AirPlay ve
  Chromecast cihazlarını kendi servis ilanlarından bulur. Cihaz "`_ipp._tcp`
  servisi yayınlıyorum" diye yanıt verir; bu, ONVIF'in kamera tarafında
  yaptığının aynısını yazıcı/medya tarafında yapar — tahmin yerine kanıt.
  Katalogdaki hazır `mdns_printer` / `mdns_airplay` / `mdns_googlecast`
  kuralları hiçbir değişiklik olmadan devreye girer. ONVIF gibi pasif ve
  güvenlidir; Ayarlar → Cihaz Tanımlama altından açılıp kapatılabilir,
  varsayılan açık. (BACKLOG 1.1)

- **Tarama karşılaştırma ekranı.** Geçmiş app bar'ındaki "Karşılaştır"
  butonu (en az iki tarama varsa görünür) herhangi iki taramayı yan yana
  koyar: iki açılır seçici, özet sayaçları (yeni / ayrılan / IP-değişen /
  port açılan / port kapanan) ve değişiklik listesi. Ana ekrandaki değişiklik
  şeridi yalnızca son iki taramayı gösterir; bu ekran teknisyenin kurulum
  günü ile bugünü (veya herhangi iki ziyareti) karşılaştırmasını sağlar.
  Karşılaştırma yönü **her zaman kronolojiktir** (eski → yeni); hangi
  taramanın hangi kutuya konulduğundan bağımsız olarak "yeni cihaz" /
  "ayrılan cihaz" etiketleri doğru kalır, seçilen yön açıkça gösterilir.
  Mevcut `ScanDiffService` altyapısı üzerine oturur; değişiklik satırı
  görünümü şeritle ortaklaştırıldı (`DiffChangeTile`).

#### Değiştirildi

- **Riverpod 3.x'e ve güncel paketlere geçildi.** `flutter_riverpod` 2.6.1 →
  3.4.2: `StateNotifier` sınıfları `Notifier`'a, `StateProvider`'lar tek bir
  generic `ValueController` üzerinden `NotifierProvider`'a taşındı;
  `AsyncValue.valueOrNull` → `.value`. `csv` 6 → 8 (yeni `Csv` encoder;
  rapor çıktısı — ';' ayraç + UTF-8 BOM — aynı), `cupertino_icons` 1.0.9 ve
  27 transitive bağımlılık güncellendi. Kullanıcıya yansıyan davranış
  değişmedi; 256 test geçiyor. (BACKLOG 4.4)

- **CI Android'i ABI'ye bölerek derliyor.** Sürekli entegrasyon iş akışı
  (`.github/workflows/ci.yml`) artık tek 54.8 MB'lık universal APK yerine
  ABI'ye bölünmüş APK'lar (arm64 ~20 MB) **ve** Play Store için app bundle
  üretip indirilebilir yapıt olarak yüklüyor (main push / manuel çalıştırmada;
  PR'larda yalnızca derleme doğrulanır). APK boyutunun asıl kaldıracı, native
  kütüphanelerin 3 ABI için tekrarlanmasını önleyen bu adımdır. (BACKLOG 4.7)

- **MAC üretici veritabanı kompaktlaştırıldı.** Pakete gömülü ~10 MB IEEE
  JSON'u, yalnızca kullanılan iki alanı (`macPrefix`, `vendorName`) taşıyan
  ~1.6 MB satır tabanlı biçime (`assets/mac-vendors.compact`, %84 küçük)
  dönüştürüldü. `tool/build_vendor_db.dart` bu dosyayı yeniden üretir;
  kaynak JSON depoda kalır (uzaktan güncelleme URL'si ona işaret eder) ama
  artık APK'ya paketlenmez. Kazanç: **açılış parse süresi** ve **60 günlük
  güncelleme indirmesi** belirgin küçülür.

  Not: Bu değişiklik APK boyutunu neredeyse hiç küçültmez (~0.3 MB) —
  APK, asset'leri zaten sıkıştırdığı için JSON pakette ~0.86 MB idi.
  APK'nın gerçek boyutu native kütüphanelerden gelir; onu küçültmek için
  `flutter build apk --split-per-abi` veya `appbundle` gerekir (bkz. BACKLOG 4.7).

- **Anlamsız üretici adları eleniyor.** "IEEE Registration Authority" (390
  kayıt) ve "Private" (227 kayıt), bir 24-bit bloğun daha küçük tahsislere
  bölündüğü ana blokların placeholder'larıdır; bir cihazın üreticisi gibi
  gösterilmeleri yanıltıcıydı. Artık bu MAC'ler "Bilinmiyor" döner.
- Temizleme ve filtreleme mantığı Flutter'dan bağımsız tek bir dosyaya
  (`lib/services/vendor_text.dart`) taşındı; hem çalışma zamanı hem asset
  üretim aracı aynı kaynağı kullanır, böylece asla farklı biçim üretemezler.

#### Düzeltildi

- **Gerçek ağ maskesi kullanılıyor (yalnızca /24 varsaymak yerine).** Dart
  arayüz maskesini vermediği için tüm ağlar /24 taranıyordu; /23, /25, /26
  gibi ağlarda yanlış aralık taranıyordu. Artık gerçek maske işletim
  sisteminden okunuyor (Linux `ip`, macOS `ifconfig`, Windows `ipconfig`).
  Yanlış/büyük maske tespitinin kaçak taramaya (/16 = 65k adres) yol açmaması
  için güvenlik üst sınırı var: /22'den geniş ağlar güvenli /24'e düşer,
  maske okunamazsa /24 varsayılır. (BACKLOG 4.5)
- **Koyu temada bazı metinler açık renge sabitlendi.** Kılavuz kod blokları,
  kılavuz detay/uyarı metinleri ve değişiklik şeridi satırları rengi ambient
  tema varsayılanından alıyordu; artık açıkça temaya bağlı (koyu/açık). (BACKLOG 5.8)
- **Keşif iptali hızlandırıldı.** ONVIF ve mDNS çok noktaya yayın keşifleri,
  tarama iptal edildiğinde tam zaman aşımı (~4.5 sn) boyunca beklemek yerine
  erken çıkıyor; "iptal ediliyor" durumunda takılma kalktı. (Çok açılı
  incelemede yakalandı.)
- **Masaüstünde cihaz kartlarında taşma.** Çok sütunlu masaüstü yerleşimi
  sabit yükseklikli grid hücreleri (148px) kullanıyordu; MAC satırı,
  "yanıt vermiyor" çipi ve iki satıra taşan portları olan yüksek kartlar
  hücreyi aşıp taşma çizgisi gösteriyordu. Artık her kartın içeriğine göre
  boy aldığı sütun tabanlı (masonry) yerleşim kullanılıyor.
- **Dar/çok-sütunlu düzende etiket taşmaları.** "ARP kaydı var, yanıt
  vermiyor" bilgi çipi ve araç çubuğundaki filtre çipleri dar kartlarda
  taşabiliyordu; metin artık esnek (gerekirse "…") ve filtre çipleri alt
  satıra kayabiliyor.
- **Üst başlık TabBar'ın üstüne biniyordu.** `SliverAppBar` daraltılmış
  yüksekliği (toolbar + TabBar = 131px) `expandedHeight` (130) değerinden
  büyüktü; "NetTara" başlığı sekmelere biniyordu. Yükseklik 150'ye çıkarıldı.
- **MA-M (28-bit) ve MA-S (36-bit) MAC blokları yanlış çözümleniyordu.**
  Veritabanı kayıtlarının %31'i 24-bitten uzun öneklerdir (IEEE'nin küçük
  tahsisleri). Eski kod bu önekleri belleğe alıyor ama aramada yalnızca
  ilk 24 bite baktığı için gerçek üreticiyi hiç bulamıyordu. Artık
  en-uzun-önek eşlemesi (36→28→24 bit) yapılıyor; bu bloklardaki cihazlar
  doğru üreticiye eşleniyor.
- **İndirilen üretici verisinin round-trip bozulması** (çok açılı incelemede
  yakalanan latent hata). Üretici adında satır sonu/tab karakteri olsaydı,
  60 günlük güncellemede indirilen veri kompakt satırı ikiye bölüp kaydı
  sessizce bozardı. Temizleme artık indirme yolunda da uygulanıyor.
- **Üretici önbelleği atomik yazılıyor.** Önce geçici dosyaya yazılıp yerine
  taşınıyor; yazma yarıda kesilse (uygulama öldürülür, disk dolar) geriye
  kısmi ama boş görünmeyen — dolayısıyla yedek listeye düşmeyen — bozuk bir
  önbellek kalmıyor.

## [1.2.0] - 2026-08-07

Cihaz tanımlama motoru ve teknisyen kılavuzu. Bu sürümün amacı, taramayı
"IP listesi" olmaktan çıkarıp **"ağda ne var"** sorusuna cevap verir hale
getirmek.

### Eklendi

- **Cihaz türü tespiti** — Veri tabanlı parmak izi kataloğu
  (`assets/fingerprints.json`) ile 15 cihaz sınıfı tanınır: IP kamera,
  NVR/DVR, yönetilebilir switch, router, erişim noktası, yazıcı, NAS,
  IP telefon, bilgisayar, mobil cihaz, medya cihazı, akıllı ev cihazı,
  UPS, endüstriyel cihaz, sanal makine.

  Puanlama **toplamalıdır**: her eşleşen sinyal puan ekler ve en yüksek
  puanlı sınıf kazanır. Eski `DeviceIconResolver` mantığı ilk eşleşmede
  duruyordu; 554 ve 9100 portları birlikte açık bir cihaz yanlış
  sınıflandırılabiliyordu.

  Yeni üretici veya port imzası eklemek için kod değiştirmek gerekmez —
  katalog bir asset dosyasıdır.

- **Protokol probe'ları** — Port açık olması cihazın *ne olduğunu*
  söylemez; bu probe'lar tahmini kanıta çevirir:

  | Probe | Ne yapar | Varsayılan |
  |---|---|---|
  | ONVIF WS-Discovery | Kamera kendini model adıyla tanıtır | Açık |
  | RTSP OPTIONS | Cihazın video kaynağı olduğunu kanıtlar | Açık |
  | HTTP banner/title | Sunucu ve model bilgisi okur | Açık |
  | SNMP `sysDescr` | Switch marka/model/firmware okur | **Kapalı** |

  SNMP varsayılan olarak kapalıdır ve açılmadan önce onay diyaloğu
  gösterir: `public` community string'iyle sorgu göndermek kurumsal
  ağlarda yetkisiz erişim denemesi olarak kaydedilebilir.

- **Tespit gerekçeleri görünür** — Cihaz detayında sınıflandırmanın neye
  dayandığı puanlarıyla listelenir ("RTSP portu açık +40", "Kamera
  üreticisi +55"). Kullanıcı sonuca ne kadar güveneceğini bilir.

- **Güven seviyeleri** — Belirsiz / Olası / Muhtemel / Yüksek olasılık /
  Doğrulandı. Protokol yanıtı olan sonuçlar "Doğrulandı" olur ve kartta
  dolu rozetle gösterilir; tahminler kenarlıklı rozetle.

- **Teknisyen kılavuzu** — Uygulama içinde, adım adım:
  * **Kamera kılavuzu:** kurulum öncesi hazırlık, boş IP bulma, PoE
    bütçesi, ONVIF → port → fabrika adresi → fiziksel katman sırasıyla
    kamera bulma, RTSP doğrulama, varsayılan parola riski, teslim raporu.
  * **Switch kılavuzu:** yönetilebilir/yönetilemez ayrımı, SNMP ile model
    okuma, MAC tablosundan port eşleme ve **yönetilemeyen switch'i
    dolaylı yollarla tespit etme** (birlikte kaybolan cihaz kümesi,
    üstteki switch'in MAC tablosunda tek portta çoklu MAC, port sayımı,
    kablo takibi).

  Kılavuzlar veri olarak tutulur (`assets/guides/*.json`); her adım
  `beklenen sonuç` ve `başarısızsa ne yap` alanları taşır.

- **Kılavuzdan çalışan eylemler** — Adımlardaki butonlar taramayı
  başlatır, ayarları açar, rapor üretir veya fabrika ayarı kamera
  aralıklarını (`192.168.1.0/24`) tarama listesine ekler.

- **Cihazdan kılavuza atlama** — Cihaz detayında "Bu cihaz için kılavuzu
  aç" butonu ilgili kılavuzu açar.

- **Tarama özetinde sınıf dağılımı** — Kaç kamera, kaç switch bulunduğu
  sayılır.

### Değiştirildi

- `DeviceIconResolver` içindeki gömülü üretici listeleri ve port
  eşlemeleri kaldırıldı; artık yalnızca sınıf sonucunu görselleştiriyor.
- Tarama hattına yeni bir aşama eklendi: **Cihaz türleri belirleniyor**.
- Ağ geçidi tespiti düzeltildi: router sınıflandırması yerel makinenin
  adresini değil, subnet'in ilk host adresini (tipik router konumu)
  kullanıyor.

### Düzeltildi

- **Android derlemesi çalışmıyordu** — `share_plus` Kotlin 2.x
  gerektiriyor (projede 1.8.22 vardı) → 2.2.20; `gradle.properties`
  8 GB heap istediği için Gradle daemon `insufficient memory` ile
  çöküyordu → 3 GB; Gradle 8.10.2/AGP 8.7.0 desteklenmek üzereydi →
  8.14.3 / 8.11.1.
- **Web sitesi butonu hiçbir şey yapmıyordu.** `canLaunchUrl`,
  Android 11+ üzerinde manifest'te `<queries>` girdisi olmadan http/https
  için her zaman `false` döner — kontrolün kendisi hatanın kaynağıydı.
  Kontrol kaldırıldı, manifest'e `VIEW`/`https`, `VIEW`/`http` ve
  `SENDTO`/`mailto` girdileri eklendi. Açılamazsa artık sessiz kalmıyor:
  adres panoya kopyalanıp uyarı gösteriliyor.
- **Dar telefon ekranlarında tarama butonu taşıyordu** (RenderFlex
  overflow); uzun etiketler (`Ekstrem Port Taraması`) sığmıyordu.

## [1.1.0] - 2026-08-07

Bu sürüm iki şeye odaklandı: **dokümantasyonun vaat ettiği ama kodda
karşılığı olmayan özellikleri gerçekten uygulamak** ve **tarama motorunu
Windows dışındaki platformlara açmak.**

### Eklendi

- **Platforma göre uyarlanan davranış** — Uygulama açılışta çalıştığı
  platformu tanır (`PlatformCapabilities`) ve davranışını buna göre
  ayarlar. Aradaki fark kozmetik değil işlevseldir: Android'de ARP tablosu
  root olmadan okunamaz, yani MAC adresi ve üretici bilgisi elde edilemez.

  | | Masaüstü | Mobil |
  |---|---|---|
  | MAC + üretici | ✅ | ❌ (OS izin vermiyor) |
  | Cihaz keşfi + port tarama | ✅ | ✅ |
  | Rapor çıktısı | Kaydetme diyaloğu | Paylaşım sayfası |
  | Eşzamanlı bağlantı | 256 | 64 (pil) |
  | Keşif zaman aşımı | 500 ms | 800 ms (Wi-Fi gecikmesi) |
  | Yaygın ağları tara | Açık | Kapalı (3000+ adres) |

  Kısıt sessizce yutulmaz: mobilde ana ekranda nedenini açıklayan,
  kapatılabilir bir bilgi şeridi gösterilir ve boş "MAC: —" satırı yerine
  satır tamamen gizlenir. Tüm bu değerler yalnızca **varsayılandır**;
  kullanıcı Ayarlar'dan değiştirebilir.
- **Duyarlı cihaz listesi** — Geniş masaüstü pencerelerinde cihaz kartları
  iki (≥900 px) veya üç (≥1500 px) sütuna geçer; telefonda tek sütun kalır.
- **Ağ değişiklik tespiti** — Son iki tarama karşılaştırılarak ağa katılan,
  ayrılan, IP'si değişen ve yeni port açan cihazlar raporlanır. Ana ekranda
  genişletilebilir bir uyarı şeridi olarak gösterilir. (README bu özelliği
  mevcut gibi anlatıyordu; kodda hiçbir karşılığı yoktu.)
- **Rapor dışa aktarma** — CSV (Excel uyumlu), JSON ve müşteri teslimi için
  okunabilir metin raporu. Masaüstünde kaydetme diyaloğu, mobilde paylaşım
  sayfası açılır.
- **Güvenlik değerlendirmesi** — Açık portlara göre cihaz başına risk
  seviyesi (yok / düşük / orta / yüksek) hesaplanır. Telnet, FTP, SMB, RDP
  gibi riskli servisler açıklamalarıyla işaretlenir.
- **Tarama iptali ve ilerleme göstergesi** — Tarama artık bir akış olarak
  yürür; yüzde, taranan adres sayısı, bulunan cihaz sayısı ve tahmini kalan
  süre gösterilir. "Durdur" butonuyla her an kesilebilir.
- **Cihaz etiketleme ve not** — Cihaza kalıcı isim ("Kamera 3 - Otopark
  Girişi") ve serbest not girilebilir. Etiketler MAC adresine bağlı olarak
  taramalar arasında korunur.
- **Cihaz detay paneli** — IP, MAC, üretici, ağ adı, yanıt süresi, ilk/son
  görülme, açık portlar ve güvenlik bulguları tek ekranda.
- **Arama, filtre ve sıralama** — IP / MAC / üretici / port üzerinden arama;
  "açık portu olanlar" ve "sadece çevrimiçi" filtreleri; IP, üretici, risk
  ve yanıt süresine göre sıralama.
- **Ağ arayüzü seçimi** — Kullanılabilir arayüzler listelenir ve seçilebilir;
  seçim kalıcı olarak saklanır.
- **Özel IP aralığı** — Ayarlardan CIDR biçiminde (`192.168.50.0/24`) tarama
  aralığı tanımlanabilir.
- **Ters DNS ile cihaz adı çözümleme** — Cihazların ağ adları bulunmaya
  çalışılır; kapatılabilir.
- **Veri yönetimi** — Veritabanı istatistikleri, 90 günden eski kayıtları
  temizleme ve tüm geçmişi silme.
- **Sürekli entegrasyon** — GitHub Actions ile biçim kontrolü, analiz, test
  ve Windows/Linux/macOS/Android derlemeleri.
- **Test altyapısı** — 91 test: birim testleri (ARP ayrıştırma, IP/CIDR
  hesaplamaları, tarama karşılaştırma, risk değerlendirmesi, model
  serileştirme, platform varsayılanları) ve widget smoke testleri. Smoke
  testleri tüm UI ağacının derlenmesini zorlar ve hem telefon hem geniş
  masaüstü genişliğinde düzen taşmasını kontrol eder.

### Değiştirildi

- **Tarama motoru platformdan bağımsız hale getirildi.** ARP tablosu okuma
  `ArpTableReader` soyutlamasına taşındı; Windows (`arp -a`, İngilizce ve
  Türkçe yerelleştirme), macOS/BSD (`arp -an`) ve Linux/Android
  (`ip neigh` + `arp -an` yedeği) ayrı ayrı desteklenir. ARP okunamayan
  platformlarda tarama TCP yanıtlarıyla devam eder.
- **Host keşfi çoklu porta çıkarıldı.** Eskiden yalnızca port 7 (echo)
  deneniyordu; çoğu modern cihazda bu servis kapalı olduğu için cihazlar
  gözden kaçıyordu. Artık 80, 443, 22, 445, 554, 8080 ve 7 denenir ve
  "bağlantı reddedildi" yanıtı da cihazın varlığı olarak sayılır.
- **Eşzamanlılık sınırlandırıldı.** Ekstrem tarama eskiden 3000'den fazla
  soketi aynı anda açıyor, işletim sisteminin soket limitine takılıp
  cihazların yanıt vermiyor görünmesine yol açıyordu. Artık eşzamanlı
  bağlantı sayısı ayarlanabilir (varsayılan 256).
- **Ağ arayüzü seçimi düzeltildi.** Eskiden listedeki ilk arayüz
  körlemesine kullanılıyordu; VMware, VirtualBox, Hyper-V, WSL veya Docker
  adaptörü olan makinelerde yanlış subnet taranıyordu. Sanal adaptörler
  artık tanınıp geri plana atılır.
- **Statik/dinamik IP tespiti yeniden yazıldı.** Eski kural "birden fazla IP
  görüldüyse dinamik" idi; DHCP rezervasyonlu cihazlar yanlış sınıflanıyor,
  aylar önce bir kez IP değiştiren cihaz sonsuza kadar "dinamik" kalıyordu.
  Yeni değerlendirme son 14 günlük pencereyi, toplam gözlem süresini ve
  gözlem sayısını dikkate alır; sonuca bir güven seviyesi eşlik eder.
- **Zaman aşımı ayarları ayrıldı.** Keşif ve port taraması için tek bir
  değer kullanılıyordu; artık ikisi ayrı ayarlanır.
- **Port listesi genişletildi.** IPP (631) ve JetDirect (9100) portları
  `PortServiceMapper`'da tanımlıydı ama hiç taranmıyordu — yazıcılar asla
  bulunamıyordu. Liste 18 porta çıkarıldı ve tarayıcıyla senkronize edildi.
- **MAC üretici listesi arka planda ayrıştırılıyor.** ~10 MB'lık JSON her
  açılışta ana izlekte işlendiği için uygulama başlangıcı donuyordu; artık
  ayrı bir izlekte (`compute`) çözümlenir.
- **Üretici listesi indirmesi doğrulanıyor.** Gelen yanıt eskiden ne olursa
  olsun diske yazılıyordu; bozuk bir yanıt kalıcı olarak önbelleğe alınıp
  uygulamayı üreticisiz bırakabiliyordu. Artık şema ve kayıt sayısı
  kontrol edilir.
- **Geçmiş budanıyor.** Tarama geçmişi sınırsız büyüyordu; artık en yeni
  200 kayıt saklanır (ayarlanabilir) ve IP gözlemleri için retention
  politikası uygulanır.
- **Cihaz renkleri kararlı hale getirildi.** `String.hashCode` Dart'ta
  çalışmalar arasında sabit olmadığı için üretici renkleri her açılışta
  değişiyordu; deterministik bir karma kullanılıyor.
- Bağımlılıklar güncellendi: `network_info_plus` 8.x, `process_run` 1.x,
  `intl` 0.20, `http` 1.6, `flutter_lints` 6.0.
- **Kod üretimi kaldırıldı.** Projedeki tek üretilen dosya tek bir
  provider içeriyordu; bunun için `build_runner` + `riverpod_generator`
  zinciri taşımak derleme ve CI süresine orantısız yük bindiriyor, ayrıca
  bayat üretilmiş dosya kaynaklı hatalara zemin hazırlıyordu. Provider
  elle yazıldı; `build_runner`, `riverpod_generator` ve
  `riverpod_annotation` bağımlılıkları kaldırıldı. Kurulum artık yalnızca
  `flutter pub get` gerektiriyor.

### Düzeltildi

- **Proje Flutter 3.44 ile derlenmiyordu.** `ThemeData.cardTheme` artık
  `CardThemeData` bekliyor; `CardTheme` ataması iki derleme hatası
  veriyordu. (`flutter test` ve `flutter run` çalışmıyordu.)
- **"Aktif" cihaz sayacı sahteydi.** Ana ekrandaki istatistik kartında
  "Toplam" ve "Aktif" aynı değere bağlanmıştı, yani her zaman aynı sayıyı
  gösteriyordu. Kart artık gerçek çevrimiçi, riskli ve yeni cihaz
  sayılarını gösteriyor.
- **Uygulama kapanışında çökme.** `ScanController.dispose()` içinde
  `ref.read(...)` çağrılıyordu; ProviderContainer o noktada çoktan yok
  edilmiş olduğu için `Bad state: Tried to read a provider from a
  ProviderContainer that was already disposed` hatası atılıyordu. Servis
  referansı artık kurulumda saklanıyor. (Yeni eklenen smoke testi
  tarafından yakalandı.)
- **`NetworkStatsCard` kaydırma dinleyicisini sökmüyordu**, widget yok
  edildikten sonra da tetikleniyordu.
- Yayın (`ff:ff:...`) ve çok-noktaya-yayın (`01:00:5e:...`, `33:33:...`)
  ARP girdileri artık cihaz olarak listelenmiyor.
- ARP tablosunda görünüp TCP'ye yanıt vermeyen cihazlar kaybolmuyor;
  "yanıt vermiyor" olarak işaretleniyor.
- Türkçe Windows'ta ARP çıktısındaki `dinamik`/`statik` sütunu artık
  tanınıyor (eskiden yalnızca İngilizce çıktı ayrıştırılıyordu).
- macOS `arp` çıktısındaki kısaltılmış MAC sekizlileri (`0:1e:c9:1:2:3`)
  normalize ediliyor.
- Kullanılmayan `dart_ping` bağımlılığı kaldırıldı; `network_info_plus`
  fiilen kullanılmaya başlandı.
- `fontFamily: 'Inter'` tanımlıydı ama font paketlenmemişti; Flutter
  sessizce varsayılana düşüyordu. Tanım kaldırıldı.
- Kullanılmayan `sembast` import'u ve bayat `providers.g.dart` çıktısı
  temizlendi.
- **Android derlemesi çalışmıyordu.** Üç ayrı sorun vardı:
  * `share_plus` Kotlin 2.x gerektiriyor, projede Kotlin 1.8.22 vardı →
    2.2.20'ye yükseltildi.
  * `gradle.properties` 8 GB heap + 4 GB metaspace istiyordu; çoğu
    makinede ayrılamadığı için Gradle daemon `insufficient memory` ile
    çöküyordu → 3 GB + 1 GB.
  * Gradle 8.10.2 ve AGP 8.7.0 Flutter tarafından desteklenmek üzereydi →
    8.14.3 / 8.11.1.
- **Dar ekranda tarama butonu taşıyordu** (RenderFlex overflow); uzun
  etiketler (`Ekstrem Port Taraması`) telefon genişliğine sığmıyordu.
  Metin artık esnetilebilir.
- `withOpacity` (81 kullanım), `Radio.groupValue`/`onChanged` ve
  `Switch.activeColor` deprecated API'leri güncellendi. `flutter analyze`
  90 uyarıdan 0'a indi.

### Paket Kimliği

- Dart paket adı `ip_scanner_app` → `nettara`.
- Android `applicationId` ve `namespace`: `com.example.ip_scanner_app` →
  `com.nettara.app`. (`com.example.*` ile Play Store'a yükleme reddedilir.)
- Android uygulama etiketi `ip_scanner_app` → `NetTara`.
- iOS/macOS bundle kimliği `com.example.ipScannerApp` → `com.nettara.app`.
- macOS `PRODUCT_NAME` ve iOS `CFBundleName`/`CFBundleDisplayName` →
  `NetTara`.
- Windows CMake hedefi ve binary adı → `NetTara`.
- Android ağ izinleri (`INTERNET`, `ACCESS_NETWORK_STATE`,
  `ACCESS_WIFI_STATE`, `ACCESS_FINE_LOCATION`) eklendi.
- macOS sandbox yetkileri (`network.client`,
  `files.user-selected.read-write`) eklendi — bunlar olmadan sandbox
  altında tüm giden bağlantılar sessizce reddediliyordu.

### Bilinen Sınırlamalar

- **Android'de MAC adresi ve üretici bilgisi gösterilemez.** İşletim
  sistemi ARP tablosuna root olmadan erişim vermiyor. Buna bağlı olan
  Ağ Gözlemi (statik/dinamik analizi) ve cihaz etiketleme özellikleri de
  mobilde kullanılamaz. Cihaz keşfi ve port taraması normal çalışır.
- Android APK derlemesi doğrulandı; Linux ve macOS desteği kod düzeyinde
  eklendi ancak bu platformlarda derleme/saha testi yapılmadı.
- Uygulama arayüzü yalnızca Türkçedir; çoklu dil desteği henüz yok.
- Ağ maskesi Dart tarafından sağlanmadığı için /24 varsayılır; farklı
  maskeler için Ayarlar'dan özel CIDR girilmelidir.

## [1.0.0] - 2025

- İlk sürüm: Windows üzerinde basit/gelişmiş/ekstrem ağ taraması, MAC
  üretici tanımlama, port taraması, tarama geçmişi ve IP gözlemi.
