# Sürüm çıkarma

## İmza anahtarı (bir kez)

Android, uygulamayı imzasından tanır. Anahtarı **sen** oluşturur ve saklarsın;
kaybedersen kurulu uygulamalar bir daha güncellenemez. Depoya asla koyma
(`.gitignore` bunu zaten engeller).

```bash
keytool -genkey -v -keystore release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias nettara
```

`release.jks` dosyasını ve parolasını parola yöneticine ve ayrı bir yere yedekle.

### Kendi bilgisayarında derlemek için

`release.jks`'i `android/` klasörüne koy, yanına `android/key.properties` yaz:

```properties
storeFile=release.jks
storePassword=...
keyAlias=nettara
keyPassword=...
```

Dosya yoksa derleme yine çalışır ama APK hata ayıklama anahtarıyla imzalanır:
denemek için uygundur, dağıtmak için değil.

### GitHub'ın derlemesi için

Depoda **Settings > Secrets and variables > Actions** altına dört sır ekle:

| Ad | Değer |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | `base64 -w0 release.jks` çıktısı |
| `ANDROID_STORE_PASSWORD` | anahtar deposunun parolası |
| `ANDROID_KEY_ALIAS` | `nettara` |
| `ANDROID_KEY_PASSWORD` | anahtarın parolası |

Android derlemesi JDK 21 ister (17 ile lint aşaması çöküyor).

## Her sürümde

1. [Saha listesini](SAHA_TESTI.md) geç.
2. `pubspec.yaml` içindeki sürümü ve `kAppVersion`'ı yükselt, `CHANGELOG.md`'ye
   yaz. İkisi farklıysa test uyarır.
3. Etiketi gönder: `git tag v2.0.0 && git push origin v2.0.0`
4. **Sürüm taslağı** iş akışı APK'ları ve Windows zip'ini taslak bir sürüme
   ekler. Dosya adında `-imzasiz` yazıyorsa sırlar eksiktir; o dosyayı dağıtma.
5. Taslağı GitHub'da gözden geçir ve kendin yayınla.
