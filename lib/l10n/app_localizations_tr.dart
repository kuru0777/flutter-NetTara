// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appTagline => 'Ağda ne var, hangi adres boş';

  @override
  String get navScan => 'Ağ';

  @override
  String get navMap => 'Harita';

  @override
  String get navHistory => 'Geçmiş';

  @override
  String get navGuide => 'Kılavuz';

  @override
  String get navSettings => 'Ayarlar';

  @override
  String get back => 'Geri';

  @override
  String get close => 'Kapat';

  @override
  String get cancel => 'Vazgeç';

  @override
  String get delete => 'Sil';

  @override
  String get save => 'Kaydet';

  @override
  String get saved => 'Kaydedildi';

  @override
  String get copy => 'Kopyala';

  @override
  String copied(String x) {
    return '$x kopyalandı';
  }

  @override
  String get add => 'Ekle';

  @override
  String get change => 'Değiştir';

  @override
  String get remove => 'Kaldır';

  @override
  String get unknown => 'Bilinmiyor';

  @override
  String get unknownDevice => 'Bilinmeyen cihaz';

  @override
  String readyHeadline(int n) {
    return '$n adres taranacak';
  }

  @override
  String get noNetworkHeadline => 'Ağ bulunamadı';

  @override
  String get noNetworkHint =>
      'Bir ağa bağlan ya da Ayarlar\'dan taranacak aralığı yaz.';

  @override
  String scanHeadline(int n) {
    return '$n cihaz';
  }

  @override
  String scanningHeadline(int n) {
    return '%$n';
  }

  @override
  String get stoppedHeadline => 'Tarama durdu';

  @override
  String get nothingFoundHeadline => 'Cihaz bulunamadı';

  @override
  String get nothingFoundHint =>
      'Hiçbir adres yanıt vermedi. Kabloyu ve ağı kontrol et, sonra Ayarlar\'dan bekleme süresini artırıp yeniden dene.';

  @override
  String get stoppedHint => 'Durdurana kadar bulunanlar burada kalır.';

  @override
  String get failedHeadline => 'Tarama yapılamadı';

  @override
  String get errorNoNetwork =>
      'Taranacak ağ bulunamadı. Bir ağa bağlan ya da Ayarlar\'dan taranacak aralığı yaz.';

  @override
  String errorUnexpected(String x) {
    return 'Beklenmeyen bir hata oldu: $x';
  }

  @override
  String get scanStart => 'Ağı tara';

  @override
  String get scanAgain => 'Yeniden tara';

  @override
  String get scanStop => 'Durdur';

  @override
  String get modeSimple => 'Basit';

  @override
  String get modeAdvanced => 'Gelişmiş';

  @override
  String get modeExtreme => 'Ekstrem';

  @override
  String get modeSimpleHint => 'Bağlı olduğun ağdaki cihazları bulur.';

  @override
  String get modeAdvancedHint =>
      'Yaygın kamera ve ofis ağlarını da tarar, daha uzun sürer.';

  @override
  String get modeAdvancedHintOwn =>
      'Kendi ağını tarar. Yaygın ağları da taramak Ayarlar\'dan açılır.';

  @override
  String get modeExtremeHint => 'Bulduğu her cihazın açık portlarına da bakar.';

  @override
  String get phaseIdle => 'Hazır';

  @override
  String get phasePreparing => 'Hazırlanıyor';

  @override
  String get phaseDiscovering => 'Cihazlar aranıyor';

  @override
  String get phaseArp => 'MAC adresleri eşleniyor';

  @override
  String get phaseHostnames => 'Cihaz adları soruluyor';

  @override
  String get phasePorts => 'Portlara bakılıyor';

  @override
  String get phaseIdentifying => 'Cihaz türleri belirleniyor';

  @override
  String get phaseSaving => 'Sonuçlar kaydediliyor';

  @override
  String get phaseCompleted => 'Tamamlandı';

  @override
  String get phaseCancelled => 'Durduruldu';

  @override
  String get phaseFailed => 'Başarısız';

  @override
  String progressDetail(int a, int b) {
    return '$a / $b adres';
  }

  @override
  String remaining(String x) {
    return 'kalan $x';
  }

  @override
  String durationMinSec(int a, int b) {
    return '$a dk $b sn';
  }

  @override
  String durationSec(int n) {
    return '$n sn';
  }

  @override
  String get chooseNetwork => 'Taranacak ağ';

  @override
  String get networkVirtual => 'sanal';

  @override
  String get networkAuto => 'Ağ seç';

  @override
  String customRanges(int n) {
    return '$n özel aralık';
  }

  @override
  String get panelTitle => 'Adres paneli';

  @override
  String panelFree(String x) {
    return '$x yanıt vermedi, boş olabilir';
  }

  @override
  String panelNotScanned(String x) {
    return '$x henüz taranmadı';
  }

  @override
  String panelReservedNetwork(String x) {
    return '$x ağ adresi, cihaza verilmez';
  }

  @override
  String panelReservedBroadcast(String x) {
    return '$x yayın adresi, cihaza verilmez';
  }

  @override
  String panelFreeRun(String a, String b) {
    return 'En uzun boş aralık $a – $b';
  }

  @override
  String get panelNoFree => 'Bu blokta boş adres görünmüyor';

  @override
  String get panelHint => 'Bir adrese dokun: dolu mu, boş mu gör.';

  @override
  String panelSemantics(String x, int n) {
    return '$x bloğunda $n dolu adres';
  }

  @override
  String get searchHint => 'IP, MAC, ad veya port ara';

  @override
  String get filterAll => 'Hepsi';

  @override
  String get filterOnline => 'Yanıt verenler';

  @override
  String get filterPorts => 'Açık portu olanlar';

  @override
  String get filterRisky => 'Riskli';

  @override
  String get sort => 'Sırala';

  @override
  String get sortIp => 'IP adresine göre';

  @override
  String get sortVendor => 'Üreticiye göre';

  @override
  String get sortRisk => 'Riske göre';

  @override
  String get sortResponse => 'Yanıt süresine göre';

  @override
  String get noMatch => 'Eşleşen cihaz yok';

  @override
  String get noMatchHint => 'Aramayı ya da filtreyi değiştir.';

  @override
  String get clearFilters => 'Filtreleri temizle';

  @override
  String get notAnswering => 'Yanıt vermiyor';

  @override
  String get notAnsweringDetail =>
      'ARP kaydı var ama bağlantı isteklerine yanıt vermiyor';

  @override
  String get answering => 'Yanıt veriyor';

  @override
  String get newTag => 'Yeni';

  @override
  String get colAddress => 'Adres';

  @override
  String get colDevice => 'Cihaz';

  @override
  String get colType => 'Tür';

  @override
  String get colPorts => 'Portlar';

  @override
  String get selectDevice => 'Ayrıntı için listeden bir cihaz seç';

  @override
  String changesHeadlineBoth(int a, int b) {
    return '$a yeni cihaz, $b cihaz ayrıldı';
  }

  @override
  String changesHeadlineNew(int n) {
    return '$n yeni cihaz';
  }

  @override
  String changesHeadlineGone(int n) {
    return '$n cihaz artık yanıt vermiyor';
  }

  @override
  String get changesHeadlineOther => 'Ağda değişiklik var';

  @override
  String changesSubtitle(int n) {
    return 'Önceki taramaya göre $n değişiklik';
  }

  @override
  String get mobileLimitTitle => 'Telefonda çoğu MAC adresi görünmez';

  @override
  String get mobileLimitBody =>
      'Android, uygulamalara ARP tablosunu göstermiyor. MAC adresi ve üretici yalnız kendini söyleyen cihazlarda çıkar: Windows, Ubiquiti, birçok kamera. Modemde SNMP açıksa ayarlardan açınca hepsi okunabilir. Eksiksiz liste için bilgisayardan tara.';

  @override
  String get webLimitBody =>
      'Tarayıcıda ham ağ erişimi yok, NetTara burada tarama yapamaz.';

  @override
  String get noticePcapMissing =>
      'Switch komşuluğu okunamadı: bilgisayarda Npcap kurulu değil. npcap.com\'dan, \"WinPcap API-compatible Mode\" seçili olarak kurulur.';

  @override
  String noticePcapFailed(String x) {
    return 'Switch komşuluğu okunamadı: $x';
  }

  @override
  String get sectionIdentity => 'Cihaz bilgileri';

  @override
  String sectionType(String x) {
    return 'Neden $x diyoruz?';
  }

  @override
  String get sectionPorts => 'Açık portlar';

  @override
  String get sectionFindings => 'Güvenlik bulguları';

  @override
  String get sectionPhoto => 'Montaj fotoğrafı';

  @override
  String get sectionLabel => 'Etiket ve not';

  @override
  String get sectionNeighbor => 'Bağlı olduğun switch';

  @override
  String get fieldIp => 'IP adresi';

  @override
  String get fieldMac => 'MAC adresi';

  @override
  String get fieldVendor => 'Üretici';

  @override
  String get fieldHostname => 'Ağ adı';

  @override
  String get fieldStatus => 'Durum';

  @override
  String get fieldResponse => 'Yanıt süresi';

  @override
  String get fieldArp => 'Adres kaydı';

  @override
  String get fieldFirstSeen => 'İlk görülme';

  @override
  String get fieldLastSeen => 'Son görülme';

  @override
  String get fieldType => 'Tür';

  @override
  String get fieldConfidence => 'Güven';

  @override
  String get fieldModel => 'Model';

  @override
  String get fieldPort => 'Port';

  @override
  String get fieldCapabilities => 'Yetenekler';

  @override
  String get fieldPlatform => 'Platform';

  @override
  String get fieldChassis => 'Şasi kimliği';

  @override
  String get fieldSoftware => 'Yazılım';

  @override
  String get arpDynamic => 'Dinamik (DHCP)';

  @override
  String get arpStatic => 'Statik';

  @override
  String neighborConfirmed(String x) {
    return '$x ile switch\'in kendisi bildirdi.';
  }

  @override
  String get unknownWhy =>
      'Bu cihaz kendini tanıtmadı, türü bu yüzden bilinmiyor.';

  @override
  String get unknownWhyPhone =>
      'Bu cihaz kendini tanıtmadı. Telefon MAC adresini okuyamadığı için üreticisi de görünmüyor; aynı ağı bilgisayardan tararsan çoğu zaman çıkar.';

  @override
  String get reportOutside => 'Taranan ağın dışında';

  @override
  String get reportOutsideNote =>
      'Bu cihazların adresi taranan ağa ait değil. Kendilerini duyurdukları için göründüler; web arayüzlerine bu ağdan girilemeyebilir.';

  @override
  String get outsideNetwork =>
      'Bu cihazın adresi taranan ağa ait değil. Kendini duyurduğu için göründü; web arayüzüne bu ağdan girilemeyebilir.';

  @override
  String get noticeDiscoverySilent =>
      'Kamera, yazıcı ve modem duyurularının hiçbirine yanıt gelmedi. Windows Güvenlik Duvarı NetTara\'yı engelliyor olabilir; bazı kameralar bu yüzden eksik kalır. Güvenlik duvarı ayarlarında NetTara\'ya izin verip yeniden tara.';

  @override
  String get openWeb => 'Web arayüzünü aç';

  @override
  String get copyRtsp => 'RTSP adresini kopyala';

  @override
  String get rtspLabel => 'RTSP adresi';

  @override
  String get openGuide => 'Kılavuzu aç';

  @override
  String get noGuide => 'Bu cihaz türü için kılavuz yok';

  @override
  String get unknownService => 'Bilinmeyen servis';

  @override
  String get noPortsChecked => 'Portlara bakmak için Ekstrem tarama yap.';

  @override
  String get labelField => 'Etiket';

  @override
  String get labelHint => 'Kamera 3, otopark girişi';

  @override
  String get noteField => 'Not';

  @override
  String get noteHint => 'Kablo numarası, montaj yeri, kurulum tarihi';

  @override
  String get labelNotPersistent =>
      'MAC adresi okunamadı. Etiket bu taramaya ve raporuna yazılır, sonraki taramaya taşınmaz.';

  @override
  String get photoAdd => 'Fotoğraf ekle';

  @override
  String get photoHint =>
      'Kameranın takıldığı yeri çek, sonraki bakımda aramazsın.';

  @override
  String get photoOpenFailed => 'Fotoğraf açılamadı';

  @override
  String photoAddFailed(String x) {
    return 'Fotoğraf eklenemedi: $x';
  }

  @override
  String photoRemoveFailed(String x) {
    return 'Fotoğraf kaldırılamadı: $x';
  }

  @override
  String get imageGroup => 'Görsel';

  @override
  String get mapTitle => 'Harita';

  @override
  String get mapLive => 'Canlı';

  @override
  String get mapShowAll => 'Tamamını göster';

  @override
  String lastScan(String x) {
    return 'Son tarama $x';
  }

  @override
  String get mapLinks => 'Bağlantılar';

  @override
  String get mapAddresses => 'Adresler';

  @override
  String get mapRouterUnknown => 'Ağın kendisi';

  @override
  String get freeAddresses => 'Boş adresler';

  @override
  String get mapEmpty => 'Şema taramadan çizilir';

  @override
  String get mapEmptyHint =>
      'Ağı bir kez tara, cihazlar burada bağlandıkları yere göre dizilir.';

  @override
  String get mapMeasured => 'Switch bildirdi';

  @override
  String get mapGuessed => 'Tahmin';

  @override
  String get mapGuessHint =>
      'Düz çizgiler switch\'in kendi bildirdiği bağlantılardır, kesik çizgiler tahmindir. Kesin bağlantı için bilgisayarı switch\'e kabloyla tak ve Ayarlar\'dan LLDP/CDP\'yi aç.';

  @override
  String get thisComputer => 'Bu bilgisayar';

  @override
  String get thisPhone => 'Bu telefon';

  @override
  String get gateway => 'Ağ geçidi';

  @override
  String get unknownNeighbor => 'Bilinmeyen komşu';

  @override
  String get historyScans => 'Taramalar';

  @override
  String get historyDevices => 'Cihazlar';

  @override
  String get historyEmpty => 'Henüz kayıtlı tarama yok';

  @override
  String get historyEmptyHint =>
      'Her tarama buraya kaydedilir. İkisini karşılaştırınca neyin değiştiğini görürsün.';

  @override
  String get historyDevicesEmpty => 'Henüz izlenen cihaz yok';

  @override
  String get historyDevicesEmptyHint =>
      'MAC adresi okunan cihazların hangi IP\'leri kullandığı burada birikir.';

  @override
  String historyLoadFailed(String x) {
    return 'Geçmiş okunamadı: $x';
  }

  @override
  String get historyDetailTitle => 'Tarama ayrıntısı';

  @override
  String get compare => 'Karşılaştır';

  @override
  String get compareTitle => 'Karşılaştırma';

  @override
  String get compareNeedTwo => 'Karşılaştırmak için iki tarama gerekir';

  @override
  String compareNeedTwoHint(int n) {
    return 'Şu an $n kayıtlı tarama var.';
  }

  @override
  String get compareScanA => 'Tarama A';

  @override
  String get compareScanB => 'Tarama B';

  @override
  String get compareSame => 'Aynı tarama seçili, iki farklı tarama seç.';

  @override
  String get compareNoChange => 'Bu iki tarama arasında değişiklik yok';

  @override
  String get compareNew => 'Yeni';

  @override
  String get compareGone => 'Ayrılan';

  @override
  String get compareIp => 'IP değişen';

  @override
  String get compareOpened => 'Port açılan';

  @override
  String get compareClosed => 'Port kapanan';

  @override
  String get changeAppeared => 'Yeni cihaz';

  @override
  String get changeDisappeared => 'Cihaz ayrıldı';

  @override
  String get changeIp => 'IP değişti';

  @override
  String get changePortsOpened => 'Yeni port açıldı';

  @override
  String get changePortsClosed => 'Port kapandı';

  @override
  String changeSummaryAppeared(String name, String ip) {
    return '$name ($ip) ağa katıldı';
  }

  @override
  String changeSummaryDisappeared(String name, String ip) {
    return '$name ($ip) artık yanıt vermiyor';
  }

  @override
  String changeSummaryIp(String name, String from, String to) {
    return '$name: $from, şimdi $to';
  }

  @override
  String changeSummaryOpened(String name, String ip, String ports) {
    return '$name ($ip) üzerinde $ports portu açıldı';
  }

  @override
  String changeSummaryClosed(String name, String ip, String ports) {
    return '$name ($ip) üzerinde $ports portu kapandı';
  }

  @override
  String get ipStatic => 'Statik';

  @override
  String get ipDynamic => 'Dinamik';

  @override
  String get ipUnknown => 'Belirsiz';

  @override
  String get confidenceLow => 'Düşük güven';

  @override
  String get confidenceMedium => 'Orta güven';

  @override
  String get confidenceHigh => 'Yüksek güven';

  @override
  String observedDays(int n) {
    return '$n gündür izleniyor';
  }

  @override
  String observedHours(int n) {
    return '$n saattir izleniyor';
  }

  @override
  String distinctIps(int n) {
    return '$n farklı IP';
  }

  @override
  String seenTimes(int n) {
    return '$n kez';
  }

  @override
  String get guideTitle => 'Kılavuz';

  @override
  String get guideCamera => 'Kamera';

  @override
  String get guideSwitch => 'Switch';

  @override
  String guideLoadFailed(String x) {
    return 'Kılavuz açılamadı: $x';
  }

  @override
  String get guideSearchHint => 'Ara: RTSP, PoE, 554';

  @override
  String guideNoResult(String x) {
    return '\"$x\" kılavuzda geçmiyor';
  }

  @override
  String guideProgress(int a, int b) {
    return '$a / $b adım bitti';
  }

  @override
  String get guideAllDone => 'Bütün adımlar bitti';

  @override
  String get guideReset => 'Sıfırla';

  @override
  String get guideKeyFact => 'Önce şunu bil';

  @override
  String get guideExpected => 'Beklenen sonuç';

  @override
  String get guideFailure => 'Olmazsa';

  @override
  String get guideTip => 'Saha ipucu';

  @override
  String get guideDetails => 'Ayrıntılar';

  @override
  String get guideHideDetails => 'Ayrıntıları gizle';

  @override
  String get guideMarkDone => 'Bitti olarak işaretle';

  @override
  String get guideScanFirst => 'Önce bir tarama yap, sonra rapor al';

  @override
  String get guideRangesExist => 'Bu aralıklar zaten ekli';

  @override
  String guideRangesAdded(int n) {
    return '$n aralık eklendi, artık bu ağlar taranır. Ayarlar\'dan kaldırabilirsin.';
  }

  @override
  String get poeTitle => 'PoE hesabı';

  @override
  String get poeOpen => 'PoE hesabını aç';

  @override
  String get poeAddCameras => 'Kamera ekle';

  @override
  String get poeCameras => 'Kameralar';

  @override
  String get poeSwitchBudget => 'Switch\'in PoE bütçesi';

  @override
  String poeEach(int n) {
    return 'adet başı yaklaşık $n W';
  }

  @override
  String get poeLoad => 'Kameraların yükü';

  @override
  String get poeSafeLimit => 'Güvenli sınır (%80)';

  @override
  String get poeRemaining => 'Kalan';

  @override
  String get poeOk => 'Bütçe yeterli';

  @override
  String get poeTight => 'Sınırda, pay kalmıyor';

  @override
  String get poeOver => 'Bütçe yetmiyor';

  @override
  String get poeOkAdvice => 'Bu switch kameraları rahat besler.';

  @override
  String get poeTightAdvice =>
      'Yük, bütçenin %80\'ini aşıyor. Gece IR açılınca kameralar düşebilir. Bir üst model switch ya da ek enjektör kullan.';

  @override
  String get poeOverAdvice =>
      'Yük, switch\'in verebildiğinden fazla. Kameralar bir görünüp bir kaybolur. İki switch\'e böl ya da daha güçlü switch kullan.';

  @override
  String get poeNote =>
      'Değerler tipik tüketimdir. Kesin rakam kameranın veri sayfasında yazar.';

  @override
  String get poeFixed => 'Sabit kamera (bullet/dome)';

  @override
  String get poeIr => 'IR gece görüşlü kamera';

  @override
  String get poePtz => 'PTZ, motorlu kamera';

  @override
  String get poeHeater => 'Isıtıcılı dış mekan kamerası';

  @override
  String get decrease => 'Azalt';

  @override
  String get increase => 'Artır';

  @override
  String get settingsLook => 'Görünüm';

  @override
  String get settingsTheme => 'Tema';

  @override
  String get themeSystem => 'Sistem';

  @override
  String get themeLight => 'Açık';

  @override
  String get themeDark => 'Koyu';

  @override
  String get settingsLanguage => 'Dil';

  @override
  String get languageSystem => 'Sistem';

  @override
  String get settingsNetwork => 'Taranacak ağ';

  @override
  String get settingsInterface => 'Ağ bağlantısı';

  @override
  String get settingsInterfaceHint =>
      'Yanlış ağ taranıyorsa doğrusunu buradan seç. VMware ve WSL gibi sanal ağlar sona atılır.';

  @override
  String get settingsInterfaceNone => 'Bağlı bir ağ bulunamadı';

  @override
  String settingsInterfaceFailed(String x) {
    return 'Ağlar listelenemedi: $x';
  }

  @override
  String get settingsRanges => 'Özel aralıklar';

  @override
  String get settingsRangesHint =>
      'Aralık eklersen yalnız onlar taranır. Örnek: 192.168.50.0/24';

  @override
  String get rangeNeedsCidr => 'Aralığı 192.168.1.0/24 biçiminde yaz';

  @override
  String get rangeInvalid =>
      'Aralık geçersiz ya da çok geniş (en fazla 65536 adres)';

  @override
  String get rangeExists => 'Bu aralık zaten ekli';

  @override
  String get settingsWatch => 'Düzenli tarama';

  @override
  String get settingsWatchHint =>
      'NetTara açıkken ağı aralıklarla yeniden tarar ve değişeni ana ekranda gösterir. Uygulama kapanınca durur.';

  @override
  String get watchOff => 'Kapalı';

  @override
  String watchMinutes(int n) {
    return '$n dk';
  }

  @override
  String watchNext(String x) {
    return 'Sıradaki tarama $x';
  }

  @override
  String get settingsSpeed => 'Tarama hızı';

  @override
  String get settingsProbe => 'Adres bekleme süresi';

  @override
  String get settingsProbeHint =>
      'Kısa süre taramayı hızlandırır, yavaş cihazı kaçırabilir.';

  @override
  String get settingsPort => 'Port bekleme süresi';

  @override
  String get settingsPortHint =>
      'IP kameralar çoğu zaman daha uzun süre ister.';

  @override
  String get settingsConcurrency => 'Aynı anda denenen adres';

  @override
  String get settingsConcurrencyHint => 'Çok yüksek değer sonuçları bozabilir.';

  @override
  String get settingsHostnames => 'Cihaz adlarını sor';

  @override
  String get settingsHostnamesHint =>
      'DNS\'ten ve Windows bilgisayarların kendisinden okur, taramayı biraz uzatır.';

  @override
  String get settingsCommon => 'Yaygın ağları da tara';

  @override
  String get settingsCommonHint =>
      'Gelişmiş ve Ekstrem modda 12 yaygın ağı ekler, 3000\'den fazla adres demektir.';

  @override
  String get settingsIdentify => 'Cihaz tanıma';

  @override
  String get settingsIdentifyToggle => 'Cihaz türünü bul';

  @override
  String get settingsIdentifyHint =>
      'Cihazın kendini nasıl tanıttığını okur: kamera, switch, yazıcı.';

  @override
  String get settingsOnvif => 'Kamera ara';

  @override
  String get settingsOnvifHint =>
      'ONVIF ve Hikvision ile Dahua\'nın kendi araması. Yanlış ağda kalmış kamerayı da bulur.';

  @override
  String get settingsMdns => 'Yazıcı, TV ve modemleri duyurusundan bul';

  @override
  String get settingsMdnsHint =>
      'mDNS ve UPnP ile sorar: cihaz adını, türünü ve modelini kendisi söyler.';

  @override
  String get settingsLldp => 'LLDP/CDP ile switch portunu bul';

  @override
  String get settingsLldpHint =>
      'Bağlı olduğun switch\'i ve portu öğrenir. 45 saniye kadar dinler, Windows\'ta Npcap ister.';

  @override
  String get settingsDesktopOnly => 'Yalnız bilgisayarda';

  @override
  String get settingsSnmp => 'SNMP ile switch modelini ve MAC listesini oku';

  @override
  String get settingsSnmpHint =>
      'Kurumsal ağlarda alarm üretebilir, açmadan önce uyarıyı oku.';

  @override
  String get snmpDialogTitle => 'SNMP sorgusu açılsın mı?';

  @override
  String get snmpDialogBody =>
      'Cihazlara \"public\" parolasıyla istek gönderilir. Kurumsal ağlarda güvenlik yazılımı bunu izinsiz erişim denemesi sayabilir. Yalnız tarama iznin olan ağda aç ve müşteriye önceden haber ver.';

  @override
  String get snmpDialogConfirm => 'SNMP\'yi aç';

  @override
  String get settingsData => 'Kayıtlar';

  @override
  String dataSummary(int a, int b) {
    return '$a tarama, $b izlenen cihaz';
  }

  @override
  String dataOldest(String x) {
    return 'En eski kayıt $x';
  }

  @override
  String dataReadFailed(String x) {
    return 'Kayıtlar okunamadı: $x';
  }

  @override
  String get dataDeleteOld => '90 günden eskileri sil';

  @override
  String dataDeletedOld(int n) {
    return '$n eski tarama silindi';
  }

  @override
  String get dataDeleteAll => 'Bütün geçmişi sil';

  @override
  String get dataDeleteAllTitle => 'Bütün geçmiş silinsin mi?';

  @override
  String get dataDeleteAllBody =>
      'Taramalar, cihazların IP geçmişi ve verdiğin etiketler silinir. Geri alınamaz.';

  @override
  String get dataDeletedAll => 'Bütün geçmiş silindi';

  @override
  String get deleteScan => 'Bu taramayı sil';

  @override
  String get settingsAbout => 'NetTara hakkında';

  @override
  String aboutVersion(String x) {
    return 'Sürüm $x';
  }

  @override
  String get aboutEmail => 'E-posta ile yaz';

  @override
  String get aboutWebsite => 'Web sitesi';

  @override
  String get aboutLicenses => 'Lisanslar';

  @override
  String get emailCopied => 'E-posta adresi panoya kopyalandı';

  @override
  String browserFailed(String x) {
    return 'Tarayıcı açılamadı, adres kopyalandı: $x';
  }

  @override
  String get reportTitle => 'Rapor al';

  @override
  String get reportCustomer => 'Müşteri veya yer';

  @override
  String get reportCustomerHint => 'Raporun başlığında görünür';

  @override
  String get reportTechnician => 'Hazırlayan';

  @override
  String get formatPdf => 'PDF rapor';

  @override
  String get formatPdfHint =>
      'Müşteriye teslim için, adres paneli ve cihaz listesiyle';

  @override
  String get formatCsv => 'CSV';

  @override
  String get formatCsvHint => 'Excel ve Google Sheets açar';

  @override
  String get formatJson => 'JSON';

  @override
  String get formatJsonHint => 'Başka bir sisteme aktarmak için';

  @override
  String get formatText => 'Metin';

  @override
  String get formatTextHint => 'Mesaja yapıştırılacak düz özet';

  @override
  String reportSaved(String x) {
    return 'Rapor kaydedildi: $x';
  }

  @override
  String get reportReady => 'Rapor hazır';

  @override
  String reportFailed(String x) {
    return 'Rapor alınamadı: $x';
  }

  @override
  String get reportSubject => 'NetTara ağ raporu';

  @override
  String get reportHeading => 'Ağ raporu';

  @override
  String get reportDate => 'Tarih';

  @override
  String get reportNetwork => 'Ağ';

  @override
  String get reportMode => 'Tarama';

  @override
  String get reportDevices => 'Cihazlar';

  @override
  String get reportSurveillance => 'Kamera, kayıt cihazı ve switch';

  @override
  String get reportOther => 'Diğer cihazlar';

  @override
  String get reportFindings => 'Güvenlik bulguları';

  @override
  String get reportNoFindings =>
      'Bakılan portlarda dikkat gerektiren bir servis bulunmadı.';

  @override
  String get reportPortsNotChecked => 'Bu taramada portlara bakılmadı.';

  @override
  String reportAddressPanel(String x) {
    return 'Adres paneli $x';
  }

  @override
  String get reportAddressPanelNote =>
      'Dolu kareler yanıt veren adreslerdir. Boş kareler tarama anında yanıt vermedi.';

  @override
  String reportPage(int a, int b) {
    return 'Sayfa $a / $b';
  }

  @override
  String get reportFooter => 'NetTara ile hazırlandı';

  @override
  String get colStatus => 'Durum';

  @override
  String get colLabel => 'Etiket';

  @override
  String get colArp => 'ARP türü';

  @override
  String get colResponseMs => 'Yanıt süresi (ms)';

  @override
  String get colRisk => 'Risk';

  @override
  String get classIpCamera => 'IP kamera';

  @override
  String get classNvr => 'Kayıt cihazı';

  @override
  String get classSwitch => 'Switch';

  @override
  String get classRouter => 'Router';

  @override
  String get classAccessPoint => 'Erişim noktası';

  @override
  String get classPrinter => 'Yazıcı';

  @override
  String get classNas => 'Depolama';

  @override
  String get classVoip => 'IP telefon';

  @override
  String get classComputer => 'Bilgisayar';

  @override
  String get classMobile => 'Telefon, tablet';

  @override
  String get classMedia => 'TV, medya';

  @override
  String get classSmartHome => 'Akıllı ev';

  @override
  String get classUps => 'UPS';

  @override
  String get classIndustrial => 'Endüstriyel';

  @override
  String get classVm => 'Sanal makine';

  @override
  String get classUnknown => 'Tanınmayan';

  @override
  String countIpCamera(int n) {
    return '$n IP kamera';
  }

  @override
  String countNvr(int n) {
    return '$n kayıt cihazı';
  }

  @override
  String countSwitch(int n) {
    return '$n switch';
  }

  @override
  String countRouter(int n) {
    return '$n router';
  }

  @override
  String countAccessPoint(int n) {
    return '$n erişim noktası';
  }

  @override
  String countPrinter(int n) {
    return '$n yazıcı';
  }

  @override
  String countNas(int n) {
    return '$n depolama cihazı';
  }

  @override
  String countVoip(int n) {
    return '$n IP telefon';
  }

  @override
  String countComputer(int n) {
    return '$n bilgisayar';
  }

  @override
  String countMobile(int n) {
    return '$n telefon veya tablet';
  }

  @override
  String countMedia(int n) {
    return '$n TV veya medya cihazı';
  }

  @override
  String countSmartHome(int n) {
    return '$n akıllı ev cihazı';
  }

  @override
  String countUps(int n) {
    return '$n UPS';
  }

  @override
  String countIndustrial(int n) {
    return '$n endüstriyel cihaz';
  }

  @override
  String countVm(int n) {
    return '$n sanal makine';
  }

  @override
  String countUnknown(int n) {
    return '$n tanınmayan cihaz';
  }

  @override
  String get certaintyNone => 'Belirsiz';

  @override
  String get certaintyLow => 'Olabilir';

  @override
  String get certaintyMedium => 'Muhtemel';

  @override
  String get certaintyHigh => 'Büyük olasılıkla';

  @override
  String get certaintyConfirmed => 'Doğrulandı';

  @override
  String get riskNone => 'Risk yok';

  @override
  String get riskLow => 'Düşük risk';

  @override
  String get riskMedium => 'Orta risk';

  @override
  String get riskHigh => 'Yüksek risk';

  @override
  String get capOther => 'Diğer';

  @override
  String get capRepeater => 'Yineleyici';

  @override
  String get capBridge => 'Switch';

  @override
  String get capAp => 'Erişim noktası';

  @override
  String get capRouter => 'Yönlendirici';

  @override
  String get capPhone => 'Telefon';

  @override
  String get capDocsis => 'DOCSIS';

  @override
  String get capStation => 'Uç cihaz';

  @override
  String get capHost => 'Bilgisayar';

  @override
  String get port21 => 'Parola şifresiz gider. Mümkünse SFTP kullan.';

  @override
  String get port22 => 'Şifreli yönetim erişimi. Parola yerine anahtar kullan.';

  @override
  String get port23 => 'Her şey şifresiz gider. Kapat, yerine SSH kullan.';

  @override
  String get port80 =>
      'Web arayüzü şifresiz. Kamera parolası düz metin gidebilir.';

  @override
  String get port139 => 'Eski dosya paylaşımı, çoğu zaman gerekmez.';

  @override
  String get port445 =>
      'Fidye yazılımlarının en çok kullandığı port. Dışarıya kapalı olmalı.';

  @override
  String get port554 =>
      'Kamera görüntüsü. Parola kapalıysa herkes izleyebilir.';

  @override
  String get port1883 => 'Şifresiz IoT mesajları.';

  @override
  String get port3389 => 'Uzak masaüstü. Parola denemelerinin başlıca hedefi.';

  @override
  String get port8899 =>
      'Kamera yönetimi. Fabrika parolası çoğu zaman değiştirilmez.';

  @override
  String get port9100 => 'Doğrudan yazdırma, parola sormaz.';

  @override
  String get camerasTitle => 'Kameralar';

  @override
  String camerasAllOk(int n) {
    return '$n kamera ve kayıt cihazı yerinde';
  }

  @override
  String camerasMissing(int n) {
    return '$n kayıp';
  }

  @override
  String camerasWrongNetwork(int n) {
    return '$n yanlış ağda';
  }

  @override
  String camerasShared(int n) {
    return '$n adres çakışması';
  }

  @override
  String camerasSilent(int n) {
    return '$n yanıt vermiyor';
  }

  @override
  String get cameraGroupMissing => 'Kayıp';

  @override
  String get cameraGroupWrong => 'Yanlış ağda';

  @override
  String get cameraGroupShared => 'Aynı adresi kullananlar';

  @override
  String get cameraGroupSilent => 'Yanıt vermiyor';

  @override
  String get cameraGroupMoved => 'Adresi değişti';

  @override
  String get cameraGroupOk => 'Yerinde';

  @override
  String cameraMissingHint(String date) {
    return 'En son $date tarihinde bu adresteydi. Elektriğine, kablosuna ve takılı olduğu switch portuna bak.';
  }

  @override
  String cameraWrongHint(String address) {
    return 'Kabloda duruyor ama adresi bu ağa ait değil, kayıt cihazı ona bağlanamayabilir. Web sayfasına girmek için bilgisayarına geçici olarak $address adresini ver.';
  }

  @override
  String cameraSharedHint(String address, String names) {
    return '$address adresini birden çok cihaz kullanıyor: $names. Birlikte çalışamazlar. Birini takılı bırakıp diğerlerini sök, adresini değiştir, sonra sıradakini tak.';
  }

  @override
  String get cameraSilentHint =>
      'Ağda izi var ama hiçbir soruya yanıt vermedi. Yeni sökülmüş ya da kilitlenmiş olabilir; elektriğini kesip ver ve yeniden tara.';

  @override
  String cameraMovedHint(String address) {
    return 'Önceki adresi $address. Kayıt cihazında eski adres yazıyorsa görüntü gelmez.';
  }

  @override
  String get cameraRemove => 'Listeden çıkar';

  @override
  String cameraRemoved(String name) {
    return '$name artık kayıp sayılmıyor';
  }

  @override
  String get undo => 'Geri al';

  @override
  String get camerasNone => 'Bu taramada kamera çıkmadı';

  @override
  String get camerasNoScan => 'Kameraları görmek için önce ağı tara';

  @override
  String get camerasFirstScan =>
      'Bu ağın ilk kaydı. Bundan sonraki taramalarda kaybolan kamera burada son görüldüğü adres ve tarihle yazar.';

  @override
  String get camerasTipsTitle => 'Aradığın kamera hiç çıkmıyorsa';

  @override
  String get camerasTipPower =>
      'Işığına ve switch\'teki portun ışığına bak. Elektriği ya da kablosu olmayan kamerayı hiçbir program bulamaz.';

  @override
  String get camerasTipSameSwitch =>
      'Kamerayla aynı switch\'e bağlan. Misafir Wi-Fi\'ı ve ayrı VLAN kameraları gizler.';

  @override
  String get camerasTipDirect =>
      'Kamerayı tek başına, kabloyla bilgisayara bağla ve yeniden tara. PoE kameraya ayrıca elektrik vermen gerekir.';

  @override
  String get changeAddress => 'Adresini değiştir';

  @override
  String get changeAddressTitle => 'Kameranın adresi';

  @override
  String changeAddressNow(String address) {
    return 'Şimdiki adresi $address';
  }

  @override
  String get changeAddressNew => 'Yeni adres';

  @override
  String get changeAddressNewHint =>
      'Boş bir adres önerildi. Modemin kendiliğinden dağıttığı aralıkta olmasın.';

  @override
  String get changeAddressGateway => 'Ağ geçidi (modem)';

  @override
  String changeAddressMask(String mask) {
    return 'Ağ maskesi $mask';
  }

  @override
  String get changeAddressLogin => 'Kameraya giriş';

  @override
  String get changeAddressUser => 'Kullanıcı adı';

  @override
  String get cameraCodeLabel => 'Şifre';

  @override
  String get cameraCodeHint =>
      'Saklanmaz, yalnız bu iş için kameraya gönderilir. Kameralar birkaç yanlış denemede kilitlenir, dikkatli yaz.';

  @override
  String get show => 'Göster';

  @override
  String get hide => 'Gizle';

  @override
  String changeAddressBorrow(String address) {
    return 'Kamera başka bir ağın adresinde. Windows bir kez yönetici izni soracak: bilgisayarına geçici olarak $address adresi verilir, iş bitince geri alınır.';
  }

  @override
  String changeAddressNoRoute(String address) {
    return 'Kamera başka bir ağın adresinde, buradan ona ulaşılamıyor. Bunu NetTara\'nın Windows sürümüyle yap ya da bu cihaza ağ ayarlarından $address adresini verip yeniden dene.';
  }

  @override
  String changeAddressAskTitle(String from, String to) {
    return '$from yerine $to yazılsın mı?';
  }

  @override
  String get changeAddressAskBody =>
      'Kameranın görüntüsü kısa süre kesilir. Kayıt cihazına da yeni adresi yazman gerekir.';

  @override
  String get changeAddressGo => 'Değiştir';

  @override
  String get stepChecking => 'Yeni adres boş mu, bakılıyor';

  @override
  String get stepBorrowing => 'Bilgisayara geçici adres veriliyor';

  @override
  String get stepSigningIn => 'Kameraya giriliyor';

  @override
  String get stepWriting => 'Yeni adres yazılıyor';

  @override
  String get stepFinding =>
      'Kamera yeni adresinde aranıyor, bir iki dakika sürebilir';

  @override
  String changeAddressDone(String address) {
    return 'Kamera artık $address adresinde';
  }

  @override
  String get changeAddressDoneHint =>
      'Kayıt cihazına da bu adresi yaz, yoksa görüntü gelmez.';

  @override
  String get changeAddressUnseen => 'Adres yazıldı ama kamera henüz görünmedi';

  @override
  String changeAddressUnseenHint(String address) {
    return 'Kamera yeniden başlıyor olabilir. Bir iki dakika sonra yeniden tara; $address adresinde çıkmalı.';
  }

  @override
  String problemInvalid(String address) {
    return 'Bu ağda kullanılabilecek bir adres yaz, örneğin $address';
  }

  @override
  String get problemGateway => 'Ağ geçidi yeni adresle aynı ağda olmalı';

  @override
  String get problemSame => 'Kamera zaten bu adreste';

  @override
  String get problemTaken => 'Son taramada bu adreste başka bir cihaz vardı';

  @override
  String get cameraErrorUnreachable =>
      'Kameraya bağlanılamadı. Elektriğine ve kablosuna bak, sonra yeniden dene. Hiçbir şey değişmedi.';

  @override
  String get cameraErrorPassword =>
      'Kamera kullanıcı adını ya da şifreyi kabul etmedi. Hiçbir şey değişmedi. Birkaç yanlış denemede kamera bir süre kilitlenir.';

  @override
  String get cameraErrorForbidden =>
      'Bu kullanıcının ayar değiştirme yetkisi yok. Yönetici hesabıyla gir.';

  @override
  String get cameraErrorUnsupported =>
      'Bu kameranın adresi NetTara\'dan değiştirilemiyor. Web sayfasından ya da üreticisinin programından değiştir. Şifresi hiç konmamış yeni bir kamera da böyle görünür.';

  @override
  String cameraErrorRejected(String detail) {
    return 'Kamera yeni adresi kabul etmedi ($detail).';
  }

  @override
  String get cameraErrorOther =>
      'Bu adreste başka bir cihaz yanıt verdi, hiçbir şey değiştirilmedi. Aynı adresteki diğer cihazı söküp yeniden dene.';

  @override
  String cameraErrorTaken(String address) {
    return '$address adresini başka bir cihaz kullanıyor. Başka bir adres seç.';
  }

  @override
  String get cameraErrorPermission =>
      'Yönetici izni verilmedi, hiçbir şey değişmedi.';

  @override
  String get cameraErrorTemporary =>
      'Bilgisayara geçici adres verilemedi, hiçbir şey değişmedi. O adresi başka bir cihaz kullanıyor olabilir.';

  @override
  String get changeAddressShared =>
      'Bu adreste birden çok cihaz var, hangisine yazılacağı bilinemez. Birini takılı bırakıp diğerlerini sök, yeniden tara.';
}
