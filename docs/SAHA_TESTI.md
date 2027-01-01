# Sahada deneme listesi

Gerçek bir kamera ve switch ile, bir mağazada 20-30 dakikada yapılır. Yalnız
kendi ağında ya da izin aldığın ağda dene. Bir adım tutmazsa ekran görüntüsünü
ve ne beklediğini not et.

**Yanında olsun:** Android telefon, Windows bilgisayar, bir ağ kablosu, IP'sini
ve markasını bildiğin bir kamera, mümkünse yönetilebilir bir switch.

## Telefon

1. [ ] **Kur:** APK'yı aç, NetTara kurulsun. Simge ana ekranda düzgün görünsün.
2. [ ] **Tara:** Mağazanın Wi-Fi'ına bağlan, **Basit** seçiliyken **Ağı tara**
   de. Modem ve bildiğin kamera listede olmalı.
3. [ ] **Kamera:** Listede kamerayı aç. Türü "Kamera", nedenlerde ONVIF ya da
   554 portu yazmalı. Model adı görünüyorsa doğru mu bak.
4. [ ] **Boş adres:** Ana ekranda **Boş adresler** satırına dokun, boş aralıktan bir
   adres seç, başka bir uygulamadan o adrese ping at. Yanıt gelmemeli. (Kapalı bir cihaz da yanıt
   vermez; adres DHCP aralığındaysa modemden de bak.)
5. [ ] **Merdiven denemesi:** Ekranı güneşte ve tek elle kullan. Başlık ve
   adresler kol mesafesinden okunmalı, haritada cihaza dokunmak kolay olmalı.
6. [ ] **Durdur:** **Ekstrem** ile tara, ortasında **Durdur** de. Birkaç
   saniyede durmalı, bulunanlar ekranda kalmalı.
7. [ ] **Rapor:** PDF al, WhatsApp ya da e-posta ile kendine gönder. Türkçe
   harfler düzgün olmalı.

## Windows

8. [ ] **Aç:** Zip'i klasöre aç, `NetTara.exe`'yi çalıştır. Windows "bilinmeyen
   yayıncı" diye uyarabilir; program imzalı olmadığı için bu beklenir.
9. [ ] **Kabloyla tara:** Bilgisayarı switch'e tak ve tara. Cihazlarda MAC
   adresi ve üretici de görünmeli.
10. [ ] **Çıkar ve tak:** Kameranın kablosunu çek, yeniden tara: **Kameralar**
    satırı "1 kayıp" demeli, içinde son görüldüğü adres ve saat yazmalı.
    Tak, bir dakika bekle, yeniden tara: geri gelmeli.
11. [ ] **Düzenli tarama:** Ayarlar'dan en kısa aralığı seç, uygulamayı açık
    bırak. Kendi kendine tarayıp değişeni ana ekranda göstermeli.
12. [ ] **Switch portu:** Npcap kuruluysa Ayarlar'dan LLDP/CDP'yi aç,
    yeniden tara ve **Harita > Bağlantılar**'a bak. Çıkan port, kablonun takılı olduğu portla aynı olmalı. (Switch'te LLDP ya da CDP
    açık olmalı.)
13. [ ] **SNMP:** Ağın sahibi izin verdiyse Ayarlar'dan aç, switch'i tara. Model
    adı görünmeli. İş bitince kapat.
14. [ ] **Not ve fotoğraf:** Kameraya ad ver, fotoğraf ekle, uygulamayı kapatıp
    aç. İkisi de yerinde olmalı.

15. [ ] **Adres değiştir:** Çalışan sistemde değil, yedek bir kamerada yap. Aynı
    ağdaki kamerayı aç, **Adresini değiştir** de, önerilen adresi yaz. NetTara
    kamerayı yeni adresinde bulmalı; kameranın web sayfası orada açılmalı.
16. [ ] **Yanlış ağdaki kamera:** Kamerayı fabrika ayarına al ve şifresini koy
    (Dahua 192.168.1.108, Hikvision 192.168.1.64). Tara, **Kameralar**'dan
    adresini değiştir, yönetici iznini ver. Bitince bilgisayarın ağ ayarında
    geçici adres kalmamalı, internet çalışmaya devam etmeli.

## Sonucu yazarken

Kameranın ve switch'in **markası ile modeli**, telefonun modeli ve Android
sürümü yeter. Depo herkese açık: mağaza adını, gerçek IP ve MAC adreslerini
issue'ya ya da ekran görüntüsüne koyma.
