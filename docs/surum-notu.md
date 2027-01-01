**Bu bir deneme sürümüdür.** Gerçek kamera ve switch ile denenmesi sürüyor.

NetTara, IP kamera ve switch kuranlar için ağ tarayıcı: ağda ne var, hangi adres boş, gösterir.

- **Android:** adında `arm64` geçen APK'yı indir. Çok eski telefonlarda `armeabi` olanı kur. APK geçici bir anahtarla imzalı; sonraki sürümü kurmadan önce bunu kaldırman gerekir.
- **Windows:** zip'i bir klasöre aç, `NetTara.exe`'yi çalıştır. Program imzalı olmadığı için Windows uyarı gösterir.

Bu sürümde: **kaybolan kameralar**. Yeni Kameralar ekranı hangisinin kayıp, hangisinin yanlış ağda, hangisinin başka bir cihazla aynı adreste olduğunu, en son ne zaman görüldüğünü ve ne yapılacağını yazar. Hikvision ve Dahua kameralar üreticilerinin kendi aramasıyla da bulunur; ONVIF'i kapalı ya da fabrika adresinde kalmış olanlar da çıkar.

**Kameranın adresi artık NetTara'dan değişiyor** (Hikvision, Dahua, ONVIF). Kameranın şifresini bilmen gerekir; şifre saklanmaz. Kamera başka bir ağın adresindeyse bunu Windows sürümüyle yap, bir kez yönetici izni sorar. Gerçek kamerada henüz denenmedi: önce yedek bir kamerada dene.

2.0 ile gelenler: canlı ağ haritası, boş adres paneli, PDF rapor, İngilizce, düzenli tarama.

Kişilere ve 10'dan az çalışanı olan işletmelere ücretsiz, daha büyük kuruluşlara ücretli: [lisans](https://github.com/kuru0777/flutter-NetTara/blob/main/LICENSE). Yalnız kendi ağını ya da izin aldığın ağı tara.

---

**This is a test release.** New: a Cameras screen that shows which cameras are missing, on the wrong network or sharing an address, searches that find Hikvision and Dahua cameras with ONVIF turned off, and changing the IP address of a camera from NetTara (not yet tried on a real camera, so try it on a spare one first). On Android, install the `arm64` APK; uninstall it before installing a later version. On Windows, unzip and run `NetTara.exe`. Free for individuals and businesses with fewer than 10 employees.
