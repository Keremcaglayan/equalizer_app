# SPEC.md - Proje Spesifikasyonu

* **Ad Soyad:** Kerem Çağlayan
* **Öğrenci No:** 25380101042
* **Uygulamanın Adı:** Ses Cihazları İçin Ekolayzer Uygulaması
* **Sürüm:** 1.2
* **Tarih:** 06.12.2026

---

## 1. Uygulamanın Özeti

Bu uygulama, Android cihazlarda arka planda çalan tüm sistem seslerini gerçek zamanlı olarak işleyip özelleştirmeyi sağlayan bir grafik ekolayzer ve ses kontrol aracıdır. Müzik dinleyicileri, mobil oyuncular ve farklı ses çıkış cihazları (kulaklık, Bluetooth hoparlör, araç ses sistemi) kullanan kişiler tarafından kullanılır. Farklı medya uygulamaları ve donanımlar arasında geçiş yaparken her seferinde yeniden ses ayarı yapma zahmetini ortadan kaldırarak tek dokunuşla veya otomatik olarak ideal ses profiline geçilmesini sağlar.

## 2. Kapsam

### 2.1 Zorunlu Özellikler

1. **10 Bantlı Grafik Ekolayzer:** 32 Hz'den 16 kHz'e kadar temel frekans aralıklarını hassas biçimde ayarlayarak sistem sesinin karakterini anında şekillendirir.
2. **Hazır Müzik ve Oyun Profilleri:** Rock, Pop, Caz, Klasik, Bass Boost ve FPS oyunları için önceden kalibre edilmiş, tek dokunuşla aktifleşen ses modları sunar.
3. **Cihaz Bazlı Otomatik Profil:** Kulaklık, Bluetooth hoparlör veya araç ses sistemi için ayrı ayarlar kaydedip ilgili cihaz bağlandığında o profile otomatik geçiş yapılmasını sağlar.
4. **Bas Güçlendirme ve Sanallaştırıcı (Virtualizer):** Düşük frekansları bozulma olmadan derinleştirirken ses sahnesini genişleterek daha çevresel bir dinleme deneyimi oluşturur.
5. **Ön Yükseltici (Preamp) ve Kanal Dengesi:** Ses patlamalarını (clipping) önlemek için genel kazancı kontrol eder ve sağ-sol kanal dengesini kulak hassasiyetine göre ayarlamaya olanak tanır.
6. **Profil İçe ve Dışa Aktarma:** Oluşturulan özel ekolayzer ayarlarını küçük bir dosya veya metin kodu olarak kaydedip farklı cihazlara aktarmayı ya da başkalarıyla paylaşmayı sağlar.

### 2.2 Vakit Kalırsa

* Enstrüman nota ayarları
* Hoparlör ve benzeri donanımlara özel ses ayarları
* Mikrofon ses ayarları

### 2.3 Kapsam Dışı

* **Ödeme Duvarı ve Sosyal Özellikler Yok:** Uygulama içi satın alma, abonelik ekranı, topluluk profil paylaşım akışı veya kullanıcı puanlama sistemi oluşturulmayacak.
* **İleri Seviye Stüdyo (DSP) Efektleri Yok:** Parametrik ekolayzer, kompresör, yankı (reverb), gürültü engelleme veya ses kayıt modülleri kesinlikle eklenmeyecek.
* **Dahili Müzik Çalar veya API Entegrasyonu Yok:** Uygulama kendi içinde şarkı oynatan, dosya tarayan veya Spotify/YouTube gibi servislere bağlanan bir medya oynatıcı olmayacak; yalnızca mevcut sistem sesini işleyecek.
* **Kullanıcı Hesabı ve Bulut Senkronizasyonu Yok:** Kayıt olma, giriş ekranı veya profilleri sunucuda saklama özelliği eklenmeyecek; tüm ayarlar yalnızca cihazda yerel olarak tutulacak.

## 3. Ekranlar ve Akış

| Ekran | Üzerinde Ne Var? | Buradan Nereye Gidilir? |
| :--- | :--- | :--- |
| **Ana Ekolayzer** | Bağlı ses çıkışı göstergesi, canlı 10 bant frekans eğrisi grafiği, 10 bantlı frekans kaydırıcıları (32 Hz–16 kHz, çift dokunmayla sıfırlama), genel aç/kapa anahtarı (soğuk açılışta kapalı; aktif ön plan servisi varsa açık kalır), Bas Güçlendirme, Sanallaştırıcı, Preamp, sağ-sol kanal dengesi, aktif profil başlığı, "Sıfırla" ve "Kaydet" (değiştirilmemiş hazır profilde pasif) butonları. | Alt menüden veya bağlı cihaz göstergesinden **Cihazlar ve Ayarlar** ekranına, alt menüden **Profiller** ekranına; "Kaydet" butonuna basıldığında mevcut 10 bant verisi gönderilerek **Profil Detay / Düzenleme** ekranına gidilir. |
| **Profiller** | Hazır müzik/oyun modları (Rock, Pop, FPS vb.), kullanıcının oluşturduğu özel profillerin listesi ve dışarıdan ayar yüklemek için "İçe Aktar" butonu. | Bir profile dokunulduğunda seçilen profilin frekans verileri gönderilerek **Ana Ekolayzer** ekranına dönülür; düzenle ikonuna basıldığında seçilen `profilId` verisiyle **Profil Detay / Düzenleme** ekranına gidilir. |
| **Profil Detay / Düzenleme** *(Veri Alan Ekran)* | Önceki ekrandan gönderilen profilin adı, 10 bantlı frekans değerlerinin özeti, profil adını değiştirme alanı, "Sil" butonu ve "Dışa Aktar" (dosya/kod paylaşımı) butonu. | Kaydetme veya silme işlemi sonrası **Profiller** ekranına; "Şimdi Uygula" butonuna basıldığında güncel ayarlarla **Ana Ekolayzer** ekranına dönülür. |
| **Cihazlar ve Ayarlar** | Bağlı/kayıtlı ses cihazları listesi (kulaklık, Bluetooth hoparlör vb.), her cihaz için otomatik açılacak profil seçicisi ve arka planda kesintisiz çalışma anahtarı. | Alt menü üzerinden **Ana Ekolayzer** veya **Profiller** ekranına geçilir. |

**Akış:** Ana Ekolayzer → Profiller → Ana Ekolayzer; Ana Ekolayzer / Profiller → Profil Detay / Düzenleme (veri aktarımı ile) → Profiller / Ana Ekolayzer; Ana Ekolayzer ↔ Cihazlar ve Ayarlar

## 4. Kullanıcı Senaryoları

1. Kullanıcı **Ana Ekolayzer** ekranında 10 bantlı frekans kaydırıcılarını ve bas güçlendirme seviyesini değiştirir; sonuçta arka planda çalan sistem sesinin karakteri gerçek zamanlı olarak güncellenir.
2. Kullanıcı **Ana Ekolayzer** ekranında "Kaydet" butonuna basar; sonuçta mevcut 10 bant verisi **Profil Detay / Düzenleme** ekranına gönderilir ve kullanıcı bu ayarları yeni bir özel profil olarak cihaza kaydeder.
3. Kullanıcı **Profiller** ekranından hazır "FPS Oyun" veya kendi oluşturduğu bir profili seçer; sonuçta seçilen profilin frekans değerleri **Ana Ekolayzer** ekranına aktarılır ve tüm kaydırıcılar otomatik olarak yeni konumlarına yerleşir.
4. Kullanıcı **Profiller** ekranında bir profilin düzenle ikonuna dokunur; sonuçta ilgili profilin verileri **Profil Detay / Düzenleme** ekranında açılır ve kullanıcı profilin adını güncelleyebilir veya profili kalıcı olarak silebilir.
5. Kullanıcı **Profil Detay / Düzenleme** ekranında "Dışa Aktar" butonuna basar; sonuçta aktif profilin ayarları paylaşılabilir bir dosya veya metin kodu olarak oluşturulur.
6. Kullanıcı **Profiller** ekranında "İçe Aktar" butonuna basıp geçerli bir profil kodu veya dosyası yükler; sonuçta yeni profil listeye eklenir ve hemen kullanıma hazır hale gelir.
7. Kullanıcı **Cihazlar ve Ayarlar** ekranında Bluetooth kulaklığına özel bir profil atar; sonuçta kulaklık telefona her bağlandığında uygulama otomatik olarak o profili aktif eder.
8. Kullanıcı **Ana Ekolayzer** ekranında genel anahtarı açık bırakıp uygulamayı arka plana alır veya ekranı kapatır; sonuçta Spotify, YouTube gibi diğer uygulamalardan gelen sesler seçili ekolayzer ayarlarıyla kesintisiz çalmaya devam eder.

## 5. Veri

| Bilgi | Alanları |
| :--- | :--- |
| **Ekolayzer Profili (`Profile`)** | `id`, `name`, `isPreset`, `bands` (32 Hz–16 kHz arası 10 adet dB kazanç değeri), `bassBoost`, `virtualizer`, `preamp`, `balance`, `createdAt` |
| **Cihaz Eşleşmesi (`DeviceRule`)** | `deviceId`, `deviceName`, `assignedProfileId`, `autoSwitch` |
| **Uygulama Durumu (`AppState`)** | `isEqEnabled`, `activeProfileId`, `keepAliveInBackground`, `lastActiveDeviceId` |

**Veri Nerede Durur?** Cihazda kalıcı; çünkü kullanıcının oluşturduğu özel ekolayzer profillerinin ve kulaklık/hoparlör cihaz eşleşmelerinin uygulama kapatıldığında veya telefon yeniden başlatıldığında silinmemesi ve internet bağlantısı olmadan yerel olarak çalışabilmesi için veriler cihazın yerel depolama alanında kalıcı olarak saklanır.

## 6. Kısıtlar ve Kurallar

* **Platform ve Hedef Ortam:** Uygulama Flutter ile yazılacak; hem Android emülatörde hem de fiziksel Android cihazlarda sorunsuz çalışacak.
* **Kullanılacak Ek Paketler:**
  * `shared_preferences` (veya `sqflite`): Özel ekolayzer profillerini, cihaz eşleşmelerini ve aktif durum bilgilerini cihazda kalıcı olarak saklamak için.
  * `flutter_blue_plus` (veya Android `MethodChannel` üzerinden yerel Bluetooth/AudioManager bağlantısı): Bağlı kulaklık veya hoparlörleri algılayıp otomatik profil geçişini tetiklemek ve Android yerel `DynamicsProcessing` (Android 9+, yalnızca 10 bant `preEq` ve kanal bazlı `inputGain`), yedek olarak `Equalizer`, ayrıca `BassBoost` / `Virtualizer` ses efektleri API'lerine erişmek için.
  * `file_picker` ve `share_plus`: Oluşturulan ekolayzer profillerini dosya veya metin kodu olarak dışa ve içe aktarmak için.
* **Değişken ve Sınıf Adlarının Dili:** İngilizce (`Profile`, `DeviceRule`, `AppState`, `bassBoost` vb.); arayüz metinleri ise Türkçe olacak.
* **Kapsam Sınırı:** Bu belgede yazmayan hiçbir ek özellik, ekran veya menü kesinlikle eklenmeyecek.
* **Kullanıcı Hesabı ve Bulut Senkronizasyonu Yok:** Kayıt olma, giriş ekranı veya profilleri sunucuda saklama özelliği eklenmeyecek; tüm ayarlar yalnızca cihazda yerel olarak tutulacak.
* **Dahili Müzik Çalar veya API Entegrasyonu Yok:** Uygulama kendi içinde şarkı oynatan, dosya tarayan veya Spotify/YouTube gibi servislere bağlanan bir medya oynatıcı olmayacak; yalnızca mevcut sistem sesini işleyecek.
* **İleri Seviye Stüdyo (DSP) Efektleri Yok:** Parametrik ekolayzer, kompresör, yankı (reverb), gürültü engelleme veya ses kayıt modülleri kesinlikle eklenmeyecek.
* **Ödeme Duvarı ve Sosyal Özellikler Yok:** Uygulama içi satın alma, abonelik ekranı, topluluk profil paylaşım akışı veya kullanıcı puanlama sistemi oluşturulmayacak.

## 7. Kabul Ölçüleri

| No | Özellik | Adım | Beklenen Sonuç |
| :--- | :--- | :--- | :--- |
| **K1** | 10 Bantlı Grafik Ekolayzer | Arka planda ses çalarken **Ana Ekolayzer** ekranında genel anahtarı aç, `60 Hz` ve `16 kHz` kaydırıcılarını en üst seviyeye sürükle; ardından uygulamayı kapatıp tekrar aç. | Sistem sesinde bas ve tiz frekanslarının anında yükseldiği duyulur; uygulama yeniden açıldığında kaydırıcılar son bırakılan değerlerde kalır. |
| **K2** | Hazır Müzik ve Oyun Profilleri | **Profiller** ekranına geç ve listeden "FPS Oyun" hazır profilinin üzerine dokun. | Uygulama otomatik olarak **Ana Ekolayzer** ekranına döner, aktif profil başlığı "FPS Oyun" olarak güncellenir ve 10 bant kaydırıcısı ilgili frekans değerlerine yerleşir. |
| **K3** | Cihaz Bazlı Otomatik Profil | **Cihazlar ve Ayarlar** ekranında eşleştirilmiş bir Bluetooth kulaklığa "Bass Boost" profilini ata, otomatik geçiş anahtarını aç ve kulaklığın bağlantısını kesip yeniden bağla. | Kullanıcı müdahalesi olmadan aktif profilin "Bass Boost" olarak değiştiği ve ses karakterinin buna göre güncellendiği görülür. |
| **K4** | Bas Güçlendirme ve Sanallaştırıcı | **Ana Ekolayzer** ekranında Bas Güçlendirme kaydırıcısını `%0`'dan `%80`'e, Sanallaştırıcı kaydırıcısını `%0`'dan `%70`'e getir. | Ekrandaki yüzde değerleri güncellenir ve ses çıkışında düşük frekans derinliği ile stereo genişliğinin arttığı duyulur. |
| **K5** | Ön Yükseltici ve Kanal Dengesi | **Ana Ekolayzer** ekranında Kanal Dengesi kaydırıcısını tamamen sola (`-1.0`) sürükle; ardından Preamp kaydırıcısını en düşük seviyeye çek. | Ses çıkışı yalnızca sol kanaldan duyulur ve Preamp düşürüldüğünde genel ses şiddeti belirgin biçimde azalır. |
| **K6** | Profil İçe ve Dışa Aktarma | **Profiller** ekranında bir profilin düzenle ikonuna dokun, **Profil Detay / Düzenleme** ekranında "Dışa Aktar" butonuna basıp kodu kopyala, profili sil; ardından **Profiller** ekranında "İçe Aktar" butonuna basıp kodu yapıştır. | Silinen profilin tüm frekans ve efekt ayarlarıyla birlikte eksiksiz biçimde tekrar listeye eklendiği görülür. |
| **K7** | Arka Planda Kesintisiz Çalışma | **Ana Ekolayzer** ekranında genel anahtarı açık bırak, arka planda bir medya oynatıcıdan ses başlat, uygulamayı arka plana at ve cihaz ekranını kilitle. | En az 2 dakika boyunca ses efektlerinin kesilmediği ve ekolayzerin arka planda aktif kalmaya devam ettiği doğrulanır. |

## 8. Açık Sorular ve Varsayımlar

* Uygulama şu an tasarım aşamasındadır; Flutter veya Android yerel ses API'lerinin (örneğin Preamp veya Kanal Dengesi gibi bazı donanım bağımlı özelliklerin) teknik kısıtları nedeniyle uygulanamayan bir bölüm olursa ilgili özellik kapsamdan çıkarılacak ve değişiklik günlüğüne işlenecektir.
* Profil içe/dışa aktarma özelliği hem JSON tabanlı metin kodu (`EQP1:...`) kopyalama/yapıştırma hem de `.json` dosya seçme/paylaşma (`file_picker` ve `share_plus`) üzerinden çalışır.

## 9. Değişiklik Günlüğü

| Sürüm | Tarih | Ne Değişti? | Neden? |
| :--- | :--- | :--- | :--- |
| 1.0 | 06.12.2026 | İlk sürüm | Final projesi spesifikasyonu oluşturuldu. |
| 1.1 | 06.12.2026 | Bölüm 6'da Android 9+ cihazlar için yerel `DynamicsProcessing` API'si eklendi (yalnızca 10 bant `preEq` + stereo `inputGain`; kompresör/limiter kapalı), eski/desteklemeyen cihazlar için klasik `Equalizer` yedeği korundu. | Klasik Android `Equalizer` çoğu cihazda yalnızca 5 bant sunduğu ve preamp/kanal dengesi desteği vermediği için 10 bant (K1), Preamp ve Kanal Dengesi (K5) ölçütlerini tam karşılamak amacıyla. |
| 1.2 | 06.12.2026 | Ana Ekolayzer'a bağlı cihaz göstergesi (Cihazlar sekmesine kısayol), "Sıfırla" (0 dB) butonu, canlı 10 bant frekans eğrisi grafiği + EQ kapalıyken soluk görünüm, çift dokunmayla tekil sıfırlama, değiştirilmemiş hazır profilde "Kaydet" kilidi ve soğuk başlangıçta EQ'nun kapalı açılması (çalışan ön plan servisi varken açık kalır — K7 korunur) eklendi. `.json` dosya içe/dışa aktarma (`file_picker` + `share_plus`) etkinleştirildi. | Kullanıcı isteği doğrultusunda aktif çıkışı ana ekrandan görebilmek, açılışta istenmeyen ses değişimini önlemek, kullanım kolaylığı sağlamak ve Bölüm 6/8'deki dosya paylaşımını tamamlamak amacıyla. |