# NetTara - Advanced Network Scanner 🌐

[![Flutter](https://img.shields.io/badge/Flutter-3.x-blue.svg)](https://flutter.dev/)
[![Dart](https://img.shields.io/badge/Dart-3.x-blue.svg)](https://dart.dev/)
[![Platform](https://img.shields.io/badge/Platform-Windows%20%7C%20Linux%20%7C%20macOS%20%7C%20Android-lightgrey.svg)](https://flutter.dev/multi-platform)
[![License](https://img.shields.io/badge/License-MIT%20(ticari%20kısıt)-green.svg)](LICENSE)

<div align="center">
  <img src="assets/screenshots/01.png" alt="NetTara Main Interface" width="600"/>
  <p><em>NetTara - Modern Network Scanner Interface</em></p>
</div>

## Language / Dil Seçimi

🇺🇸 [English](#english) | 🇹🇷 [Türkçe](#turkce)

---

## English

NetTara is a powerful, modern network scanning application built with Flutter. It provides comprehensive network analysis capabilities including device discovery, MAC vendor identification, port scanning, and intelligent IP address monitoring with a completely modular and maintainable codebase.

### 🎥 Perfect for Security Camera Installers

<div align="center">
  <img src="assets/screenshots/02.png" alt="Device Discovery" width="500"/>
  <p><em>Real-time device discovery with vendor identification</em></p>
</div>

**Why Camera Installers Love NetTara:**

- **🔍 IP Camera Setup**: Quickly discover available IP addresses before installing new cameras to avoid conflicts
- **🌐 Network Mapping**: Understand the complete network topology including routers, switches, and existing devices
- **⚡ Troubleshooting**: Instantly verify if cameras are properly connected to the network and identify connectivity issues
- **📊 DHCP Analysis**: Monitor which IP addresses are static vs dynamic to ensure stable camera connections
- **🔒 Security Assessment**: Detect unauthorized devices on the network and verify proper network segmentation
- **📝 Documentation**: Generate comprehensive network reports for client handover and maintenance records

**Common Use Cases:**
- Pre-installation network survey and planning
- IP address allocation and conflict prevention
- Post-installation verification and testing
- Network troubleshooting and maintenance
- Security auditing and compliance checking

### ✨ Key Features

#### 🔍 **Advanced Network Scanning**

<div align="center">
  <img src="assets/screenshots/03.png" alt="Advanced Scanning Options" width="500"/>
  <p><em>Multiple scanning modes for different use cases</em></p>
</div>

- **Simple Scan**: Quick local network discovery
- **Advanced Scan**: Extended network range scanning  
- **Extreme Scan**: Comprehensive network and port analysis
- Real-time device detection with ARP table integration
- Automatic network interface detection

#### 🏷️ **Device Identification**
- **MAC Vendor Detection**: Identify device manufacturers using extensive MAC address database
- **Smart Device Categorization**: Automatic device type recognition
- **Visual Device Icons**: Intuitive icons based on device types and vendors
- **Color-coded Organization**: Vendor-based color coding for easy identification

#### 🔌 **Port Analysis**
- **Common Port Scanning**: Detect open ports on discovered devices
- **Service Identification**: Map ports to known services (HTTP, SSH, FTP, etc.)
- **Security Assessment**: Identify potentially vulnerable services
- **Detailed Port Information**: Comprehensive port and service details

#### 📊 **Intelligent Monitoring**

<div align="center">
  <img src="assets/screenshots/04.png" alt="Network Observation" width="500"/>
  <p><em>IP address monitoring and static vs dynamic detection</em></p>
</div>

- **IP Address Tracking**: Monitor IP address changes over time
- **Static vs Dynamic Detection**: Intelligently determine if devices use static or dynamic IP addresses
- **Historical Analysis**: Track device behavior patterns
- **Network Change Alerts**: Compares the last two scans and reports devices that joined, left, changed IP, or opened a new port

#### 🎨 **Modern User Interface**

<div align="center">
  <img src="assets/screenshots/05.png" alt="Scan History" width="500"/>
  <p><em>Comprehensive scan history with detailed device information</em></p>
</div>

- **Gradient Design**: Beautiful, modern UI with smooth gradients
- **Dark/Light Themes**: Automatic system theme detection with manual override
- **Responsive Layout**: Optimized for different screen sizes
- **Smooth Animations**: Fluid transitions and interactions
- **Material Design 3**: Latest Material Design principles

#### ⚙️ **Customizable Settings**

<div align="center">
  <img src="assets/screenshots/06.png" alt="Settings Panel" width="500"/>
  <p><em>Comprehensive settings for customization and performance tuning</em></p>
</div>

- **Ping Timeout Configuration**: Adjustable network timeout settings (500-5000ms)
- **Theme Selection**: Light, Dark, or System theme options
- **Scan History Management**: Clear and manage scan history
- **Performance Optimization**: Configurable scanning parameters

#### 🏗️ **Clean Architecture**
- **Modular Codebase**: specialized widgets for maintainability
- **Single Responsibility**: Each component has a focused purpose
- **Reusable Components**: Widget-based architecture for scalability
- **Tested**: 68 unit tests over the models, services and utilities

### 🚀 Getting Started

#### Prerequisites
- Flutter SDK 3.24 or higher (tested on 3.44)
- Dart SDK 3.7 or higher
- A desktop (Windows/Linux/macOS) or Android toolchain

#### Installation

1. **Clone the repository**
```bash
git clone https://github.com/kuru0777/flutter-NetTara.git
cd flutter-NetTara
```

2. **Install dependencies**
```bash
flutter pub get
```

3. **Run the application**
```bash
flutter run -d windows   # or: linux / macos / <android-device-id>
```

> No code generation step is required — the project has no `build_runner`
> dependency.

### 📱 Usage Guide

#### Basic Network Scanning
1. Launch NetTara
2. Select **"Simple Scan"** tab for quick local network discovery
3. Click the **"Start Scan"** button
4. View discovered devices with their IP addresses, MAC addresses, and vendor information

#### Advanced Network Analysis
1. Switch to **"Advanced Scan"** tab
2. Enable **"Port Scanning"** if needed
3. Configure scan parameters in Settings
4. Start comprehensive network analysis
5. Review detailed device information including open ports

#### IP Address Monitoring
1. Navigate to **"Network Observation"** from the top menu
2. View historical IP address data for each device
3. Analyze static vs dynamic IP assignment patterns
4. Monitor network changes over time

#### Managing Scan History
1. Access **"Scan History"** from the top menu
2. View previous scan results with timestamps
3. Compare network states across different time periods
4. Clear old history data when needed

### 🛠️ Technical Architecture

#### Core Technologies
- **Flutter Framework**: Cross-platform UI development
- **Riverpod**: State management and dependency injection
- **Sembast**: NoSQL database for local data storage
- **SharedPreferences**: User settings persistence

#### Modular Architecture
The application follows a clean, modular architecture with specialized components:

##### **Theme System**
- `lib/theme/app_theme.dart` - Centralized theme management
- `lib/ui/common/app_colors.dart` - Color palette system
- `lib/ui/common/app_styles.dart` - Consistent styling
- `lib/ui/common/common_widgets.dart` - Reusable UI components

##### **Settings Module** (3 widgets)
- `theme_settings_card.dart` - Theme selection interface
- `timeout_slider_card.dart` - Ping timeout configuration
- `support_card.dart` - Support and contact information

##### **History Module** (8 widgets)
- `history_detail_header.dart` - Scan detail headers
- `history_empty_state.dart` - Empty state displays
- `history_device_card.dart` - Device information cards
- `history_app_bar.dart` - Navigation headers
- `clear_history_dialog.dart` - Confirmation dialogs
- `history_list_empty_state.dart` - List empty states
- `history_list_item.dart` - History list items
- `history_loading_error_states.dart` - Loading/error states

##### **Network Observation Module** (5 widgets)
- `network_observation_header.dart` - Section headers
- `network_observation_info_card.dart` - Information displays
- `network_observation_empty_state.dart` - Empty state handling
- `network_device_history_card.dart` - Device history cards
- `network_observation_loading_error.dart` - State management

#### Project Structure
```
lib/
├── models/           # Device, scan config, scan progress, IP history
├── services/
│   ├── arp/          # Platform-specific ARP table readers
│   ├── network_scan_service.dart   # Cancellable streaming scan engine
│   ├── network_interface_service.dart
│   ├── scan_diff_service.dart      # Change detection between scans
│   ├── export_service.dart         # CSV / JSON / text reports
│   ├── history_service.dart        # Sembast storage + retention
│   ├── mac_vendor_service.dart
│   └── settings_service.dart
├── providers/        # Riverpod providers and state management
├── theme/            # Centralized theme configuration
├── utils/            # IP/CIDR math, port-to-service mapping, colors
└── ui/
    ├── common/       # Shared UI components and styles
    ├── screens/      # Main application screens
    └── widgets/      # Modular, reusable widget components
        ├── settings/
        ├── history/
        └── network_observation/

test/                 # 68 unit tests (models, services, utils)
```

#### Scan Pipeline

The scan runs as a `Stream<ScanProgress>` so it can report progress and be
cancelled at any point:

1. **Discovery** — bounded-concurrency TCP probes across the target ranges
   (`connection refused` also counts as a live host)
2. **ARP resolution** — platform-specific ARP table read, MAC → vendor lookup
3. **Hostname resolution** — reverse DNS (optional)
4. **Port scan** — only in Extreme mode
5. **Persist** — saved to Sembast, old records pruned

#### Code Quality
- **`flutter analyze`: 0 issues** (was 90, including 2 compile errors)
- **68 unit tests** covering ARP parsing, IP/CIDR math, scan diffing,
  risk scoring and model serialization
- **Modular widget architecture**: single-responsibility components
- **Platform abstraction**: scan engine has no OS-specific code paths in
  its core; ARP handling is isolated behind `ArpTableReader`

### 🔧 Development

#### Building for Release
```bash
flutter build windows --release
flutter build linux   --release
flutter build macos   --release
flutter build apk     --release
```

#### Running Tests
```bash
flutter test
flutter analyze
```

#### Contributing
1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

### 📋 Roadmap

**Done in v1.1**
- [x] Export functionality (CSV, JSON, printable text report)
- [x] Network change detection and alerts
- [x] Security assessment (per-device risk scoring)
- [x] Cross-platform scan engine (Windows / Linux / macOS / Android)
- [x] Cancellable scans with live progress
- [x] Custom IP ranges (CIDR) and network interface selection
- [x] Device labelling and notes

**Planned**
- [ ] Field testing on Linux, macOS and Android
- [ ] Network topology visualization
- [ ] Scheduled/background scanning with push alerts
- [ ] Multi-language localization (UI is Turkish-only today)
- [ ] Service banner grabbing and default-credential checks

### 📱 Platform-Adaptive Behaviour

NetTara detects its host platform at startup and adapts. The difference is
functional, not cosmetic: on Android the OS does not expose the ARP table
without root, so MAC addresses and vendor names cannot be obtained.

| | Windows / Linux / macOS | Android |
|---|---|---|
| Device discovery | ✅ | ✅ |
| Port scan + risk assessment | ✅ | ✅ |
| MAC address + vendor | ✅ | ❌ |
| Static/dynamic IP analysis | ✅ | ❌ (needs MAC) |
| Device labelling | ✅ | ❌ (needs MAC) |
| Report output | Save dialog | Share sheet |
| Concurrent sockets | 256 | 64 (battery) |
| Discovery timeout | 500 ms | 800 ms |
| Scan common subnets | On | Off |

The limitation is never swallowed silently — on mobile a dismissible notice
explains it on the home screen. These are **defaults only**; every value can
be overridden in Settings.

The UI also adapts to width: on wide desktop windows the device list moves
to two (≥900 px) or three (≥1500 px) columns.

### 🐛 Known Issues

- **MAC address and vendor are unavailable on Android** (see table above);
  the Network Observation and labelling features depend on MAC and are
  therefore unavailable on mobile
- Android APK build verified; Linux and macOS are **not yet field-tested**
- The UI is Turkish-only; there is no localization layer yet
- Dart does not expose interface netmasks, so /24 is assumed — use the
  custom CIDR setting in Settings for other subnet sizes
- On Android, `arp` is generally not readable without root; devices are
  listed from TCP responses only, without MAC/vendor information
- MAC vendor database requires periodic updates
- Some corporate networks may limit scanning capabilities
- Port scanning may trigger security software alerts

### 📄 License

This project is licensed under the MIT License **with a commercial-use notice**:
the MIT terms cover personal use and small businesses (organizations with fewer
than 10 employees). Larger organizations need a separate commercial license.
See [LICENSE](LICENSE) for the full text and contact details.

### 🙏 Acknowledgments

- Flutter team for the excellent framework
- MAC vendor database contributors
- Open source community for inspiration and tools

---

## Türkçe

NetTara, Flutter ile geliştirilen güçlü ve modern bir ağ tarama uygulamasıdır. Tamamen modüler ve sürdürülebilir bir kod tabanı ile cihaz keşfi, MAC vendor tanımlama, port tarama ve akıllı IP adresi izleme dahil olmak üzere kapsamlı ağ analizi yetenekleri sağlar.

### 🎥 Güvenlik Kamerası Montajcıları İçin Mükemmel

<div align="center">
  <img src="assets/screenshots/02.png" alt="Cihaz Keşfi" width="500"/>
  <p><em>Vendor tanımlama ile gerçek zamanlı cihaz keşfi</em></p>
</div>

**Kamera Montajcıları Neden NetTara'yı Seviyor:**

- **🔍 IP Kamera Kurulumu**: Yeni kamera kurmadan önce uygun IP adreslerini hızla keşfederek çakışmaları önleyin
- **🌐 Ağ Haritalama**: Router, switch ve mevcut cihazlar dahil tüm ağ topolojisini anlayın
- **⚡ Sorun Giderme**: Kameraların ağa düzgün bağlandığını anında doğrulayın ve bağlantı sorunlarını tespit edin
- **📊 DHCP Analizi**: Statik ve dinamik IP adreslerini izleyerek kararlı kamera bağlantıları sağlayın
- **🔒 Güvenlik Değerlendirmesi**: Ağdaki yetkisiz cihazları tespit edin ve uygun ağ segmentasyonunu doğrulayın
- **📝 Dokümantasyon**: Müşteri teslimi ve bakım kayıtları için kapsamlı ağ raporları oluşturun

**Yaygın Kullanım Senaryoları:**
- Kurulum öncesi ağ araştırması ve planlama
- IP adresi tahsisi ve çakışma önleme
- Kurulum sonrası doğrulama ve test
- Ağ sorun giderme ve bakım
- Güvenlik denetimi ve uyumluluk kontrolü

### ✨ Temel Özellikler

#### 🔍 **Gelişmiş Ağ Tarama**

<div align="center">
  <img src="assets/screenshots/03.png" alt="Gelişmiş Tarama Seçenekleri" width="500"/>
  <p><em>Farklı kullanım senaryoları için çoklu tarama modları</em></p>
</div>

- **Basit Tarama**: Hızlı yerel ağ keşfi
- **Gelişmiş Tarama**: Genişletilmiş ağ aralığı tarama
- **Ekstrem Tarama**: Kapsamlı ağ ve port analizi
- ARP tablo entegrasyonu ile gerçek zamanlı cihaz tespiti
- Otomatik ağ arayüzü algılama

#### 🏷️ **Cihaz Tanımlama**
- **MAC Vendor Tespiti**: Kapsamlı MAC adresi veritabanı kullanarak cihaz üreticilerini tanımlama
- **Akıllı Cihaz Kategorilendirme**: Otomatik cihaz türü tanıma
- **Görsel Cihaz İkonları**: Cihaz türleri ve üreticilere göre sezgisel ikonlar
- **Renk Kodlu Organizasyon**: Kolay tanımlama için vendor tabanlı renk kodlama

#### 🔌 **Port Analizi**
- **Yaygın Port Tarama**: Bulunan cihazlarda açık portları tespit etme
- **Servis Tanımlama**: Portları bilinen servislere eşleme (HTTP, SSH, FTP, vb.)
- **Güvenlik Değerlendirmesi**: Potansiyel olarak güvenlik açığı bulunan servisleri tanımlama
- **Detaylı Port Bilgisi**: Kapsamlı port ve servis detayları

#### 📊 **Akıllı İzleme**

<div align="center">
  <img src="assets/screenshots/04.png" alt="Ağ Gözlemi" width="500"/>
  <p><em>IP adresi izleme ve statik vs dinamik tespit</em></p>
</div>

- **IP Adresi Takibi**: Zaman içinde IP adresi değişikliklerini izleme
- **Statik vs Dinamik Tespit**: Cihazların statik veya dinamik IP adresi kullanıp kullanmadığını akıllıca belirleme
- **Geçmiş Analizi**: Cihaz davranış desenlerini takip etme
- **Ağ Değişiklik Uyarıları**: Son iki taramayı karşılaştırarak ağa katılan, ayrılan, IP'si değişen ve yeni port açan cihazları raporlar

#### 🎨 **Modern Kullanıcı Arayüzü**

<div align="center">
  <img src="assets/screenshots/05.png" alt="Tarama Geçmişi" width="500"/>
  <p><em>Detaylı cihaz bilgileri ile kapsamlı tarama geçmişi</em></p>
</div>

- **Gradyan Tasarım**: Yumuşak gradyanlarla güzel, modern UI
- **Karanlık/Aydınlık Temalar**: Manuel geçersiz kılma ile otomatik sistem teması algılama
- **Duyarlı Layout**: Farklı ekran boyutları için optimize edilmiş
- **Yumuşak Animasyonlar**: Akıcı geçişler ve etkileşimler
- **Material Design 3**: En son Material Design prensipleri

#### ⚙️ **Özelleştirilebilir Ayarlar**

<div align="center">
  <img src="assets/screenshots/06.png" alt="Ayarlar Paneli" width="500"/>
  <p><em>Özelleştirme ve performans ayarı için kapsamlı ayarlar</em></p>
</div>

- **Ping Timeout Yapılandırması**: Ayarlanabilir ağ timeout ayarları (500-5000ms)
- **Tema Seçimi**: Aydınlık, Karanlık veya Sistem tema seçenekleri
- **Tarama Geçmişi Yönetimi**: Tarama geçmişini temizleme ve yönetme
- **Performans Optimizasyonu**: Yapılandırılabilir tarama parametreleri

#### 🏗️ **Temiz Mimari**
- **Modüler Kod Tabanı**: Sürdürülebilirlik için özelleşmiş widget'lar
- **Tek Sorumluluk**: Her bileşenin odaklanmış bir amacı var
- **Yeniden Kullanılabilir Bileşenler**: Ölçeklenebilirlik için widget tabanlı mimari
- **Test Edilmiş**: Model, servis ve yardımcılar üzerinde 68 birim testi

### 🚀 Başlangıç

#### Ön Koşullar
- Flutter SDK 3.24 veya üzeri (3.44 ile test edildi)
- Dart SDK 3.7 veya üzeri
- Masaüstü (Windows/Linux/macOS) veya Android geliştirme ortamı

#### Kurulum

1. **Repository'yi klonlayın**
```bash
git clone https://github.com/kuru0777/flutter-NetTara.git
cd flutter-NetTara
```

2. **Bağımlılıkları yükleyin**
```bash
flutter pub get
```

3. **Uygulamayı çalıştırın**
```bash
flutter run -d windows   # veya: linux / macos / <android-cihaz-id>
```

> Kod üretim adımı gerekmez — projede `build_runner` bağımlılığı yoktur.

### 📱 Kullanım Kılavuzu

#### Temel Ağ Tarama
1. NetTara'yı başlatın
2. Hızlı yerel ağ keşfi için **"Basit Tarama"** sekmesini seçin
3. **"Taramayı Başlat"** butonuna tıklayın
4. IP adresleri, MAC adresleri ve vendor bilgileri ile bulunan cihazları görüntüleyin

#### Gelişmiş Ağ Analizi
1. **"Gelişmiş Tarama"** sekmesine geçin
2. Gerekirse **"Port Tarama"**yı etkinleştirin
3. Ayarlar'da tarama parametrelerini yapılandırın
4. Kapsamlı ağ analizini başlatın
5. Açık portlar dahil detaylı cihaz bilgilerini inceleyin

#### IP Adresi İzleme
1. Üst menüden **"Ağ Gözlemi"**ne gidin
2. Her cihaz için geçmiş IP adresi verilerini görüntüleyin
3. Statik vs dinamik IP atama desenlerini analiz edin
4. Zaman içinde ağ değişikliklerini izleyin

#### Tarama Geçmişini Yönetme
1. Üst menüden **"Tarama Geçmişi"**ne erişin
2. Zaman damgaları ile önceki tarama sonuçlarını görüntüleyin
3. Farklı zaman dilimlerinde ağ durumlarını karşılaştırın
4. Gerektiğinde eski geçmiş verilerini temizleyin

### 🛠️ Teknik Mimari

#### Temel Teknolojiler
- **Flutter Framework**: Çapraz platform UI geliştirme
- **Riverpod**: Durum yönetimi ve bağımlılık enjeksiyonu
- **Sembast**: Yerel veri depolama için NoSQL veritabanı
- **SharedPreferences**: Kullanıcı ayarları kalıcılığı

#### Modüler Mimari
Uygulama özelleşmiş bileşenlerle temiz, modüler bir mimari izler:

##### **Tema Sistemi**
- `lib/theme/app_theme.dart` - Merkezi tema yönetimi
- `lib/ui/common/app_colors.dart` - Renk paleti sistemi
- `lib/ui/common/app_styles.dart` - Tutarlı stil
- `lib/ui/common/common_widgets.dart` - Yeniden kullanılabilir UI bileşenleri

##### **Ayarlar Modülü** (3 widget)
- `theme_settings_card.dart` - Tema seçim arayüzü
- `timeout_slider_card.dart` - Ping timeout yapılandırması
- `support_card.dart` - Destek ve iletişim bilgileri

##### **Geçmiş Modülü** (8 widget)
- `history_detail_header.dart` - Tarama detay başlıkları
- `history_empty_state.dart` - Boş durum gösterimleri
- `history_device_card.dart` - Cihaz bilgi kartları
- `history_app_bar.dart` - Navigasyon başlıkları
- `clear_history_dialog.dart` - Onay diyalogları
- `history_list_empty_state.dart` - Liste boş durumları
- `history_list_item.dart` - Geçmiş liste öğeleri
- `history_loading_error_states.dart` - Yükleme/hata durumları

##### **Ağ Gözlem Modülü** (5 widget)
- `network_observation_header.dart` - Bölüm başlıkları
- `network_observation_info_card.dart` - Bilgi gösterimleri
- `network_observation_empty_state.dart` - Boş durum işleme
- `network_device_history_card.dart` - Cihaz geçmiş kartları
- `network_observation_loading_error.dart` - Durum yönetimi

#### Proje Yapısı
```
lib/
├── models/           # Cihaz, tarama yapılandırması, ilerleme, IP geçmişi
├── services/
│   ├── arp/          # Platforma özel ARP tablosu okuyucuları
│   ├── network_scan_service.dart   # Durdurulabilir akış tabanlı motor
│   ├── network_interface_service.dart
│   ├── scan_diff_service.dart      # Taramalar arası değişiklik tespiti
│   ├── export_service.dart         # CSV / JSON / metin raporu
│   ├── history_service.dart        # Sembast depolama + retention
│   ├── mac_vendor_service.dart
│   └── settings_service.dart
├── providers/        # Riverpod provider'ları ve durum yönetimi
├── theme/            # Merkezi tema yapılandırması
├── utils/            # IP/CIDR hesaplama, port-servis eşleme, renkler
└── ui/
    ├── common/       # Paylaşılan UI bileşenleri ve stiller
    ├── screens/      # Ana uygulama ekranları
    └── widgets/      # Modüler, yeniden kullanılabilir bileşenler
        ├── settings/
        ├── history/
        └── network_observation/

test/                 # 68 birim testi (modeller, servisler, yardımcılar)
```

#### Tarama Akışı

Tarama bir `Stream<ScanProgress>` olarak yürür; böylece ilerleme
raporlanabilir ve her an durdurulabilir:

1. **Keşif** — hedef aralıklarda sınırlı eşzamanlılıkla TCP probe
   (`bağlantı reddedildi` yanıtı da canlı host sayılır)
2. **ARP çözümleme** — platforma özel ARP okuma, MAC → üretici eşleme
3. **Ad çözümleme** — ters DNS (isteğe bağlı)
4. **Port taraması** — yalnızca Ekstrem modda
5. **Kayıt** — Sembast'a yazılır, eski kayıtlar budanır

#### Kod Kalitesi
- **`flutter analyze`: 0 sorun** (önceden 90, ikisi derleme hatasıydı)
- **68 birim testi**: ARP ayrıştırma, IP/CIDR hesaplama, tarama
  karşılaştırma, risk skorlama ve model serileştirme
- **Modüler widget mimarisi**: tek sorumluluklu bileşenler
- **Platform soyutlaması**: tarama motorunun çekirdeğinde işletim
  sistemine özel kod yok; ARP işlemleri `ArpTableReader` arkasında izole

### 🔧 Geliştirme

#### Release için Build Etme
```bash
flutter build windows --release
flutter build linux   --release
flutter build macos   --release
flutter build apk     --release
```

#### Testleri Çalıştırma
```bash
flutter test
flutter analyze
```

#### Katkıda Bulunma
1. Repository'yi fork edin
2. Özellik dalı oluşturun (`git checkout -b feature/harika-ozellik`)
3. Değişikliklerinizi commit edin (`git commit -m 'Harika özellik ekle'`)
4. Dalı push edin (`git push origin feature/harika-ozellik`)
5. Pull Request açın

### 📋 Yol Haritası

**v1.1'de tamamlandı**
- [x] Dışa aktarma (CSV, JSON, yazdırılabilir metin raporu)
- [x] Ağ değişiklik tespiti ve uyarıları
- [x] Güvenlik değerlendirmesi (cihaz başına risk skoru)
- [x] Çapraz platform tarama motoru (Windows / Linux / macOS / Android)
- [x] Durdurulabilir tarama ve canlı ilerleme göstergesi
- [x] Özel IP aralığı (CIDR) ve ağ arayüzü seçimi
- [x] Cihaz etiketleme ve not alma

**Planlanan**
- [ ] Linux, macOS ve Android'de saha testi
- [ ] Ağ topolojisi görselleştirmesi
- [ ] Zamanlanmış/arka plan taraması ve bildirim
- [ ] Çok dilli yerelleştirme (arayüz şu an yalnızca Türkçe)
- [ ] Servis banner okuma ve varsayılan parola kontrolü

### 📱 Platforma Göre Davranış

NetTara açılışta çalıştığı platformu tanır ve davranışını buna göre ayarlar.
Fark kozmetik değil işlevseldir: Android'de işletim sistemi ARP tablosuna
root olmadan erişim vermez, dolayısıyla MAC adresi ve üretici bilgisi elde
edilemez.

| | Windows / Linux / macOS | Android |
|---|---|---|
| Cihaz keşfi | ✅ | ✅ |
| Port tarama + risk analizi | ✅ | ✅ |
| MAC adresi + üretici | ✅ | ❌ |
| Statik/dinamik IP analizi | ✅ | ❌ (MAC'e bağlı) |
| Cihaz etiketleme | ✅ | ❌ (MAC'e bağlı) |
| Rapor çıktısı | Kaydetme penceresi | Paylaşım sayfası |
| Eşzamanlı bağlantı | 256 | 64 (pil) |
| Keşif zaman aşımı | 500 ms | 800 ms |
| Yaygın ağları tara | Açık | Kapalı |

Mobilde bu kısıt sessizce geçilmez; ana ekranda nedenini açıklayan
kapatılabilir bir bilgi şeridi gösterilir. Tablodaki değerler yalnızca
**varsayılandır** — hepsi Ayarlar'dan değiştirilebilir.

Arayüz genişliğe de uyum sağlar: geniş masaüstü pencerelerinde cihaz
listesi iki (≥900 px) veya üç (≥1500 px) sütuna geçer.

### 🐛 Bilinen Sorunlar

- **Android'de MAC adresi ve üretici bilgisi gösterilemez** (yukarıdaki
  tabloya bakın); buna bağlı Ağ Gözlemi ve etiketleme özellikleri de
  mobilde kullanılamaz
- Android APK derlemesi doğrulandı; Linux ve macOS **saha testi yapılmadı**
- Arayüz yalnızca Türkçedir; yerelleştirme katmanı henüz yok
- Dart ağ maskesini vermediği için /24 varsayılır — farklı subnet
  boyutları için Ayarlar'dan özel CIDR girin
- Android'de `arp` genellikle root olmadan okunamaz; cihazlar yalnızca
  TCP yanıtlarıyla listelenir, MAC/üretici bilgisi gösterilemez
- MAC vendor veritabanı periyodik güncellemeler gerektirir
- Bazı kurumsal ağlar tarama yeteneklerini sınırlayabilir
- Port tarama güvenlik yazılımı uyarılarını tetikleyebilir

### 📄 Lisans

Bu proje MIT Lisansı altında, **ticari kullanım notuyla birlikte**
lisanslanmıştır: MIT koşulları kişisel kullanımı ve küçük işletmeleri
(10'dan az çalışanı olan kuruluşlar) kapsar. Daha büyük kuruluşlar için
ayrı bir ticari lisans gerekir. Tam metin ve iletişim bilgisi için
[LICENSE](LICENSE) dosyasına bakın.

### 🙏 Teşekkürler

- Mükemmel framework için Flutter ekibi
- MAC vendor veritabanı katkıda bulunanları
- İlham ve araçlar için açık kaynak topluluğu

---

<p align="center">
  <strong>Made with ❤️ using Flutter</strong>
</p>
