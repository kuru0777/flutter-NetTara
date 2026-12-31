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
   yaz. İkisi farklıysa test uyarır. `docs/surum-notu.md`'yi bu sürüme göre
   güncelle.
3. GitHub'da **Releases > Draft a new release** aç, etiket kutusuna `v2.0.0`
   yazıp **Create new tag** de, hedef `main` kalsın ve yayınla. Telefondan da
   olur. Deneme sürümünde etiket `v2.0.0-beta.1` gibi yazılır ve
   **Set as a pre-release** işaretlenir.
4. **Sürüm** iş akışı APK'ları ve Windows zip'ini o sürüme ekler. Açıklamayı
   boş bıraktıysan `docs/surum-notu.md`'yi yazar.
5. APK adında `-deneme` yazıyorsa sırlar eksiktir: her derleme ayrı bir geçici
   anahtarla imzalanır, üstüne güncelleme kurulmaz. Asıl sürüm olarak dağıtma.

Bilgisayardan `git push origin v2.0.0` ile yalnız etiket gönderirsen dosyalar
taslak bir sürüme eklenir, yayınlamak yine sende kalır.
