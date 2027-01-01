import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('tr'),
  ];

  /// No description provided for @appTagline.
  ///
  /// In tr, this message translates to:
  /// **'Ağda ne var, hangi adres boş'**
  String get appTagline;

  /// No description provided for @navScan.
  ///
  /// In tr, this message translates to:
  /// **'Ağ'**
  String get navScan;

  /// No description provided for @navMap.
  ///
  /// In tr, this message translates to:
  /// **'Harita'**
  String get navMap;

  /// No description provided for @navHistory.
  ///
  /// In tr, this message translates to:
  /// **'Geçmiş'**
  String get navHistory;

  /// No description provided for @navGuide.
  ///
  /// In tr, this message translates to:
  /// **'Kılavuz'**
  String get navGuide;

  /// No description provided for @navSettings.
  ///
  /// In tr, this message translates to:
  /// **'Ayarlar'**
  String get navSettings;

  /// No description provided for @back.
  ///
  /// In tr, this message translates to:
  /// **'Geri'**
  String get back;

  /// No description provided for @close.
  ///
  /// In tr, this message translates to:
  /// **'Kapat'**
  String get close;

  /// No description provided for @cancel.
  ///
  /// In tr, this message translates to:
  /// **'Vazgeç'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In tr, this message translates to:
  /// **'Sil'**
  String get delete;

  /// No description provided for @save.
  ///
  /// In tr, this message translates to:
  /// **'Kaydet'**
  String get save;

  /// No description provided for @saved.
  ///
  /// In tr, this message translates to:
  /// **'Kaydedildi'**
  String get saved;

  /// No description provided for @copy.
  ///
  /// In tr, this message translates to:
  /// **'Kopyala'**
  String get copy;

  /// No description provided for @copied.
  ///
  /// In tr, this message translates to:
  /// **'{x} kopyalandı'**
  String copied(String x);

  /// No description provided for @add.
  ///
  /// In tr, this message translates to:
  /// **'Ekle'**
  String get add;

  /// No description provided for @change.
  ///
  /// In tr, this message translates to:
  /// **'Değiştir'**
  String get change;

  /// No description provided for @remove.
  ///
  /// In tr, this message translates to:
  /// **'Kaldır'**
  String get remove;

  /// No description provided for @unknown.
  ///
  /// In tr, this message translates to:
  /// **'Bilinmiyor'**
  String get unknown;

  /// No description provided for @unknownDevice.
  ///
  /// In tr, this message translates to:
  /// **'Bilinmeyen cihaz'**
  String get unknownDevice;

  /// No description provided for @readyHeadline.
  ///
  /// In tr, this message translates to:
  /// **'{n} adres taranacak'**
  String readyHeadline(int n);

  /// No description provided for @noNetworkHeadline.
  ///
  /// In tr, this message translates to:
  /// **'Ağ bulunamadı'**
  String get noNetworkHeadline;

  /// No description provided for @noNetworkHint.
  ///
  /// In tr, this message translates to:
  /// **'Bir ağa bağlan ya da Ayarlar\'dan taranacak aralığı yaz.'**
  String get noNetworkHint;

  /// No description provided for @scanHeadline.
  ///
  /// In tr, this message translates to:
  /// **'{n} cihaz'**
  String scanHeadline(int n);

  /// No description provided for @scanningHeadline.
  ///
  /// In tr, this message translates to:
  /// **'%{n}'**
  String scanningHeadline(int n);

  /// No description provided for @stoppedHeadline.
  ///
  /// In tr, this message translates to:
  /// **'Tarama durdu'**
  String get stoppedHeadline;

  /// No description provided for @nothingFoundHeadline.
  ///
  /// In tr, this message translates to:
  /// **'Cihaz bulunamadı'**
  String get nothingFoundHeadline;

  /// No description provided for @nothingFoundHint.
  ///
  /// In tr, this message translates to:
  /// **'Hiçbir adres yanıt vermedi. Kabloyu ve ağı kontrol et, sonra Ayarlar\'dan bekleme süresini artırıp yeniden dene.'**
  String get nothingFoundHint;

  /// No description provided for @stoppedHint.
  ///
  /// In tr, this message translates to:
  /// **'Durdurana kadar bulunanlar burada kalır.'**
  String get stoppedHint;

  /// No description provided for @failedHeadline.
  ///
  /// In tr, this message translates to:
  /// **'Tarama yapılamadı'**
  String get failedHeadline;

  /// No description provided for @errorNoNetwork.
  ///
  /// In tr, this message translates to:
  /// **'Taranacak ağ bulunamadı. Bir ağa bağlan ya da Ayarlar\'dan taranacak aralığı yaz.'**
  String get errorNoNetwork;

  /// No description provided for @errorUnexpected.
  ///
  /// In tr, this message translates to:
  /// **'Beklenmeyen bir hata oldu: {x}'**
  String errorUnexpected(String x);

  /// No description provided for @scanStart.
  ///
  /// In tr, this message translates to:
  /// **'Ağı tara'**
  String get scanStart;

  /// No description provided for @scanAgain.
  ///
  /// In tr, this message translates to:
  /// **'Yeniden tara'**
  String get scanAgain;

  /// No description provided for @scanStop.
  ///
  /// In tr, this message translates to:
  /// **'Durdur'**
  String get scanStop;

  /// No description provided for @modeSimple.
  ///
  /// In tr, this message translates to:
  /// **'Basit'**
  String get modeSimple;

  /// No description provided for @modeAdvanced.
  ///
  /// In tr, this message translates to:
  /// **'Gelişmiş'**
  String get modeAdvanced;

  /// No description provided for @modeExtreme.
  ///
  /// In tr, this message translates to:
  /// **'Ekstrem'**
  String get modeExtreme;

  /// No description provided for @modeSimpleHint.
  ///
  /// In tr, this message translates to:
  /// **'Bağlı olduğun ağdaki cihazları bulur.'**
  String get modeSimpleHint;

  /// No description provided for @modeAdvancedHint.
  ///
  /// In tr, this message translates to:
  /// **'Yaygın kamera ve ofis ağlarını da tarar, daha uzun sürer.'**
  String get modeAdvancedHint;

  /// No description provided for @modeAdvancedHintOwn.
  ///
  /// In tr, this message translates to:
  /// **'Kendi ağını tarar. Yaygın ağları da taramak Ayarlar\'dan açılır.'**
  String get modeAdvancedHintOwn;

  /// No description provided for @modeExtremeHint.
  ///
  /// In tr, this message translates to:
  /// **'Bulduğu her cihazın açık portlarına da bakar.'**
  String get modeExtremeHint;

  /// No description provided for @phaseIdle.
  ///
  /// In tr, this message translates to:
  /// **'Hazır'**
  String get phaseIdle;

  /// No description provided for @phasePreparing.
  ///
  /// In tr, this message translates to:
  /// **'Hazırlanıyor'**
  String get phasePreparing;

  /// No description provided for @phaseDiscovering.
  ///
  /// In tr, this message translates to:
  /// **'Cihazlar aranıyor'**
  String get phaseDiscovering;

  /// No description provided for @phaseArp.
  ///
  /// In tr, this message translates to:
  /// **'MAC adresleri eşleniyor'**
  String get phaseArp;

  /// No description provided for @phaseHostnames.
  ///
  /// In tr, this message translates to:
  /// **'Cihaz adları soruluyor'**
  String get phaseHostnames;

  /// No description provided for @phasePorts.
  ///
  /// In tr, this message translates to:
  /// **'Portlara bakılıyor'**
  String get phasePorts;

  /// No description provided for @phaseIdentifying.
  ///
  /// In tr, this message translates to:
  /// **'Cihaz türleri belirleniyor'**
  String get phaseIdentifying;

  /// No description provided for @phaseSaving.
  ///
  /// In tr, this message translates to:
  /// **'Sonuçlar kaydediliyor'**
  String get phaseSaving;

  /// No description provided for @phaseCompleted.
  ///
  /// In tr, this message translates to:
  /// **'Tamamlandı'**
  String get phaseCompleted;

  /// No description provided for @phaseCancelled.
  ///
  /// In tr, this message translates to:
  /// **'Durduruldu'**
  String get phaseCancelled;

  /// No description provided for @phaseFailed.
  ///
  /// In tr, this message translates to:
  /// **'Başarısız'**
  String get phaseFailed;

  /// No description provided for @progressDetail.
  ///
  /// In tr, this message translates to:
  /// **'{a} / {b} adres'**
  String progressDetail(int a, int b);

  /// No description provided for @remaining.
  ///
  /// In tr, this message translates to:
  /// **'kalan {x}'**
  String remaining(String x);

  /// No description provided for @durationMinSec.
  ///
  /// In tr, this message translates to:
  /// **'{a} dk {b} sn'**
  String durationMinSec(int a, int b);

  /// No description provided for @durationSec.
  ///
  /// In tr, this message translates to:
  /// **'{n} sn'**
  String durationSec(int n);

  /// No description provided for @chooseNetwork.
  ///
  /// In tr, this message translates to:
  /// **'Taranacak ağ'**
  String get chooseNetwork;

  /// No description provided for @networkVirtual.
  ///
  /// In tr, this message translates to:
  /// **'sanal'**
  String get networkVirtual;

  /// No description provided for @networkAuto.
  ///
  /// In tr, this message translates to:
  /// **'Ağ seç'**
  String get networkAuto;

  /// No description provided for @customRanges.
  ///
  /// In tr, this message translates to:
  /// **'{n} özel aralık'**
  String customRanges(int n);

  /// No description provided for @panelTitle.
  ///
  /// In tr, this message translates to:
  /// **'Adres paneli'**
  String get panelTitle;

  /// No description provided for @panelFree.
  ///
  /// In tr, this message translates to:
  /// **'{x} yanıt vermedi, boş olabilir'**
  String panelFree(String x);

  /// No description provided for @panelNotScanned.
  ///
  /// In tr, this message translates to:
  /// **'{x} henüz taranmadı'**
  String panelNotScanned(String x);

  /// No description provided for @panelReservedNetwork.
  ///
  /// In tr, this message translates to:
  /// **'{x} ağ adresi, cihaza verilmez'**
  String panelReservedNetwork(String x);

  /// No description provided for @panelReservedBroadcast.
  ///
  /// In tr, this message translates to:
  /// **'{x} yayın adresi, cihaza verilmez'**
  String panelReservedBroadcast(String x);

  /// No description provided for @panelFreeRun.
  ///
  /// In tr, this message translates to:
  /// **'En uzun boş aralık {a} – {b}'**
  String panelFreeRun(String a, String b);

  /// No description provided for @panelNoFree.
  ///
  /// In tr, this message translates to:
  /// **'Bu blokta boş adres görünmüyor'**
  String get panelNoFree;

  /// No description provided for @panelHint.
  ///
  /// In tr, this message translates to:
  /// **'Bir adrese dokun: dolu mu, boş mu gör.'**
  String get panelHint;

  /// No description provided for @panelSemantics.
  ///
  /// In tr, this message translates to:
  /// **'{x} bloğunda {n} dolu adres'**
  String panelSemantics(String x, int n);

  /// No description provided for @searchHint.
  ///
  /// In tr, this message translates to:
  /// **'IP, MAC, ad veya port ara'**
  String get searchHint;

  /// No description provided for @filterAll.
  ///
  /// In tr, this message translates to:
  /// **'Hepsi'**
  String get filterAll;

  /// No description provided for @filterOnline.
  ///
  /// In tr, this message translates to:
  /// **'Yanıt verenler'**
  String get filterOnline;

  /// No description provided for @filterPorts.
  ///
  /// In tr, this message translates to:
  /// **'Açık portu olanlar'**
  String get filterPorts;

  /// No description provided for @filterRisky.
  ///
  /// In tr, this message translates to:
  /// **'Riskli'**
  String get filterRisky;

  /// No description provided for @sort.
  ///
  /// In tr, this message translates to:
  /// **'Sırala'**
  String get sort;

  /// No description provided for @sortIp.
  ///
  /// In tr, this message translates to:
  /// **'IP adresine göre'**
  String get sortIp;

  /// No description provided for @sortVendor.
  ///
  /// In tr, this message translates to:
  /// **'Üreticiye göre'**
  String get sortVendor;

  /// No description provided for @sortRisk.
  ///
  /// In tr, this message translates to:
  /// **'Riske göre'**
  String get sortRisk;

  /// No description provided for @sortResponse.
  ///
  /// In tr, this message translates to:
  /// **'Yanıt süresine göre'**
  String get sortResponse;

  /// No description provided for @noMatch.
  ///
  /// In tr, this message translates to:
  /// **'Eşleşen cihaz yok'**
  String get noMatch;

  /// No description provided for @noMatchHint.
  ///
  /// In tr, this message translates to:
  /// **'Aramayı ya da filtreyi değiştir.'**
  String get noMatchHint;

  /// No description provided for @clearFilters.
  ///
  /// In tr, this message translates to:
  /// **'Filtreleri temizle'**
  String get clearFilters;

  /// No description provided for @notAnswering.
  ///
  /// In tr, this message translates to:
  /// **'Yanıt vermiyor'**
  String get notAnswering;

  /// No description provided for @notAnsweringDetail.
  ///
  /// In tr, this message translates to:
  /// **'ARP kaydı var ama bağlantı isteklerine yanıt vermiyor'**
  String get notAnsweringDetail;

  /// No description provided for @answering.
  ///
  /// In tr, this message translates to:
  /// **'Yanıt veriyor'**
  String get answering;

  /// No description provided for @newTag.
  ///
  /// In tr, this message translates to:
  /// **'Yeni'**
  String get newTag;

  /// No description provided for @colAddress.
  ///
  /// In tr, this message translates to:
  /// **'Adres'**
  String get colAddress;

  /// No description provided for @colDevice.
  ///
  /// In tr, this message translates to:
  /// **'Cihaz'**
  String get colDevice;

  /// No description provided for @colType.
  ///
  /// In tr, this message translates to:
  /// **'Tür'**
  String get colType;

  /// No description provided for @colPorts.
  ///
  /// In tr, this message translates to:
  /// **'Portlar'**
  String get colPorts;

  /// No description provided for @selectDevice.
  ///
  /// In tr, this message translates to:
  /// **'Ayrıntı için listeden bir cihaz seç'**
  String get selectDevice;

  /// No description provided for @changesHeadlineBoth.
  ///
  /// In tr, this message translates to:
  /// **'{a} yeni cihaz, {b} cihaz ayrıldı'**
  String changesHeadlineBoth(int a, int b);

  /// No description provided for @changesHeadlineNew.
  ///
  /// In tr, this message translates to:
  /// **'{n} yeni cihaz'**
  String changesHeadlineNew(int n);

  /// No description provided for @changesHeadlineGone.
  ///
  /// In tr, this message translates to:
  /// **'{n} cihaz artık yanıt vermiyor'**
  String changesHeadlineGone(int n);

  /// No description provided for @changesHeadlineOther.
  ///
  /// In tr, this message translates to:
  /// **'Ağda değişiklik var'**
  String get changesHeadlineOther;

  /// No description provided for @changesSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Önceki taramaya göre {n} değişiklik'**
  String changesSubtitle(int n);

  /// No description provided for @mobileLimitTitle.
  ///
  /// In tr, this message translates to:
  /// **'Telefonda çoğu MAC adresi görünmez'**
  String get mobileLimitTitle;

  /// No description provided for @mobileLimitBody.
  ///
  /// In tr, this message translates to:
  /// **'Android, uygulamalara ARP tablosunu göstermiyor. MAC adresi ve üretici yalnız kendini söyleyen cihazlarda çıkar: Windows, Ubiquiti, birçok kamera. Modemde SNMP açıksa ayarlardan açınca hepsi okunabilir. Eksiksiz liste için bilgisayardan tara.'**
  String get mobileLimitBody;

  /// No description provided for @webLimitBody.
  ///
  /// In tr, this message translates to:
  /// **'Tarayıcıda ham ağ erişimi yok, NetTara burada tarama yapamaz.'**
  String get webLimitBody;

  /// No description provided for @noticePcapMissing.
  ///
  /// In tr, this message translates to:
  /// **'Switch komşuluğu okunamadı: bilgisayarda Npcap kurulu değil. npcap.com\'dan, \"WinPcap API-compatible Mode\" seçili olarak kurulur.'**
  String get noticePcapMissing;

  /// No description provided for @noticePcapFailed.
  ///
  /// In tr, this message translates to:
  /// **'Switch komşuluğu okunamadı: {x}'**
  String noticePcapFailed(String x);

  /// No description provided for @sectionIdentity.
  ///
  /// In tr, this message translates to:
  /// **'Cihaz bilgileri'**
  String get sectionIdentity;

  /// No description provided for @sectionType.
  ///
  /// In tr, this message translates to:
  /// **'Neden {x} diyoruz?'**
  String sectionType(String x);

  /// No description provided for @sectionPorts.
  ///
  /// In tr, this message translates to:
  /// **'Açık portlar'**
  String get sectionPorts;

  /// No description provided for @sectionFindings.
  ///
  /// In tr, this message translates to:
  /// **'Güvenlik bulguları'**
  String get sectionFindings;

  /// No description provided for @sectionPhoto.
  ///
  /// In tr, this message translates to:
  /// **'Montaj fotoğrafı'**
  String get sectionPhoto;

  /// No description provided for @sectionLabel.
  ///
  /// In tr, this message translates to:
  /// **'Etiket ve not'**
  String get sectionLabel;

  /// No description provided for @sectionNeighbor.
  ///
  /// In tr, this message translates to:
  /// **'Bağlı olduğun switch'**
  String get sectionNeighbor;

  /// No description provided for @fieldIp.
  ///
  /// In tr, this message translates to:
  /// **'IP adresi'**
  String get fieldIp;

  /// No description provided for @fieldMac.
  ///
  /// In tr, this message translates to:
  /// **'MAC adresi'**
  String get fieldMac;

  /// No description provided for @fieldVendor.
  ///
  /// In tr, this message translates to:
  /// **'Üretici'**
  String get fieldVendor;

  /// No description provided for @fieldHostname.
  ///
  /// In tr, this message translates to:
  /// **'Ağ adı'**
  String get fieldHostname;

  /// No description provided for @fieldStatus.
  ///
  /// In tr, this message translates to:
  /// **'Durum'**
  String get fieldStatus;

  /// No description provided for @fieldResponse.
  ///
  /// In tr, this message translates to:
  /// **'Yanıt süresi'**
  String get fieldResponse;

  /// No description provided for @fieldArp.
  ///
  /// In tr, this message translates to:
  /// **'Adres kaydı'**
  String get fieldArp;

  /// No description provided for @fieldFirstSeen.
  ///
  /// In tr, this message translates to:
  /// **'İlk görülme'**
  String get fieldFirstSeen;

  /// No description provided for @fieldLastSeen.
  ///
  /// In tr, this message translates to:
  /// **'Son görülme'**
  String get fieldLastSeen;

  /// No description provided for @fieldType.
  ///
  /// In tr, this message translates to:
  /// **'Tür'**
  String get fieldType;

  /// No description provided for @fieldConfidence.
  ///
  /// In tr, this message translates to:
  /// **'Güven'**
  String get fieldConfidence;

  /// No description provided for @fieldModel.
  ///
  /// In tr, this message translates to:
  /// **'Model'**
  String get fieldModel;

  /// No description provided for @fieldPort.
  ///
  /// In tr, this message translates to:
  /// **'Port'**
  String get fieldPort;

  /// No description provided for @fieldCapabilities.
  ///
  /// In tr, this message translates to:
  /// **'Yetenekler'**
  String get fieldCapabilities;

  /// No description provided for @fieldPlatform.
  ///
  /// In tr, this message translates to:
  /// **'Platform'**
  String get fieldPlatform;

  /// No description provided for @fieldChassis.
  ///
  /// In tr, this message translates to:
  /// **'Şasi kimliği'**
  String get fieldChassis;

  /// No description provided for @fieldSoftware.
  ///
  /// In tr, this message translates to:
  /// **'Yazılım'**
  String get fieldSoftware;

  /// No description provided for @arpDynamic.
  ///
  /// In tr, this message translates to:
  /// **'Dinamik (DHCP)'**
  String get arpDynamic;

  /// No description provided for @arpStatic.
  ///
  /// In tr, this message translates to:
  /// **'Statik'**
  String get arpStatic;

  /// No description provided for @neighborConfirmed.
  ///
  /// In tr, this message translates to:
  /// **'{x} ile switch\'in kendisi bildirdi.'**
  String neighborConfirmed(String x);

  /// No description provided for @unknownWhy.
  ///
  /// In tr, this message translates to:
  /// **'Bu cihaz kendini tanıtmadı, türü bu yüzden bilinmiyor.'**
  String get unknownWhy;

  /// No description provided for @unknownWhyPhone.
  ///
  /// In tr, this message translates to:
  /// **'Bu cihaz kendini tanıtmadı. Telefon MAC adresini okuyamadığı için üreticisi de görünmüyor; aynı ağı bilgisayardan tararsan çoğu zaman çıkar.'**
  String get unknownWhyPhone;

  /// No description provided for @reportOutside.
  ///
  /// In tr, this message translates to:
  /// **'Taranan ağın dışında'**
  String get reportOutside;

  /// No description provided for @reportOutsideNote.
  ///
  /// In tr, this message translates to:
  /// **'Bu cihazların adresi taranan ağa ait değil. Kendilerini duyurdukları için göründüler; web arayüzlerine bu ağdan girilemeyebilir.'**
  String get reportOutsideNote;

  /// No description provided for @outsideNetwork.
  ///
  /// In tr, this message translates to:
  /// **'Bu cihazın adresi taranan ağa ait değil. Kendini duyurduğu için göründü; web arayüzüne bu ağdan girilemeyebilir.'**
  String get outsideNetwork;

  /// No description provided for @noticeDiscoverySilent.
  ///
  /// In tr, this message translates to:
  /// **'Kamera, yazıcı ve modem duyurularının hiçbirine yanıt gelmedi. Windows Güvenlik Duvarı NetTara\'yı engelliyor olabilir; bazı kameralar bu yüzden eksik kalır. Güvenlik duvarı ayarlarında NetTara\'ya izin verip yeniden tara.'**
  String get noticeDiscoverySilent;

  /// No description provided for @openWeb.
  ///
  /// In tr, this message translates to:
  /// **'Web arayüzünü aç'**
  String get openWeb;

  /// No description provided for @copyRtsp.
  ///
  /// In tr, this message translates to:
  /// **'RTSP adresini kopyala'**
  String get copyRtsp;

  /// No description provided for @rtspLabel.
  ///
  /// In tr, this message translates to:
  /// **'RTSP adresi'**
  String get rtspLabel;

  /// No description provided for @openGuide.
  ///
  /// In tr, this message translates to:
  /// **'Kılavuzu aç'**
  String get openGuide;

  /// No description provided for @noGuide.
  ///
  /// In tr, this message translates to:
  /// **'Bu cihaz türü için kılavuz yok'**
  String get noGuide;

  /// No description provided for @unknownService.
  ///
  /// In tr, this message translates to:
  /// **'Bilinmeyen servis'**
  String get unknownService;

  /// No description provided for @noPortsChecked.
  ///
  /// In tr, this message translates to:
  /// **'Portlara bakmak için Ekstrem tarama yap.'**
  String get noPortsChecked;

  /// No description provided for @labelField.
  ///
  /// In tr, this message translates to:
  /// **'Etiket'**
  String get labelField;

  /// No description provided for @labelHint.
  ///
  /// In tr, this message translates to:
  /// **'Kamera 3, otopark girişi'**
  String get labelHint;

  /// No description provided for @noteField.
  ///
  /// In tr, this message translates to:
  /// **'Not'**
  String get noteField;

  /// No description provided for @noteHint.
  ///
  /// In tr, this message translates to:
  /// **'Kablo numarası, montaj yeri, kurulum tarihi'**
  String get noteHint;

  /// No description provided for @labelNotPersistent.
  ///
  /// In tr, this message translates to:
  /// **'MAC adresi okunamadı. Etiket bu taramaya ve raporuna yazılır, sonraki taramaya taşınmaz.'**
  String get labelNotPersistent;

  /// No description provided for @photoAdd.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraf ekle'**
  String get photoAdd;

  /// No description provided for @photoHint.
  ///
  /// In tr, this message translates to:
  /// **'Kameranın takıldığı yeri çek, sonraki bakımda aramazsın.'**
  String get photoHint;

  /// No description provided for @photoOpenFailed.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraf açılamadı'**
  String get photoOpenFailed;

  /// No description provided for @photoAddFailed.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraf eklenemedi: {x}'**
  String photoAddFailed(String x);

  /// No description provided for @photoRemoveFailed.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraf kaldırılamadı: {x}'**
  String photoRemoveFailed(String x);

  /// No description provided for @imageGroup.
  ///
  /// In tr, this message translates to:
  /// **'Görsel'**
  String get imageGroup;

  /// No description provided for @mapTitle.
  ///
  /// In tr, this message translates to:
  /// **'Harita'**
  String get mapTitle;

  /// No description provided for @mapLive.
  ///
  /// In tr, this message translates to:
  /// **'Canlı'**
  String get mapLive;

  /// No description provided for @mapShowAll.
  ///
  /// In tr, this message translates to:
  /// **'Tamamını göster'**
  String get mapShowAll;

  /// No description provided for @lastScan.
  ///
  /// In tr, this message translates to:
  /// **'Son tarama {x}'**
  String lastScan(String x);

  /// No description provided for @mapLinks.
  ///
  /// In tr, this message translates to:
  /// **'Bağlantılar'**
  String get mapLinks;

  /// No description provided for @mapAddresses.
  ///
  /// In tr, this message translates to:
  /// **'Adresler'**
  String get mapAddresses;

  /// No description provided for @mapRouterUnknown.
  ///
  /// In tr, this message translates to:
  /// **'Ağın kendisi'**
  String get mapRouterUnknown;

  /// No description provided for @freeAddresses.
  ///
  /// In tr, this message translates to:
  /// **'Boş adresler'**
  String get freeAddresses;

  /// No description provided for @mapEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Şema taramadan çizilir'**
  String get mapEmpty;

  /// No description provided for @mapEmptyHint.
  ///
  /// In tr, this message translates to:
  /// **'Ağı bir kez tara, cihazlar burada bağlandıkları yere göre dizilir.'**
  String get mapEmptyHint;

  /// No description provided for @mapMeasured.
  ///
  /// In tr, this message translates to:
  /// **'Switch bildirdi'**
  String get mapMeasured;

  /// No description provided for @mapGuessed.
  ///
  /// In tr, this message translates to:
  /// **'Tahmin'**
  String get mapGuessed;

  /// No description provided for @mapGuessHint.
  ///
  /// In tr, this message translates to:
  /// **'Düz çizgiler switch\'in kendi bildirdiği bağlantılardır, kesik çizgiler tahmindir. Kesin bağlantı için bilgisayarı switch\'e kabloyla tak ve Ayarlar\'dan LLDP/CDP\'yi aç.'**
  String get mapGuessHint;

  /// No description provided for @thisComputer.
  ///
  /// In tr, this message translates to:
  /// **'Bu bilgisayar'**
  String get thisComputer;

  /// No description provided for @thisPhone.
  ///
  /// In tr, this message translates to:
  /// **'Bu telefon'**
  String get thisPhone;

  /// No description provided for @gateway.
  ///
  /// In tr, this message translates to:
  /// **'Ağ geçidi'**
  String get gateway;

  /// No description provided for @unknownNeighbor.
  ///
  /// In tr, this message translates to:
  /// **'Bilinmeyen komşu'**
  String get unknownNeighbor;

  /// No description provided for @historyScans.
  ///
  /// In tr, this message translates to:
  /// **'Taramalar'**
  String get historyScans;

  /// No description provided for @historyDevices.
  ///
  /// In tr, this message translates to:
  /// **'Cihazlar'**
  String get historyDevices;

  /// No description provided for @historyEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Henüz kayıtlı tarama yok'**
  String get historyEmpty;

  /// No description provided for @historyEmptyHint.
  ///
  /// In tr, this message translates to:
  /// **'Her tarama buraya kaydedilir. İkisini karşılaştırınca neyin değiştiğini görürsün.'**
  String get historyEmptyHint;

  /// No description provided for @historyDevicesEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Henüz izlenen cihaz yok'**
  String get historyDevicesEmpty;

  /// No description provided for @historyDevicesEmptyHint.
  ///
  /// In tr, this message translates to:
  /// **'MAC adresi okunan cihazların hangi IP\'leri kullandığı burada birikir.'**
  String get historyDevicesEmptyHint;

  /// No description provided for @historyLoadFailed.
  ///
  /// In tr, this message translates to:
  /// **'Geçmiş okunamadı: {x}'**
  String historyLoadFailed(String x);

  /// No description provided for @historyDetailTitle.
  ///
  /// In tr, this message translates to:
  /// **'Tarama ayrıntısı'**
  String get historyDetailTitle;

  /// No description provided for @compare.
  ///
  /// In tr, this message translates to:
  /// **'Karşılaştır'**
  String get compare;

  /// No description provided for @compareTitle.
  ///
  /// In tr, this message translates to:
  /// **'Karşılaştırma'**
  String get compareTitle;

  /// No description provided for @compareNeedTwo.
  ///
  /// In tr, this message translates to:
  /// **'Karşılaştırmak için iki tarama gerekir'**
  String get compareNeedTwo;

  /// No description provided for @compareNeedTwoHint.
  ///
  /// In tr, this message translates to:
  /// **'Şu an {n} kayıtlı tarama var.'**
  String compareNeedTwoHint(int n);

  /// No description provided for @compareScanA.
  ///
  /// In tr, this message translates to:
  /// **'Tarama A'**
  String get compareScanA;

  /// No description provided for @compareScanB.
  ///
  /// In tr, this message translates to:
  /// **'Tarama B'**
  String get compareScanB;

  /// No description provided for @compareSame.
  ///
  /// In tr, this message translates to:
  /// **'Aynı tarama seçili, iki farklı tarama seç.'**
  String get compareSame;

  /// No description provided for @compareNoChange.
  ///
  /// In tr, this message translates to:
  /// **'Bu iki tarama arasında değişiklik yok'**
  String get compareNoChange;

  /// No description provided for @compareNew.
  ///
  /// In tr, this message translates to:
  /// **'Yeni'**
  String get compareNew;

  /// No description provided for @compareGone.
  ///
  /// In tr, this message translates to:
  /// **'Ayrılan'**
  String get compareGone;

  /// No description provided for @compareIp.
  ///
  /// In tr, this message translates to:
  /// **'IP değişen'**
  String get compareIp;

  /// No description provided for @compareOpened.
  ///
  /// In tr, this message translates to:
  /// **'Port açılan'**
  String get compareOpened;

  /// No description provided for @compareClosed.
  ///
  /// In tr, this message translates to:
  /// **'Port kapanan'**
  String get compareClosed;

  /// No description provided for @changeAppeared.
  ///
  /// In tr, this message translates to:
  /// **'Yeni cihaz'**
  String get changeAppeared;

  /// No description provided for @changeDisappeared.
  ///
  /// In tr, this message translates to:
  /// **'Cihaz ayrıldı'**
  String get changeDisappeared;

  /// No description provided for @changeIp.
  ///
  /// In tr, this message translates to:
  /// **'IP değişti'**
  String get changeIp;

  /// No description provided for @changePortsOpened.
  ///
  /// In tr, this message translates to:
  /// **'Yeni port açıldı'**
  String get changePortsOpened;

  /// No description provided for @changePortsClosed.
  ///
  /// In tr, this message translates to:
  /// **'Port kapandı'**
  String get changePortsClosed;

  /// No description provided for @changeSummaryAppeared.
  ///
  /// In tr, this message translates to:
  /// **'{name} ({ip}) ağa katıldı'**
  String changeSummaryAppeared(String name, String ip);

  /// No description provided for @changeSummaryDisappeared.
  ///
  /// In tr, this message translates to:
  /// **'{name} ({ip}) artık yanıt vermiyor'**
  String changeSummaryDisappeared(String name, String ip);

  /// No description provided for @changeSummaryIp.
  ///
  /// In tr, this message translates to:
  /// **'{name}: {from}, şimdi {to}'**
  String changeSummaryIp(String name, String from, String to);

  /// No description provided for @changeSummaryOpened.
  ///
  /// In tr, this message translates to:
  /// **'{name} ({ip}) üzerinde {ports} portu açıldı'**
  String changeSummaryOpened(String name, String ip, String ports);

  /// No description provided for @changeSummaryClosed.
  ///
  /// In tr, this message translates to:
  /// **'{name} ({ip}) üzerinde {ports} portu kapandı'**
  String changeSummaryClosed(String name, String ip, String ports);

  /// No description provided for @ipStatic.
  ///
  /// In tr, this message translates to:
  /// **'Statik'**
  String get ipStatic;

  /// No description provided for @ipDynamic.
  ///
  /// In tr, this message translates to:
  /// **'Dinamik'**
  String get ipDynamic;

  /// No description provided for @ipUnknown.
  ///
  /// In tr, this message translates to:
  /// **'Belirsiz'**
  String get ipUnknown;

  /// No description provided for @confidenceLow.
  ///
  /// In tr, this message translates to:
  /// **'Düşük güven'**
  String get confidenceLow;

  /// No description provided for @confidenceMedium.
  ///
  /// In tr, this message translates to:
  /// **'Orta güven'**
  String get confidenceMedium;

  /// No description provided for @confidenceHigh.
  ///
  /// In tr, this message translates to:
  /// **'Yüksek güven'**
  String get confidenceHigh;

  /// No description provided for @observedDays.
  ///
  /// In tr, this message translates to:
  /// **'{n} gündür izleniyor'**
  String observedDays(int n);

  /// No description provided for @observedHours.
  ///
  /// In tr, this message translates to:
  /// **'{n} saattir izleniyor'**
  String observedHours(int n);

  /// No description provided for @distinctIps.
  ///
  /// In tr, this message translates to:
  /// **'{n} farklı IP'**
  String distinctIps(int n);

  /// No description provided for @seenTimes.
  ///
  /// In tr, this message translates to:
  /// **'{n} kez'**
  String seenTimes(int n);

  /// No description provided for @guideTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kılavuz'**
  String get guideTitle;

  /// No description provided for @guideCamera.
  ///
  /// In tr, this message translates to:
  /// **'Kamera'**
  String get guideCamera;

  /// No description provided for @guideSwitch.
  ///
  /// In tr, this message translates to:
  /// **'Switch'**
  String get guideSwitch;

  /// No description provided for @guideLoadFailed.
  ///
  /// In tr, this message translates to:
  /// **'Kılavuz açılamadı: {x}'**
  String guideLoadFailed(String x);

  /// No description provided for @guideSearchHint.
  ///
  /// In tr, this message translates to:
  /// **'Ara: RTSP, PoE, 554'**
  String get guideSearchHint;

  /// No description provided for @guideNoResult.
  ///
  /// In tr, this message translates to:
  /// **'\"{x}\" kılavuzda geçmiyor'**
  String guideNoResult(String x);

  /// No description provided for @guideProgress.
  ///
  /// In tr, this message translates to:
  /// **'{a} / {b} adım bitti'**
  String guideProgress(int a, int b);

  /// No description provided for @guideAllDone.
  ///
  /// In tr, this message translates to:
  /// **'Bütün adımlar bitti'**
  String get guideAllDone;

  /// No description provided for @guideReset.
  ///
  /// In tr, this message translates to:
  /// **'Sıfırla'**
  String get guideReset;

  /// No description provided for @guideKeyFact.
  ///
  /// In tr, this message translates to:
  /// **'Önce şunu bil'**
  String get guideKeyFact;

  /// No description provided for @guideExpected.
  ///
  /// In tr, this message translates to:
  /// **'Beklenen sonuç'**
  String get guideExpected;

  /// No description provided for @guideFailure.
  ///
  /// In tr, this message translates to:
  /// **'Olmazsa'**
  String get guideFailure;

  /// No description provided for @guideTip.
  ///
  /// In tr, this message translates to:
  /// **'Saha ipucu'**
  String get guideTip;

  /// No description provided for @guideDetails.
  ///
  /// In tr, this message translates to:
  /// **'Ayrıntılar'**
  String get guideDetails;

  /// No description provided for @guideHideDetails.
  ///
  /// In tr, this message translates to:
  /// **'Ayrıntıları gizle'**
  String get guideHideDetails;

  /// No description provided for @guideMarkDone.
  ///
  /// In tr, this message translates to:
  /// **'Bitti olarak işaretle'**
  String get guideMarkDone;

  /// No description provided for @guideScanFirst.
  ///
  /// In tr, this message translates to:
  /// **'Önce bir tarama yap, sonra rapor al'**
  String get guideScanFirst;

  /// No description provided for @guideRangesExist.
  ///
  /// In tr, this message translates to:
  /// **'Bu aralıklar zaten ekli'**
  String get guideRangesExist;

  /// No description provided for @guideRangesAdded.
  ///
  /// In tr, this message translates to:
  /// **'{n} aralık eklendi, artık bu ağlar taranır. Ayarlar\'dan kaldırabilirsin.'**
  String guideRangesAdded(int n);

  /// No description provided for @poeTitle.
  ///
  /// In tr, this message translates to:
  /// **'PoE hesabı'**
  String get poeTitle;

  /// No description provided for @poeOpen.
  ///
  /// In tr, this message translates to:
  /// **'PoE hesabını aç'**
  String get poeOpen;

  /// No description provided for @poeAddCameras.
  ///
  /// In tr, this message translates to:
  /// **'Kamera ekle'**
  String get poeAddCameras;

  /// No description provided for @poeCameras.
  ///
  /// In tr, this message translates to:
  /// **'Kameralar'**
  String get poeCameras;

  /// No description provided for @poeSwitchBudget.
  ///
  /// In tr, this message translates to:
  /// **'Switch\'in PoE bütçesi'**
  String get poeSwitchBudget;

  /// No description provided for @poeEach.
  ///
  /// In tr, this message translates to:
  /// **'adet başı yaklaşık {n} W'**
  String poeEach(int n);

  /// No description provided for @poeLoad.
  ///
  /// In tr, this message translates to:
  /// **'Kameraların yükü'**
  String get poeLoad;

  /// No description provided for @poeSafeLimit.
  ///
  /// In tr, this message translates to:
  /// **'Güvenli sınır (%80)'**
  String get poeSafeLimit;

  /// No description provided for @poeRemaining.
  ///
  /// In tr, this message translates to:
  /// **'Kalan'**
  String get poeRemaining;

  /// No description provided for @poeOk.
  ///
  /// In tr, this message translates to:
  /// **'Bütçe yeterli'**
  String get poeOk;

  /// No description provided for @poeTight.
  ///
  /// In tr, this message translates to:
  /// **'Sınırda, pay kalmıyor'**
  String get poeTight;

  /// No description provided for @poeOver.
  ///
  /// In tr, this message translates to:
  /// **'Bütçe yetmiyor'**
  String get poeOver;

  /// No description provided for @poeOkAdvice.
  ///
  /// In tr, this message translates to:
  /// **'Bu switch kameraları rahat besler.'**
  String get poeOkAdvice;

  /// No description provided for @poeTightAdvice.
  ///
  /// In tr, this message translates to:
  /// **'Yük, bütçenin %80\'ini aşıyor. Gece IR açılınca kameralar düşebilir. Bir üst model switch ya da ek enjektör kullan.'**
  String get poeTightAdvice;

  /// No description provided for @poeOverAdvice.
  ///
  /// In tr, this message translates to:
  /// **'Yük, switch\'in verebildiğinden fazla. Kameralar bir görünüp bir kaybolur. İki switch\'e böl ya da daha güçlü switch kullan.'**
  String get poeOverAdvice;

  /// No description provided for @poeNote.
  ///
  /// In tr, this message translates to:
  /// **'Değerler tipik tüketimdir. Kesin rakam kameranın veri sayfasında yazar.'**
  String get poeNote;

  /// No description provided for @poeFixed.
  ///
  /// In tr, this message translates to:
  /// **'Sabit kamera (bullet/dome)'**
  String get poeFixed;

  /// No description provided for @poeIr.
  ///
  /// In tr, this message translates to:
  /// **'IR gece görüşlü kamera'**
  String get poeIr;

  /// No description provided for @poePtz.
  ///
  /// In tr, this message translates to:
  /// **'PTZ, motorlu kamera'**
  String get poePtz;

  /// No description provided for @poeHeater.
  ///
  /// In tr, this message translates to:
  /// **'Isıtıcılı dış mekan kamerası'**
  String get poeHeater;

  /// No description provided for @decrease.
  ///
  /// In tr, this message translates to:
  /// **'Azalt'**
  String get decrease;

  /// No description provided for @increase.
  ///
  /// In tr, this message translates to:
  /// **'Artır'**
  String get increase;

  /// No description provided for @settingsLook.
  ///
  /// In tr, this message translates to:
  /// **'Görünüm'**
  String get settingsLook;

  /// No description provided for @settingsTheme.
  ///
  /// In tr, this message translates to:
  /// **'Tema'**
  String get settingsTheme;

  /// No description provided for @themeSystem.
  ///
  /// In tr, this message translates to:
  /// **'Sistem'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In tr, this message translates to:
  /// **'Açık'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In tr, this message translates to:
  /// **'Koyu'**
  String get themeDark;

  /// No description provided for @settingsLanguage.
  ///
  /// In tr, this message translates to:
  /// **'Dil'**
  String get settingsLanguage;

  /// No description provided for @languageSystem.
  ///
  /// In tr, this message translates to:
  /// **'Sistem'**
  String get languageSystem;

  /// No description provided for @settingsNetwork.
  ///
  /// In tr, this message translates to:
  /// **'Taranacak ağ'**
  String get settingsNetwork;

  /// No description provided for @settingsInterface.
  ///
  /// In tr, this message translates to:
  /// **'Ağ bağlantısı'**
  String get settingsInterface;

  /// No description provided for @settingsInterfaceHint.
  ///
  /// In tr, this message translates to:
  /// **'Yanlış ağ taranıyorsa doğrusunu buradan seç. VMware ve WSL gibi sanal ağlar sona atılır.'**
  String get settingsInterfaceHint;

  /// No description provided for @settingsInterfaceNone.
  ///
  /// In tr, this message translates to:
  /// **'Bağlı bir ağ bulunamadı'**
  String get settingsInterfaceNone;

  /// No description provided for @settingsInterfaceFailed.
  ///
  /// In tr, this message translates to:
  /// **'Ağlar listelenemedi: {x}'**
  String settingsInterfaceFailed(String x);

  /// No description provided for @settingsRanges.
  ///
  /// In tr, this message translates to:
  /// **'Özel aralıklar'**
  String get settingsRanges;

  /// No description provided for @settingsRangesHint.
  ///
  /// In tr, this message translates to:
  /// **'Aralık eklersen yalnız onlar taranır. Örnek: 192.168.50.0/24'**
  String get settingsRangesHint;

  /// No description provided for @rangeNeedsCidr.
  ///
  /// In tr, this message translates to:
  /// **'Aralığı 192.168.1.0/24 biçiminde yaz'**
  String get rangeNeedsCidr;

  /// No description provided for @rangeInvalid.
  ///
  /// In tr, this message translates to:
  /// **'Aralık geçersiz ya da çok geniş (en fazla 65536 adres)'**
  String get rangeInvalid;

  /// No description provided for @rangeExists.
  ///
  /// In tr, this message translates to:
  /// **'Bu aralık zaten ekli'**
  String get rangeExists;

  /// No description provided for @settingsWatch.
  ///
  /// In tr, this message translates to:
  /// **'Düzenli tarama'**
  String get settingsWatch;

  /// No description provided for @settingsWatchHint.
  ///
  /// In tr, this message translates to:
  /// **'NetTara açıkken ağı aralıklarla yeniden tarar ve değişeni ana ekranda gösterir. Uygulama kapanınca durur.'**
  String get settingsWatchHint;

  /// No description provided for @watchOff.
  ///
  /// In tr, this message translates to:
  /// **'Kapalı'**
  String get watchOff;

  /// No description provided for @watchMinutes.
  ///
  /// In tr, this message translates to:
  /// **'{n} dk'**
  String watchMinutes(int n);

  /// No description provided for @watchNext.
  ///
  /// In tr, this message translates to:
  /// **'Sıradaki tarama {x}'**
  String watchNext(String x);

  /// No description provided for @settingsSpeed.
  ///
  /// In tr, this message translates to:
  /// **'Tarama hızı'**
  String get settingsSpeed;

  /// No description provided for @settingsProbe.
  ///
  /// In tr, this message translates to:
  /// **'Adres bekleme süresi'**
  String get settingsProbe;

  /// No description provided for @settingsProbeHint.
  ///
  /// In tr, this message translates to:
  /// **'Kısa süre taramayı hızlandırır, yavaş cihazı kaçırabilir.'**
  String get settingsProbeHint;

  /// No description provided for @settingsPort.
  ///
  /// In tr, this message translates to:
  /// **'Port bekleme süresi'**
  String get settingsPort;

  /// No description provided for @settingsPortHint.
  ///
  /// In tr, this message translates to:
  /// **'IP kameralar çoğu zaman daha uzun süre ister.'**
  String get settingsPortHint;

  /// No description provided for @settingsConcurrency.
  ///
  /// In tr, this message translates to:
  /// **'Aynı anda denenen adres'**
  String get settingsConcurrency;

  /// No description provided for @settingsConcurrencyHint.
  ///
  /// In tr, this message translates to:
  /// **'Çok yüksek değer sonuçları bozabilir.'**
  String get settingsConcurrencyHint;

  /// No description provided for @settingsHostnames.
  ///
  /// In tr, this message translates to:
  /// **'Cihaz adlarını sor'**
  String get settingsHostnames;

  /// No description provided for @settingsHostnamesHint.
  ///
  /// In tr, this message translates to:
  /// **'DNS\'ten ve Windows bilgisayarların kendisinden okur, taramayı biraz uzatır.'**
  String get settingsHostnamesHint;

  /// No description provided for @settingsCommon.
  ///
  /// In tr, this message translates to:
  /// **'Yaygın ağları da tara'**
  String get settingsCommon;

  /// No description provided for @settingsCommonHint.
  ///
  /// In tr, this message translates to:
  /// **'Gelişmiş ve Ekstrem modda 12 yaygın ağı ekler, 3000\'den fazla adres demektir.'**
  String get settingsCommonHint;

  /// No description provided for @settingsIdentify.
  ///
  /// In tr, this message translates to:
  /// **'Cihaz tanıma'**
  String get settingsIdentify;

  /// No description provided for @settingsIdentifyToggle.
  ///
  /// In tr, this message translates to:
  /// **'Cihaz türünü bul'**
  String get settingsIdentifyToggle;

  /// No description provided for @settingsIdentifyHint.
  ///
  /// In tr, this message translates to:
  /// **'Cihazın kendini nasıl tanıttığını okur: kamera, switch, yazıcı.'**
  String get settingsIdentifyHint;

  /// No description provided for @settingsOnvif.
  ///
  /// In tr, this message translates to:
  /// **'Kamera ara'**
  String get settingsOnvif;

  /// No description provided for @settingsOnvifHint.
  ///
  /// In tr, this message translates to:
  /// **'ONVIF ve Hikvision ile Dahua\'nın kendi araması. Yanlış ağda kalmış kamerayı da bulur.'**
  String get settingsOnvifHint;

  /// No description provided for @settingsMdns.
  ///
  /// In tr, this message translates to:
  /// **'Yazıcı, TV ve modemleri duyurusundan bul'**
  String get settingsMdns;

  /// No description provided for @settingsMdnsHint.
  ///
  /// In tr, this message translates to:
  /// **'mDNS ve UPnP ile sorar: cihaz adını, türünü ve modelini kendisi söyler.'**
  String get settingsMdnsHint;

  /// No description provided for @settingsLldp.
  ///
  /// In tr, this message translates to:
  /// **'LLDP/CDP ile switch portunu bul'**
  String get settingsLldp;

  /// No description provided for @settingsLldpHint.
  ///
  /// In tr, this message translates to:
  /// **'Bağlı olduğun switch\'i ve portu öğrenir. 45 saniye kadar dinler, Windows\'ta Npcap ister.'**
  String get settingsLldpHint;

  /// No description provided for @settingsDesktopOnly.
  ///
  /// In tr, this message translates to:
  /// **'Yalnız bilgisayarda'**
  String get settingsDesktopOnly;

  /// No description provided for @settingsSnmp.
  ///
  /// In tr, this message translates to:
  /// **'SNMP ile switch modelini ve MAC listesini oku'**
  String get settingsSnmp;

  /// No description provided for @settingsSnmpHint.
  ///
  /// In tr, this message translates to:
  /// **'Kurumsal ağlarda alarm üretebilir, açmadan önce uyarıyı oku.'**
  String get settingsSnmpHint;

  /// No description provided for @snmpDialogTitle.
  ///
  /// In tr, this message translates to:
  /// **'SNMP sorgusu açılsın mı?'**
  String get snmpDialogTitle;

  /// No description provided for @snmpDialogBody.
  ///
  /// In tr, this message translates to:
  /// **'Cihazlara \"public\" parolasıyla istek gönderilir. Kurumsal ağlarda güvenlik yazılımı bunu izinsiz erişim denemesi sayabilir. Yalnız tarama iznin olan ağda aç ve müşteriye önceden haber ver.'**
  String get snmpDialogBody;

  /// No description provided for @snmpDialogConfirm.
  ///
  /// In tr, this message translates to:
  /// **'SNMP\'yi aç'**
  String get snmpDialogConfirm;

  /// No description provided for @settingsData.
  ///
  /// In tr, this message translates to:
  /// **'Kayıtlar'**
  String get settingsData;

  /// No description provided for @dataSummary.
  ///
  /// In tr, this message translates to:
  /// **'{a} tarama, {b} izlenen cihaz'**
  String dataSummary(int a, int b);

  /// No description provided for @dataOldest.
  ///
  /// In tr, this message translates to:
  /// **'En eski kayıt {x}'**
  String dataOldest(String x);

  /// No description provided for @dataReadFailed.
  ///
  /// In tr, this message translates to:
  /// **'Kayıtlar okunamadı: {x}'**
  String dataReadFailed(String x);

  /// No description provided for @dataDeleteOld.
  ///
  /// In tr, this message translates to:
  /// **'90 günden eskileri sil'**
  String get dataDeleteOld;

  /// No description provided for @dataDeletedOld.
  ///
  /// In tr, this message translates to:
  /// **'{n} eski tarama silindi'**
  String dataDeletedOld(int n);

  /// No description provided for @dataDeleteAll.
  ///
  /// In tr, this message translates to:
  /// **'Bütün geçmişi sil'**
  String get dataDeleteAll;

  /// No description provided for @dataDeleteAllTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bütün geçmiş silinsin mi?'**
  String get dataDeleteAllTitle;

  /// No description provided for @dataDeleteAllBody.
  ///
  /// In tr, this message translates to:
  /// **'Taramalar, cihazların IP geçmişi ve verdiğin etiketler silinir. Geri alınamaz.'**
  String get dataDeleteAllBody;

  /// No description provided for @dataDeletedAll.
  ///
  /// In tr, this message translates to:
  /// **'Bütün geçmiş silindi'**
  String get dataDeletedAll;

  /// No description provided for @deleteScan.
  ///
  /// In tr, this message translates to:
  /// **'Bu taramayı sil'**
  String get deleteScan;

  /// No description provided for @settingsAbout.
  ///
  /// In tr, this message translates to:
  /// **'NetTara hakkında'**
  String get settingsAbout;

  /// No description provided for @aboutVersion.
  ///
  /// In tr, this message translates to:
  /// **'Sürüm {x}'**
  String aboutVersion(String x);

  /// No description provided for @aboutEmail.
  ///
  /// In tr, this message translates to:
  /// **'E-posta ile yaz'**
  String get aboutEmail;

  /// No description provided for @aboutWebsite.
  ///
  /// In tr, this message translates to:
  /// **'Web sitesi'**
  String get aboutWebsite;

  /// No description provided for @aboutLicenses.
  ///
  /// In tr, this message translates to:
  /// **'Lisanslar'**
  String get aboutLicenses;

  /// No description provided for @emailCopied.
  ///
  /// In tr, this message translates to:
  /// **'E-posta adresi panoya kopyalandı'**
  String get emailCopied;

  /// No description provided for @browserFailed.
  ///
  /// In tr, this message translates to:
  /// **'Tarayıcı açılamadı, adres kopyalandı: {x}'**
  String browserFailed(String x);

  /// No description provided for @reportTitle.
  ///
  /// In tr, this message translates to:
  /// **'Rapor al'**
  String get reportTitle;

  /// No description provided for @reportCustomer.
  ///
  /// In tr, this message translates to:
  /// **'Müşteri veya yer'**
  String get reportCustomer;

  /// No description provided for @reportCustomerHint.
  ///
  /// In tr, this message translates to:
  /// **'Raporun başlığında görünür'**
  String get reportCustomerHint;

  /// No description provided for @reportTechnician.
  ///
  /// In tr, this message translates to:
  /// **'Hazırlayan'**
  String get reportTechnician;

  /// No description provided for @formatPdf.
  ///
  /// In tr, this message translates to:
  /// **'PDF rapor'**
  String get formatPdf;

  /// No description provided for @formatPdfHint.
  ///
  /// In tr, this message translates to:
  /// **'Müşteriye teslim için, adres paneli ve cihaz listesiyle'**
  String get formatPdfHint;

  /// No description provided for @formatCsv.
  ///
  /// In tr, this message translates to:
  /// **'CSV'**
  String get formatCsv;

  /// No description provided for @formatCsvHint.
  ///
  /// In tr, this message translates to:
  /// **'Excel ve Google Sheets açar'**
  String get formatCsvHint;

  /// No description provided for @formatJson.
  ///
  /// In tr, this message translates to:
  /// **'JSON'**
  String get formatJson;

  /// No description provided for @formatJsonHint.
  ///
  /// In tr, this message translates to:
  /// **'Başka bir sisteme aktarmak için'**
  String get formatJsonHint;

  /// No description provided for @formatText.
  ///
  /// In tr, this message translates to:
  /// **'Metin'**
  String get formatText;

  /// No description provided for @formatTextHint.
  ///
  /// In tr, this message translates to:
  /// **'Mesaja yapıştırılacak düz özet'**
  String get formatTextHint;

  /// No description provided for @reportSaved.
  ///
  /// In tr, this message translates to:
  /// **'Rapor kaydedildi: {x}'**
  String reportSaved(String x);

  /// No description provided for @reportReady.
  ///
  /// In tr, this message translates to:
  /// **'Rapor hazır'**
  String get reportReady;

  /// No description provided for @reportFailed.
  ///
  /// In tr, this message translates to:
  /// **'Rapor alınamadı: {x}'**
  String reportFailed(String x);

  /// No description provided for @reportSubject.
  ///
  /// In tr, this message translates to:
  /// **'NetTara ağ raporu'**
  String get reportSubject;

  /// No description provided for @reportHeading.
  ///
  /// In tr, this message translates to:
  /// **'Ağ raporu'**
  String get reportHeading;

  /// No description provided for @reportDate.
  ///
  /// In tr, this message translates to:
  /// **'Tarih'**
  String get reportDate;

  /// No description provided for @reportNetwork.
  ///
  /// In tr, this message translates to:
  /// **'Ağ'**
  String get reportNetwork;

  /// No description provided for @reportMode.
  ///
  /// In tr, this message translates to:
  /// **'Tarama'**
  String get reportMode;

  /// No description provided for @reportDevices.
  ///
  /// In tr, this message translates to:
  /// **'Cihazlar'**
  String get reportDevices;

  /// No description provided for @reportSurveillance.
  ///
  /// In tr, this message translates to:
  /// **'Kamera, kayıt cihazı ve switch'**
  String get reportSurveillance;

  /// No description provided for @reportOther.
  ///
  /// In tr, this message translates to:
  /// **'Diğer cihazlar'**
  String get reportOther;

  /// No description provided for @reportFindings.
  ///
  /// In tr, this message translates to:
  /// **'Güvenlik bulguları'**
  String get reportFindings;

  /// No description provided for @reportNoFindings.
  ///
  /// In tr, this message translates to:
  /// **'Bakılan portlarda dikkat gerektiren bir servis bulunmadı.'**
  String get reportNoFindings;

  /// No description provided for @reportPortsNotChecked.
  ///
  /// In tr, this message translates to:
  /// **'Bu taramada portlara bakılmadı.'**
  String get reportPortsNotChecked;

  /// No description provided for @reportAddressPanel.
  ///
  /// In tr, this message translates to:
  /// **'Adres paneli {x}'**
  String reportAddressPanel(String x);

  /// No description provided for @reportAddressPanelNote.
  ///
  /// In tr, this message translates to:
  /// **'Dolu kareler yanıt veren adreslerdir. Boş kareler tarama anında yanıt vermedi.'**
  String get reportAddressPanelNote;

  /// No description provided for @reportPage.
  ///
  /// In tr, this message translates to:
  /// **'Sayfa {a} / {b}'**
  String reportPage(int a, int b);

  /// No description provided for @reportFooter.
  ///
  /// In tr, this message translates to:
  /// **'NetTara ile hazırlandı'**
  String get reportFooter;

  /// No description provided for @colStatus.
  ///
  /// In tr, this message translates to:
  /// **'Durum'**
  String get colStatus;

  /// No description provided for @colLabel.
  ///
  /// In tr, this message translates to:
  /// **'Etiket'**
  String get colLabel;

  /// No description provided for @colArp.
  ///
  /// In tr, this message translates to:
  /// **'ARP türü'**
  String get colArp;

  /// No description provided for @colResponseMs.
  ///
  /// In tr, this message translates to:
  /// **'Yanıt süresi (ms)'**
  String get colResponseMs;

  /// No description provided for @colRisk.
  ///
  /// In tr, this message translates to:
  /// **'Risk'**
  String get colRisk;

  /// No description provided for @classIpCamera.
  ///
  /// In tr, this message translates to:
  /// **'IP kamera'**
  String get classIpCamera;

  /// No description provided for @classNvr.
  ///
  /// In tr, this message translates to:
  /// **'Kayıt cihazı'**
  String get classNvr;

  /// No description provided for @classSwitch.
  ///
  /// In tr, this message translates to:
  /// **'Switch'**
  String get classSwitch;

  /// No description provided for @classRouter.
  ///
  /// In tr, this message translates to:
  /// **'Router'**
  String get classRouter;

  /// No description provided for @classAccessPoint.
  ///
  /// In tr, this message translates to:
  /// **'Erişim noktası'**
  String get classAccessPoint;

  /// No description provided for @classPrinter.
  ///
  /// In tr, this message translates to:
  /// **'Yazıcı'**
  String get classPrinter;

  /// No description provided for @classNas.
  ///
  /// In tr, this message translates to:
  /// **'Depolama'**
  String get classNas;

  /// No description provided for @classVoip.
  ///
  /// In tr, this message translates to:
  /// **'IP telefon'**
  String get classVoip;

  /// No description provided for @classComputer.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayar'**
  String get classComputer;

  /// No description provided for @classMobile.
  ///
  /// In tr, this message translates to:
  /// **'Telefon, tablet'**
  String get classMobile;

  /// No description provided for @classMedia.
  ///
  /// In tr, this message translates to:
  /// **'TV, medya'**
  String get classMedia;

  /// No description provided for @classSmartHome.
  ///
  /// In tr, this message translates to:
  /// **'Akıllı ev'**
  String get classSmartHome;

  /// No description provided for @classUps.
  ///
  /// In tr, this message translates to:
  /// **'UPS'**
  String get classUps;

  /// No description provided for @classIndustrial.
  ///
  /// In tr, this message translates to:
  /// **'Endüstriyel'**
  String get classIndustrial;

  /// No description provided for @classVm.
  ///
  /// In tr, this message translates to:
  /// **'Sanal makine'**
  String get classVm;

  /// No description provided for @classUnknown.
  ///
  /// In tr, this message translates to:
  /// **'Tanınmayan'**
  String get classUnknown;

  /// No description provided for @countIpCamera.
  ///
  /// In tr, this message translates to:
  /// **'{n} IP kamera'**
  String countIpCamera(int n);

  /// No description provided for @countNvr.
  ///
  /// In tr, this message translates to:
  /// **'{n} kayıt cihazı'**
  String countNvr(int n);

  /// No description provided for @countSwitch.
  ///
  /// In tr, this message translates to:
  /// **'{n} switch'**
  String countSwitch(int n);

  /// No description provided for @countRouter.
  ///
  /// In tr, this message translates to:
  /// **'{n} router'**
  String countRouter(int n);

  /// No description provided for @countAccessPoint.
  ///
  /// In tr, this message translates to:
  /// **'{n} erişim noktası'**
  String countAccessPoint(int n);

  /// No description provided for @countPrinter.
  ///
  /// In tr, this message translates to:
  /// **'{n} yazıcı'**
  String countPrinter(int n);

  /// No description provided for @countNas.
  ///
  /// In tr, this message translates to:
  /// **'{n} depolama cihazı'**
  String countNas(int n);

  /// No description provided for @countVoip.
  ///
  /// In tr, this message translates to:
  /// **'{n} IP telefon'**
  String countVoip(int n);

  /// No description provided for @countComputer.
  ///
  /// In tr, this message translates to:
  /// **'{n} bilgisayar'**
  String countComputer(int n);

  /// No description provided for @countMobile.
  ///
  /// In tr, this message translates to:
  /// **'{n} telefon veya tablet'**
  String countMobile(int n);

  /// No description provided for @countMedia.
  ///
  /// In tr, this message translates to:
  /// **'{n} TV veya medya cihazı'**
  String countMedia(int n);

  /// No description provided for @countSmartHome.
  ///
  /// In tr, this message translates to:
  /// **'{n} akıllı ev cihazı'**
  String countSmartHome(int n);

  /// No description provided for @countUps.
  ///
  /// In tr, this message translates to:
  /// **'{n} UPS'**
  String countUps(int n);

  /// No description provided for @countIndustrial.
  ///
  /// In tr, this message translates to:
  /// **'{n} endüstriyel cihaz'**
  String countIndustrial(int n);

  /// No description provided for @countVm.
  ///
  /// In tr, this message translates to:
  /// **'{n} sanal makine'**
  String countVm(int n);

  /// No description provided for @countUnknown.
  ///
  /// In tr, this message translates to:
  /// **'{n} tanınmayan cihaz'**
  String countUnknown(int n);

  /// No description provided for @certaintyNone.
  ///
  /// In tr, this message translates to:
  /// **'Belirsiz'**
  String get certaintyNone;

  /// No description provided for @certaintyLow.
  ///
  /// In tr, this message translates to:
  /// **'Olabilir'**
  String get certaintyLow;

  /// No description provided for @certaintyMedium.
  ///
  /// In tr, this message translates to:
  /// **'Muhtemel'**
  String get certaintyMedium;

  /// No description provided for @certaintyHigh.
  ///
  /// In tr, this message translates to:
  /// **'Büyük olasılıkla'**
  String get certaintyHigh;

  /// No description provided for @certaintyConfirmed.
  ///
  /// In tr, this message translates to:
  /// **'Doğrulandı'**
  String get certaintyConfirmed;

  /// No description provided for @riskNone.
  ///
  /// In tr, this message translates to:
  /// **'Risk yok'**
  String get riskNone;

  /// No description provided for @riskLow.
  ///
  /// In tr, this message translates to:
  /// **'Düşük risk'**
  String get riskLow;

  /// No description provided for @riskMedium.
  ///
  /// In tr, this message translates to:
  /// **'Orta risk'**
  String get riskMedium;

  /// No description provided for @riskHigh.
  ///
  /// In tr, this message translates to:
  /// **'Yüksek risk'**
  String get riskHigh;

  /// No description provided for @capOther.
  ///
  /// In tr, this message translates to:
  /// **'Diğer'**
  String get capOther;

  /// No description provided for @capRepeater.
  ///
  /// In tr, this message translates to:
  /// **'Yineleyici'**
  String get capRepeater;

  /// No description provided for @capBridge.
  ///
  /// In tr, this message translates to:
  /// **'Switch'**
  String get capBridge;

  /// No description provided for @capAp.
  ///
  /// In tr, this message translates to:
  /// **'Erişim noktası'**
  String get capAp;

  /// No description provided for @capRouter.
  ///
  /// In tr, this message translates to:
  /// **'Yönlendirici'**
  String get capRouter;

  /// No description provided for @capPhone.
  ///
  /// In tr, this message translates to:
  /// **'Telefon'**
  String get capPhone;

  /// No description provided for @capDocsis.
  ///
  /// In tr, this message translates to:
  /// **'DOCSIS'**
  String get capDocsis;

  /// No description provided for @capStation.
  ///
  /// In tr, this message translates to:
  /// **'Uç cihaz'**
  String get capStation;

  /// No description provided for @capHost.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayar'**
  String get capHost;

  /// No description provided for @port21.
  ///
  /// In tr, this message translates to:
  /// **'Parola şifresiz gider. Mümkünse SFTP kullan.'**
  String get port21;

  /// No description provided for @port22.
  ///
  /// In tr, this message translates to:
  /// **'Şifreli yönetim erişimi. Parola yerine anahtar kullan.'**
  String get port22;

  /// No description provided for @port23.
  ///
  /// In tr, this message translates to:
  /// **'Her şey şifresiz gider. Kapat, yerine SSH kullan.'**
  String get port23;

  /// No description provided for @port80.
  ///
  /// In tr, this message translates to:
  /// **'Web arayüzü şifresiz. Kamera parolası düz metin gidebilir.'**
  String get port80;

  /// No description provided for @port139.
  ///
  /// In tr, this message translates to:
  /// **'Eski dosya paylaşımı, çoğu zaman gerekmez.'**
  String get port139;

  /// No description provided for @port445.
  ///
  /// In tr, this message translates to:
  /// **'Fidye yazılımlarının en çok kullandığı port. Dışarıya kapalı olmalı.'**
  String get port445;

  /// No description provided for @port554.
  ///
  /// In tr, this message translates to:
  /// **'Kamera görüntüsü. Parola kapalıysa herkes izleyebilir.'**
  String get port554;

  /// No description provided for @port1883.
  ///
  /// In tr, this message translates to:
  /// **'Şifresiz IoT mesajları.'**
  String get port1883;

  /// No description provided for @port3389.
  ///
  /// In tr, this message translates to:
  /// **'Uzak masaüstü. Parola denemelerinin başlıca hedefi.'**
  String get port3389;

  /// No description provided for @port8899.
  ///
  /// In tr, this message translates to:
  /// **'Kamera yönetimi. Fabrika parolası çoğu zaman değiştirilmez.'**
  String get port8899;

  /// No description provided for @port9100.
  ///
  /// In tr, this message translates to:
  /// **'Doğrudan yazdırma, parola sormaz.'**
  String get port9100;

  /// No description provided for @camerasTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kameralar'**
  String get camerasTitle;

  /// No description provided for @camerasAllOk.
  ///
  /// In tr, this message translates to:
  /// **'{n} kamera ve kayıt cihazı yerinde'**
  String camerasAllOk(int n);

  /// No description provided for @camerasMissing.
  ///
  /// In tr, this message translates to:
  /// **'{n} kayıp'**
  String camerasMissing(int n);

  /// No description provided for @camerasWrongNetwork.
  ///
  /// In tr, this message translates to:
  /// **'{n} yanlış ağda'**
  String camerasWrongNetwork(int n);

  /// No description provided for @camerasShared.
  ///
  /// In tr, this message translates to:
  /// **'{n} adres çakışması'**
  String camerasShared(int n);

  /// No description provided for @camerasSilent.
  ///
  /// In tr, this message translates to:
  /// **'{n} yanıt vermiyor'**
  String camerasSilent(int n);

  /// No description provided for @cameraGroupMissing.
  ///
  /// In tr, this message translates to:
  /// **'Kayıp'**
  String get cameraGroupMissing;

  /// No description provided for @cameraGroupWrong.
  ///
  /// In tr, this message translates to:
  /// **'Yanlış ağda'**
  String get cameraGroupWrong;

  /// No description provided for @cameraGroupShared.
  ///
  /// In tr, this message translates to:
  /// **'Aynı adresi kullananlar'**
  String get cameraGroupShared;

  /// No description provided for @cameraGroupSilent.
  ///
  /// In tr, this message translates to:
  /// **'Yanıt vermiyor'**
  String get cameraGroupSilent;

  /// No description provided for @cameraGroupMoved.
  ///
  /// In tr, this message translates to:
  /// **'Adresi değişti'**
  String get cameraGroupMoved;

  /// No description provided for @cameraGroupOk.
  ///
  /// In tr, this message translates to:
  /// **'Yerinde'**
  String get cameraGroupOk;

  /// No description provided for @cameraMissingHint.
  ///
  /// In tr, this message translates to:
  /// **'En son {date} tarihinde bu adresteydi. Elektriğine, kablosuna ve takılı olduğu switch portuna bak.'**
  String cameraMissingHint(String date);

  /// No description provided for @cameraWrongHint.
  ///
  /// In tr, this message translates to:
  /// **'Kabloda duruyor ama adresi bu ağa ait değil, kayıt cihazı ona bağlanamayabilir. Web sayfasına girmek için bilgisayarına geçici olarak {address} adresini ver.'**
  String cameraWrongHint(String address);

  /// No description provided for @cameraSharedHint.
  ///
  /// In tr, this message translates to:
  /// **'{address} adresini birden çok cihaz kullanıyor: {names}. Birlikte çalışamazlar. Birini takılı bırakıp diğerlerini sök, adresini değiştir, sonra sıradakini tak.'**
  String cameraSharedHint(String address, String names);

  /// No description provided for @cameraSilentHint.
  ///
  /// In tr, this message translates to:
  /// **'Ağda izi var ama hiçbir soruya yanıt vermedi. Yeni sökülmüş ya da kilitlenmiş olabilir; elektriğini kesip ver ve yeniden tara.'**
  String get cameraSilentHint;

  /// No description provided for @cameraMovedHint.
  ///
  /// In tr, this message translates to:
  /// **'Önceki adresi {address}. Kayıt cihazında eski adres yazıyorsa görüntü gelmez.'**
  String cameraMovedHint(String address);

  /// No description provided for @cameraRemove.
  ///
  /// In tr, this message translates to:
  /// **'Listeden çıkar'**
  String get cameraRemove;

  /// No description provided for @cameraRemoved.
  ///
  /// In tr, this message translates to:
  /// **'{name} artık kayıp sayılmıyor'**
  String cameraRemoved(String name);

  /// No description provided for @undo.
  ///
  /// In tr, this message translates to:
  /// **'Geri al'**
  String get undo;

  /// No description provided for @camerasNone.
  ///
  /// In tr, this message translates to:
  /// **'Bu taramada kamera çıkmadı'**
  String get camerasNone;

  /// No description provided for @camerasNoScan.
  ///
  /// In tr, this message translates to:
  /// **'Kameraları görmek için önce ağı tara'**
  String get camerasNoScan;

  /// No description provided for @camerasFirstScan.
  ///
  /// In tr, this message translates to:
  /// **'Bu ağın ilk kaydı. Bundan sonraki taramalarda kaybolan kamera burada son görüldüğü adres ve tarihle yazar.'**
  String get camerasFirstScan;

  /// No description provided for @camerasTipsTitle.
  ///
  /// In tr, this message translates to:
  /// **'Aradığın kamera hiç çıkmıyorsa'**
  String get camerasTipsTitle;

  /// No description provided for @camerasTipPower.
  ///
  /// In tr, this message translates to:
  /// **'Işığına ve switch\'teki portun ışığına bak. Elektriği ya da kablosu olmayan kamerayı hiçbir program bulamaz.'**
  String get camerasTipPower;

  /// No description provided for @camerasTipSameSwitch.
  ///
  /// In tr, this message translates to:
  /// **'Kamerayla aynı switch\'e bağlan. Misafir Wi-Fi\'ı ve ayrı VLAN kameraları gizler.'**
  String get camerasTipSameSwitch;

  /// No description provided for @camerasTipDirect.
  ///
  /// In tr, this message translates to:
  /// **'Kamerayı tek başına, kabloyla bilgisayara bağla ve yeniden tara. PoE kameraya ayrıca elektrik vermen gerekir.'**
  String get camerasTipDirect;

  /// No description provided for @changeAddress.
  ///
  /// In tr, this message translates to:
  /// **'Adresini değiştir'**
  String get changeAddress;

  /// No description provided for @changeAddressTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kameranın adresi'**
  String get changeAddressTitle;

  /// No description provided for @changeAddressNow.
  ///
  /// In tr, this message translates to:
  /// **'Şimdiki adresi {address}'**
  String changeAddressNow(String address);

  /// No description provided for @changeAddressNew.
  ///
  /// In tr, this message translates to:
  /// **'Yeni adres'**
  String get changeAddressNew;

  /// No description provided for @changeAddressNewHint.
  ///
  /// In tr, this message translates to:
  /// **'Boş bir adres önerildi. Modemin kendiliğinden dağıttığı aralıkta olmasın.'**
  String get changeAddressNewHint;

  /// No description provided for @changeAddressGateway.
  ///
  /// In tr, this message translates to:
  /// **'Ağ geçidi (modem)'**
  String get changeAddressGateway;

  /// No description provided for @changeAddressMask.
  ///
  /// In tr, this message translates to:
  /// **'Ağ maskesi {mask}'**
  String changeAddressMask(String mask);

  /// No description provided for @changeAddressLogin.
  ///
  /// In tr, this message translates to:
  /// **'Kameraya giriş'**
  String get changeAddressLogin;

  /// No description provided for @changeAddressUser.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı adı'**
  String get changeAddressUser;

  /// No description provided for @cameraCodeLabel.
  ///
  /// In tr, this message translates to:
  /// **'Şifre'**
  String get cameraCodeLabel;

  /// No description provided for @cameraCodeHint.
  ///
  /// In tr, this message translates to:
  /// **'Saklanmaz, yalnız bu iş için kameraya gönderilir. Kameralar birkaç yanlış denemede kilitlenir, dikkatli yaz.'**
  String get cameraCodeHint;

  /// No description provided for @show.
  ///
  /// In tr, this message translates to:
  /// **'Göster'**
  String get show;

  /// No description provided for @hide.
  ///
  /// In tr, this message translates to:
  /// **'Gizle'**
  String get hide;

  /// No description provided for @changeAddressBorrow.
  ///
  /// In tr, this message translates to:
  /// **'Kamera başka bir ağın adresinde. Windows bir kez yönetici izni soracak: bilgisayarına geçici olarak {address} adresi verilir, iş bitince geri alınır.'**
  String changeAddressBorrow(String address);

  /// No description provided for @changeAddressNoRoute.
  ///
  /// In tr, this message translates to:
  /// **'Kamera başka bir ağın adresinde, buradan ona ulaşılamıyor. Bunu NetTara\'nın Windows sürümüyle yap ya da bu cihaza ağ ayarlarından {address} adresini verip yeniden dene.'**
  String changeAddressNoRoute(String address);

  /// No description provided for @changeAddressAskTitle.
  ///
  /// In tr, this message translates to:
  /// **'{from} yerine {to} yazılsın mı?'**
  String changeAddressAskTitle(String from, String to);

  /// No description provided for @changeAddressAskBody.
  ///
  /// In tr, this message translates to:
  /// **'Kameranın görüntüsü kısa süre kesilir. Kayıt cihazına da yeni adresi yazman gerekir.'**
  String get changeAddressAskBody;

  /// No description provided for @changeAddressGo.
  ///
  /// In tr, this message translates to:
  /// **'Değiştir'**
  String get changeAddressGo;

  /// No description provided for @stepChecking.
  ///
  /// In tr, this message translates to:
  /// **'Yeni adres boş mu, bakılıyor'**
  String get stepChecking;

  /// No description provided for @stepBorrowing.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayara geçici adres veriliyor'**
  String get stepBorrowing;

  /// No description provided for @stepSigningIn.
  ///
  /// In tr, this message translates to:
  /// **'Kameraya giriliyor'**
  String get stepSigningIn;

  /// No description provided for @stepWriting.
  ///
  /// In tr, this message translates to:
  /// **'Yeni adres yazılıyor'**
  String get stepWriting;

  /// No description provided for @stepFinding.
  ///
  /// In tr, this message translates to:
  /// **'Kamera yeni adresinde aranıyor, bir iki dakika sürebilir'**
  String get stepFinding;

  /// No description provided for @changeAddressDone.
  ///
  /// In tr, this message translates to:
  /// **'Kamera artık {address} adresinde'**
  String changeAddressDone(String address);

  /// No description provided for @changeAddressDoneHint.
  ///
  /// In tr, this message translates to:
  /// **'Kayıt cihazına da bu adresi yaz, yoksa görüntü gelmez.'**
  String get changeAddressDoneHint;

  /// No description provided for @changeAddressUnseen.
  ///
  /// In tr, this message translates to:
  /// **'Adres yazıldı ama kamera henüz görünmedi'**
  String get changeAddressUnseen;

  /// No description provided for @changeAddressUnseenHint.
  ///
  /// In tr, this message translates to:
  /// **'Kamera yeniden başlıyor olabilir. Bir iki dakika sonra yeniden tara; {address} adresinde çıkmalı.'**
  String changeAddressUnseenHint(String address);

  /// No description provided for @problemInvalid.
  ///
  /// In tr, this message translates to:
  /// **'Bu ağda kullanılabilecek bir adres yaz, örneğin {address}'**
  String problemInvalid(String address);

  /// No description provided for @problemGateway.
  ///
  /// In tr, this message translates to:
  /// **'Ağ geçidi yeni adresle aynı ağda olmalı'**
  String get problemGateway;

  /// No description provided for @problemSame.
  ///
  /// In tr, this message translates to:
  /// **'Kamera zaten bu adreste'**
  String get problemSame;

  /// No description provided for @problemTaken.
  ///
  /// In tr, this message translates to:
  /// **'Son taramada bu adreste başka bir cihaz vardı'**
  String get problemTaken;

  /// No description provided for @cameraErrorUnreachable.
  ///
  /// In tr, this message translates to:
  /// **'Kameraya bağlanılamadı. Elektriğine ve kablosuna bak, sonra yeniden dene. Hiçbir şey değişmedi.'**
  String get cameraErrorUnreachable;

  /// No description provided for @cameraErrorPassword.
  ///
  /// In tr, this message translates to:
  /// **'Kamera kullanıcı adını ya da şifreyi kabul etmedi. Hiçbir şey değişmedi. Birkaç yanlış denemede kamera bir süre kilitlenir.'**
  String get cameraErrorPassword;

  /// No description provided for @cameraErrorForbidden.
  ///
  /// In tr, this message translates to:
  /// **'Bu kullanıcının ayar değiştirme yetkisi yok. Yönetici hesabıyla gir.'**
  String get cameraErrorForbidden;

  /// No description provided for @cameraErrorUnsupported.
  ///
  /// In tr, this message translates to:
  /// **'Bu kameranın adresi NetTara\'dan değiştirilemiyor. Web sayfasından ya da üreticisinin programından değiştir. Şifresi hiç konmamış yeni bir kamera da böyle görünür.'**
  String get cameraErrorUnsupported;

  /// No description provided for @cameraErrorRejected.
  ///
  /// In tr, this message translates to:
  /// **'Kamera yeni adresi kabul etmedi ({detail}).'**
  String cameraErrorRejected(String detail);

  /// No description provided for @cameraErrorOther.
  ///
  /// In tr, this message translates to:
  /// **'Bu adreste başka bir cihaz yanıt verdi, hiçbir şey değiştirilmedi. Aynı adresteki diğer cihazı söküp yeniden dene.'**
  String get cameraErrorOther;

  /// No description provided for @cameraErrorTaken.
  ///
  /// In tr, this message translates to:
  /// **'{address} adresini başka bir cihaz kullanıyor. Başka bir adres seç.'**
  String cameraErrorTaken(String address);

  /// No description provided for @cameraErrorPermission.
  ///
  /// In tr, this message translates to:
  /// **'Yönetici izni verilmedi, hiçbir şey değişmedi.'**
  String get cameraErrorPermission;

  /// No description provided for @cameraErrorTemporary.
  ///
  /// In tr, this message translates to:
  /// **'Bilgisayara geçici adres verilemedi, hiçbir şey değişmedi. O adresi başka bir cihaz kullanıyor olabilir.'**
  String get cameraErrorTemporary;

  /// No description provided for @changeAddressShared.
  ///
  /// In tr, this message translates to:
  /// **'Bu adreste birden çok cihaz var, hangisine yazılacağı bilinemez. Birini takılı bırakıp diğerlerini sök, yeniden tara.'**
  String get changeAddressShared;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
