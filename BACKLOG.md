# NetTara: yapılmayanlar

Bilerek dışarıda bırakılan ve gerçek cihazla doğrulanmayı bekleyen işler.
Yapılanlar CHANGELOG.md içindedir.

## Doğrulanmayı bekleyenler

Kod yazıldı ve testli, ama gerçek cihazla denenmedi. Adımlar
[docs/SAHA_TESTI.md](docs/SAHA_TESTI.md) içinde.

| Ne | Neden önemli |
|---|---|
| ONVIF, gerçek kamerayla | Kamera tanımanın en güvenilir kaynağı |
| SNMP, gerçek switch'le | Switch modelini veren tek yol |
| LLDP/CDP, Windows'ta Npcap ile | Harita'daki switch portu buna bağlı |
| Android'de tarama ve rapor paylaşma | Hedef cihaz telefon |
| mDNS, gerçek yazıcı ve Chromecast ile | Yanlış tür göstermesin |

## Sonraki sürüm için adaylar

| İş | Neden bu sürümde yok |
|---|---|
| Android 17 (API 37) hedefi | `ACCESS_LOCAL_NETWORK` izni için sorma ve reddedilme akışı ister. Play Store zorunlu tutunca yapılmalı. |
| Uygulama kapalıyken tarama ve bildirim | Android arka planda ağ taramayı sıkı sınırlar, bilgisayarda ayrı bir servis ister. Açıkken düzenli tarama var. |
| Uygulama içinden fotoğraf çekme | Kamera izni ve yeni paket ister. Galeriden seçme var. |
| Windows kurulum programı ve kod imzası | İmza sertifikası ücretli. Zip yeterli. |
| Play Store | Geliştirici hesabı ve yayın anahtarı gerekir. |
| iOS | Apple geliştirici hesabı ve Mac gerekir, denenmedi. |

## Yapılmayacaklar

- **Varsayılan parola denemek.** İzinsiz bir cihazda parola denemek suç
  olabilir ve kamerayı kilitleyebilir.
- **Zafiyet taraması.** NetTara keşif ve kayıt aracıdır; açık portu ve riskli
  servisi göstermekle yetinir.
- **Web sürümü.** Tarayıcı ham ağ soketi açamaz.
