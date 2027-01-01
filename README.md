<div align="center">

<img src="brand/icon.svg" width="112" alt="NetTara"/>

# NetTara

**Ağda ne var, hangi adres boş?** IP kamera ve switch kuranlar için ağ tarayıcı.

[![CI](https://github.com/kuru0777/flutter-NetTara/actions/workflows/ci.yml/badge.svg)](https://github.com/kuru0777/flutter-NetTara/actions/workflows/ci.yml)

[Türkçe](#türkçe) · [English](#english)

<img src="assets/screenshots/phone-result.png" width="230" alt="Tarama sonucu"/>
<img src="assets/screenshots/phone-cameras.png" width="230" alt="Kaybolan kameralar"/>
<img src="assets/screenshots/phone-camera-address.png" width="230" alt="Kameranın adresini değiştirme"/>
<img src="assets/screenshots/phone-addresses.png" width="230" alt="Adres paneli"/>

<img src="assets/screenshots/desktop-result-en-light.png" width="720" alt="NetTara on a desktop, light theme"/>

<sub>Ekranlardaki ağ ve cihazlar uydurmadır. / The network and devices shown are invented.</sub>

</div>

## Türkçe

Yeni kamerayı takmadan önce boş adresi bulur, taktıktan sonra ağa gelip
gelmediğini gösterir, iş bitince müşteriye bırakılacak raporu çıkarır.

### Ne yapar

- **Canlı harita:** Ortada modem, çevresinde türüne göre renkli ve kümelenmiş
  cihazlar. Tarama sürerken ışın döner, bulunan cihaz yerine oturur. Cihaza
  dokununca ayrıntısı açılır; Harita bölümünde iki parmakla büyür.
- **Kaybolan kameralar:** Hangi kamera kayıp ve en son nerede görüldü, hangisi
  yanlış ağda kalmış, hangi ikisi aynı adreste. ONVIF'i kapalı Hikvision ve Dahua
  kameralar da üreticilerinin kendi aramasıyla bulunur.
- **Kameranın adresini değiştirme:** Hikvision, Dahua ve ONVIF kameraya yeni
  adresini NetTara'dan yazarsın; boş adresi önerir, sonra kamerayı orada bulur.
  Kameranın şifresi gerekir, saklanmaz. Kamera başka bir ağın adresindeyse
  Windows sürümü gerekir.
- **Adres paneli:** 256 adresi tek bakışta gösterir. Dolu ve boş adresler
  ayrı görünür, en uzun boş aralık altında yazar. Bir kareye dokununca o
  adresteki cihaz açılır.
- **Cihaz tanıma:** Kamera, kayıt cihazı, switch, modem, yazıcı ve diğerlerini
  üretici, port, ONVIF, mDNS, UPnP ve (açarsan) SNMP bilgisinden ayırır. Neden öyle
  dediğini de yazar.
- **Ne değişti:** İki tarama arasında gelen, giden, adresi değişen cihazları ve
  yeni açılan portları listeler. NetTara açıkken ağı aralıklarla kendisi de
  tarayabilir.
- **Bağlantılar:** Hangi cihaz neyin arkasında. Bilgisayarda LLDP/CDP ile bağlı
  olduğun switch'i ve portu okur.
- **Rapor:** PDF, CSV, JSON ya da düz metin.
- **Kılavuz ve PoE hesabı:** Kablo ucundan kamera şifresine adım adım kurulum;
  switch'in gücü kameralara yeter mi, hesaplar.
- **Türkçe ve İngilizce**, açık ve koyu tema.

### Telefonda ve bilgisayarda fark

| | Windows, Linux, macOS | Android |
|---|---|---|
| Cihaz bulma, port taraması, ONVIF | ✅ | ✅ |
| MAC adresi ve üretici | ✅ | Kendini söyleyen cihazlarda |
| Cihaza ad, not, fotoğraf | ✅ | MAC'i okunan cihazlarda |
| LLDP/CDP ile switch portu | ✅ (Windows'ta [Npcap](https://npcap.com) ister) | ❌ |

Android, uygulamalara ağdaki MAC listesini göstermez. Telefonda yalnız MAC'ini
kendisi söyleyen cihazlar (Windows, Ubiquiti, birçok kamera) ve SNMP açıksa
modemin tablosu okunabilir.

### Kur

Yayınlanmış bir sürüm varsa [Releases](https://github.com/kuru0777/flutter-NetTara/releases)
sayfasından indir. Windows için zip'i bir klasöre açıp `NetTara.exe`'yi
çalıştırman yeter. Kaynaktan çalıştırmak için Flutter 3.50 gerekir:

```bash
git clone https://github.com/kuru0777/flutter-NetTara.git
cd flutter-NetTara
flutter pub get
flutter run -d windows   # linux, macos ya da telefonun kimliği
```

### Geliştir

```bash
flutter analyze
flutter test
flutter test test/tools/render_screens.dart   # assets/screenshots'ı yeniden çizer
python3 brand/make_icons.py                   # bütün simgeleri yeniden üretir
```

- Renkler tek yerdedir: `lib/ui/design/nt_colors.dart`. Simgeler aynı
  renkleri `brand/make_icons.py` içinde tutar.
- Metinler `lib/l10n/*.arb`, cihaz kuralları `assets/fingerprints.json`,
  kılavuzlar `assets/guides/` içindedir.
- Gerçek cihazla deneme adımları: [docs/SAHA_TESTI.md](docs/SAHA_TESTI.md)
- Sürüm çıkarma ve imza anahtarı: [docs/YAYIN.md](docs/YAYIN.md)
- Yapılmayanlar ve nedenleri: [BACKLOG.md](BACKLOG.md)

### Sorumluluk

Yalnız kendi ağını ya da taramak için izin aldığın ağı tara. NetTara parola
denemez, açık aramaz; yalnız kimin yanıt verdiğine ve hangi portun açık
olduğuna bakar.

---

## English

NetTara is a network scanner for people who install IP cameras and switches.
It finds a free address before you mount the camera, shows whether the camera
came up afterwards, and prints the hand-over report when the job is done.

### What it does

- **Live map:** the router in the middle, devices around it coloured and
  clustered by type. A beam sweeps while scanning and each device drops into
  place. Tap one for its details; pinch to zoom in the Map section.
- **Lost cameras:** which camera is missing and where it was last seen, which
  one sits on the wrong network, which two share an address. Hikvision and
  Dahua cameras with ONVIF turned off are found with their makers' own search.
- **Address panel:** all 256 addresses at a glance, with the longest free
  range spelled out. Tap a cell to open the device on it.
- **Device identification:** tells cameras, recorders, switches, routers,
  printers and others apart from vendor, ports, ONVIF, mDNS, UPnP and (opt-in) SNMP,
  and says why it thinks so.
- **What changed:** devices that joined, left or moved, and newly opened ports,
  between any two scans. It can rescan on an interval while the app is open.
- **Links:** what sits behind what. On a desktop it reads the switch and port you
  are plugged into over LLDP/CDP.
- **Reports:** PDF, CSV, JSON or plain text.
- **Guides and PoE budget:** step-by-step installation, and whether the switch
  can power the cameras.
- **Turkish and English**, light and dark.

### Phone and desktop

| | Windows, Linux, macOS | Android |
|---|---|---|
| Discovery, port scan, ONVIF | ✅ | ✅ |
| MAC address and vendor | ✅ | Only for devices that state it |
| Device names, notes, photos | ✅ | For devices with a known MAC |
| Switch port over LLDP/CDP | ✅ (needs [Npcap](https://npcap.com) on Windows) | ❌ |

Android does not let apps read the network's MAC list. On a phone, only devices
that state their own MAC (Windows, Ubiquiti, many cameras) and, with SNMP on,
the router's table can be read.

### Install and build

Published builds, when there are any, are on the
[Releases](https://github.com/kuru0777/flutter-NetTara/releases) page. From
source you need Flutter 3.50:

```bash
flutter pub get
flutter run -d windows   # or linux, macos, a device id
flutter test
```

### Use it responsibly

Scan only networks you own or have permission to scan. NetTara does not try
passwords or look for exploits.

## Lisans / License

Kişilere ve **10'dan az çalışanı olan işletmelere ücretsiz**, ticari kullanım
dahil. 10 ve daha çok çalışanı olan kuruluşlar kullanmadan önce ücretli lisans
alır: [mehmetkuru0777@gmail.com](mailto:mehmetkuru0777@gmail.com). Kod
herkese açıktır ama lisans bir açık kaynak lisansı değildir. Tam metin:
[LICENSE](LICENSE)

Free for individuals and **businesses with fewer than 10 employees**, commercial
use included. Organizations with 10 or more employees need a paid licence first.
The source is public, but this is not an open source licence. Full text:
[LICENSE](LICENSE)

Yazı tipi / Font: [Sora](https://github.com/sora-xor/sora-font) (OFL 1.1) ·
Simgeler / Icons: [Tabler Icons](https://github.com/tabler/tabler-icons) (MIT)
