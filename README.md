# Ekolayzer — Ses ve Kulaklık İçin Grafik Ekolayzer

![Flutter](https://img.shields.io/badge/Flutter-Material%203-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-%5E3.13.5-0175C2?logo=dart&logoColor=white)
![Platform](https://img.shields.io/badge/Android-API%2024%2B%20%2810%20Bant%3A%2028%2B%29-3DDC84?logo=android&logoColor=white)
![SPEC](https://img.shields.io/badge/SPEC-v1.2-C8D0DC)

Android cihazlarda arka planda çalan tüm sistem seslerini (**global ses oturumu / session 0**) gerçek zamanlı olarak işleyen, yerel **10 bantlı grafik ekolayzer** ve **cihaz bazlı ses profili** uygulamasıdır. Flutter (Dart) arayüzü ve `MethodChannel` / `EventChannel` üzerinden çalışan yerel Kotlin ses motoruyla geliştirilmiştir.

Projedeki tek referans kaynak [SPEC.md](SPEC.md), geliştirme oturum kayıtları ise [AI_DEV_LOG.md](AI_DEV_LOG.md) dosyasıdır.

---

## Öne Çıkan Özellikler

* **10 Bantlı Grafik Ekolayzer (`32 Hz – 16 kHz`):** ±12 dB kazanç aralığı (`0,5 dB` adım), canlı yumuşak (Catmull-Rom) frekans tepki eğrisi ve tek dokunuşla **Sıfırla (0 dB)** butonu.
* **Hazır Müzik ve Oyun Profilleri:** **Rock**, **Pop**, **Caz**, **Klasik**, **Bass Boost** ve **FPS Oyun** modları; ayrıca sınırsız özel profil oluşturma, yeniden adlandırma ve silme. *(Değiştirilmemiş hazır profillerde "Kaydet" kilitlidir; orijinal hazır profiller salt okunurdur.)*
* **Cihaz Bazlı Otomatik Profil:** Kablolu kulaklık, USB ses cihazı, HDMI, Bluetooth (A2DP / BLE / İşitme Cihazı) ve telefon hoparlörünü algılar; her cihaza özel profil atanıp bağlanınca otomatik geçiş yapılabilir. *(Activity kapalıyken dahi çalışan ön plan servisi kuralı uygular ve uygulama açılınca arayüzü senkronize eder.)*
* **Bas Güçlendirme ve Sanallaştırıcı:** `%0 – %100` arası gerçek zamanlı `BassBoost` ve `Virtualizer` kontrolü.
* **Ön Yükseltici (Preamp) ve Kanal Dengesi:** ±12 dB genel kazanç ve `-1.0` *(tam sol)* … `+1.0` *(tam sağ)* stereo kanal dengesi.
* **Profil İçe / Dışa Aktarma:** Hem kopyala-yapıştır metin kodu (`EQP1:` + base64url JSON) hem de `.json` dosya seçme/paylaşma (`file_picker` + `share_plus`).
* **Arka Planda Kesintisiz Çalışma:** Android `mediaPlayback` ön plan servisi (`EqualizerForegroundService`) ve aktif profili gösteren bildirim ile ekran kilitliyken kesintisiz ses işleme.
* **Güvenli Başlangıç ve Kalıcılık:** Tüm özel profiller, cihaz kuralları ve son kaydırıcı değerleri `shared_preferences` ile yalnızca cihazda yerel olarak saklanır. Soğuk açılışta ekolayzer **kapalı** başlar; ön plan servisi zaten çalışıyorsa *(bildirimden dönüşte)* ses kesilmeden **açık** kalır.
* **Saf Monokrom Hi-Fi Arayüz:** Katmanlı obsidyen siyahı ve grafit geçişler, fırçalanmış gümüş kenarlıklar, dokunulduğunda çapraz parıldayan *(shimmer)* butonlar, parlayan eğri grafiği, `0 dB` merkezinden iki yana dolan çentikli metalik kaydırıcılar, çift dokunmayla tekil sıfırlama ve titremeyen `tabularFigures` rakamlar.

### Kapsam Dışı Tutulanlar ([SPEC.md §2.3](SPEC.md))

* Kullanıcı hesabı, giriş ekranı veya bulut senkronizasyonu yoktur *(tüm veriler cihazda kalır)*.
* Ödeme duvarı, abonelik veya sosyal paylaşım akışı yoktur.
* Dahili müzik çalar veya Spotify/YouTube API entegrasyonu yoktur *(yalnızca mevcut sistem sesini işler)*.
* Kompresör, limiter, parametrik EQ, yankı (reverb), gürültü engelleme veya ses kayıt modülü yoktur.

---

## Ekranlar ve Akış

| Ekran | İçerik | Geçişler |
| :--- | :--- | :--- |
| **Ana Ekolayzer** | Bağlı çıkış cihazı satırı, canlı 10 bant eğrisi, 10 dikey bant kaydırıcısı (`32 Hz–16 kHz`), aç/kapa anahtarı, Bas Güçlendirme, Sanallaştırıcı, Preamp, Kanal Dengesi, aktif profil başlığı, **Sıfırla** ve **Kaydet** butonları. | Alt menü → **Profiller** / **Cihazlar**; çıkış satırı → **Cihazlar**; **Kaydet** → **Profil Detay** *(taslak)*. |
| **Profiller** | Hazır profiller ve özel profiller listesi *(mini eğri önizlemeli)*, **İçe Aktar** *(kod veya `.json` dosya)* butonu. | Profile dokunma → **Ana Ekolayzer**; düzenle ikonu → **Profil Detay** (`profileId`). |
| **Profil Detay / Düzenleme** | Profil adı alanı, 10 bant özeti, efekt değerleri, **Kaydet**, **Şimdi Uygula**, **Dışa Aktar** *(kod kopyala / `.json` paylaş)* ve **Sil**. | Kaydet / Sil → **Profiller**; Şimdi Uygula → **Ana Ekolayzer**. |
| **Cihazlar ve Ayarlar** | Bağlı ve eşleştirilmiş ses cihazları, cihaz başına profil seçici ve otomatik geçiş anahtarı, **Arka planda kesintisiz çalış** anahtarı, isteğe bağlı Bluetooth izin kartı. | Alt menü → **Ana Ekolayzer** / **Profiller**. |

### Ekran Görüntüleri

| Ana Ekolayzer (Eğri & Bantlar) | Ana Ekolayzer (Efektler) | Profiller | Cihazlar ve Ayarlar |
| :---: | :---: | :---: | :---: |
| <img src="screenshots/equalizer_top.jpg" alt="Ana Ekolayzer - Canlı Eğri ve 10 Bant" width="210" /> | <img src="screenshots/equalizer_effects.jpg" alt="Ana Ekolayzer - Efektler ve Butonlar" width="210" /> | <img src="screenshots/profiles.jpg" alt="Profiller Ekranı" width="210" /> | <img src="screenshots/devices.jpg" alt="Cihazlar ve Ayarlar Ekranı" width="210" /> |

---

## Mimari ve Android Ses Motoru

* **Durum Yönetimi:** Ek paket kullanmadan Flutter'ın yerleşik `ChangeNotifier` (`EqController`) ve `InheritedNotifier` (`AppScope`) yapısı.
* **Platform Kanalları:**
  * `MethodChannel`: `com.example.equalizer_app/audio`
  * `EventChannel`: `com.example.equalizer_app/devices`
* **Yerel Ses İşleme (`AudioEngine.kt` — session 0):**
  * **Android 9+ (API 28+):** Gerçek **10 bant** (`32, 64, 125, 250, 500, 1000, 2000, 4000, 8000, 16000 Hz`, üst kesim frekansları geometrik orta noktalar) + stereo kanal bazlı `inputGain` (Preamp ve Sol/Sağ Denge) için `DynamicsProcessing` kullanılır. Kapsam sınırı gereği `mbc` (kompresör), `postEq` ve `limiter` **kapalıdır**.
  * **Android < 9 veya desteklemeyen donanım:** Otomatik olarak klasik `Equalizer` API'sine düşer; 10 bant logaritmik enterpolasyonla donanım bantlarına eşlenir, preamp ofset olarak uygulanır ve ana ekranda bilgi kartı gösterilir.
  * **Ek Efektler:** `BassBoost` ve `Virtualizer` (`%0–100` → `0–1000`).
* **Cihaz İzleme (`AudioDeviceMonitor.kt`):** `AudioManager.registerAudioDeviceCallback` ile bağlı çıkışları çalışma zamanı izni olmadan algılar; MAC/tür tabanlı kararlı `deviceId` üretir. Android 12+ cihazlarda `BLUETOOTH_CONNECT` izni verilirse şu an bağlı olmayan eşleştirilmiş Bluetooth ses cihazlarını da listeler.
* **Ön Plan Servisi (`EqualizerForegroundService.kt`):** `foregroundServiceType="mediaPlayback"` ile süreç ve ses efektlerini arka planda canlı tutar.

---

## Proje Yapısı

```text
equalizer_app/
├── SPEC.md                               # Tek referans proje spesifikasyonu (v1.2)
├── AI_DEV_LOG.md                         # Oturum bazlı AI geliştirme ve prompt günlüğü
├── pubspec.yaml
├── screenshots/                          # README ekran görüntüleri (.jpg)
│   ├── equalizer_top.jpg
│   ├── equalizer_effects.jpg
│   ├── profiles.jpg
│   └── devices.jpg
├── lib/
│   ├── main.dart                         # Uygulama girişi, platform köprüsü, yaşam döngüsü
│   ├── data/
│   │   └── presets.dart                  # 6 hazır müzik/oyun profili
│   ├── models/
│   │   ├── app_state.dart                # AppState veri modeli
│   │   ├── device_rule.dart              # DeviceRule veri modeli
│   │   └── profile.dart                  # Profile veri modeli ve bant/kazanç sabitleri
│   ├── screens/
│   │   ├── home_shell.dart               # Alt menülü ana iskelet (IndexedStack)
│   │   ├── equalizer_screen.dart         # Ana Ekolayzer ekranı
│   │   ├── profiles_screen.dart          # Profiller ekranı + içe aktarma penceresi
│   │   ├── profile_detail_screen.dart    # Profil Detay / Düzenleme + dışa aktarma
│   │   └── devices_screen.dart           # Cihazlar ve Ayarlar ekranı
│   ├── services/
│   │   ├── audio_service.dart            # AudioBridge, MethodChannel ve Noop uygulamaları
│   │   ├── profile_codec.dart            # EQP1: metin kodu ve JSON kodlayıcı/çözücü
│   │   ├── profile_file_service.dart     # .json dosya seçme ve paylaşma (256 KB limit)
│   │   └── storage_service.dart          # shared_preferences yerel depolama
│   ├── state/
│   │   ├── app_scope.dart                # InheritedNotifier kapsamı ve sekme durumu
│   │   └── eq_controller.dart            # Ana durum denetleyicisi
│   ├── theme/
│   │   └── silver_theme.dart             # Obsidyen siyah + grafit + gümüş tema paleti
│   └── widgets/
│       ├── band_curve_preview.dart       # Profil listesi/detay mini eğri önizlemesi
│       ├── band_slider.dart              # Dikey frekans bandı kaydırıcısı
│       ├── eq_curve_chart.dart           # Canlı 10 bant frekans tepki grafiği
│       ├── labeled_slider.dart           # Yatay efekt kaydırıcısı
│       ├── metallic_slider_shapes.dart   # Özel gümüş topuz ve merkez-sıfır ray çizimi
│       └── silver_chrome.dart            # SilverCard, SilverShimmerButton, LED nokta vb.
├── android/app/src/main/
│   ├── AndroidManifest.xml
│   ├── res/drawable/ic_eq_notification.xml
│   └── kotlin/com/example/equalizer_app/
│       ├── AudioDeviceMonitor.kt         # AudioDeviceCallback + eşleştirilmiş BT tarama
│       ├── AudioEngine.kt                # Tekil session 0 ses motoru
│       ├── EqualizerForegroundService.kt # mediaPlayback ön plan servisi
│       └── MainActivity.kt               # MethodChannel / EventChannel köprüsü
└── test/
    └── widget_test.dart                  # 12 birim ve widget testi
```

---

## Kullanılan Paketler ve İzinler

### Flutter Bağımlılıkları

| Paket | Sürüm | Amaç |
| :--- | :--- | :--- |
| `shared_preferences` | `^2.5.6` | Özel profilleri, cihaz eşleşmelerini, uygulama durumunu ve son kaydırıcı değerlerini yerelde saklama |
| `file_picker` | `^13.5.0` | `.json` / metin profil dosyalarını içe aktarma |
| `share_plus` | `^13.3.1` | Profilleri `.json` dosyası olarak sistem paylaşım menüsüyle dışa aktarma |
| `cupertino_icons` | `^1.0.8` | Varsayılan simge seti |

### Android İzinleri

| İzin | Gerekçe |
| :--- | :--- |
| `MODIFY_AUDIO_SETTINGS` | Global ses efektlerini (`DynamicsProcessing` / `Equalizer` / `BassBoost` / `Virtualizer`) uygulamak |
| `FOREGROUND_SERVICE` & `FOREGROUND_SERVICE_MEDIA_PLAYBACK` | Arka planda ve ekran kilitliyken ses işlemeyi sürdürmek |
| `POST_NOTIFICATIONS` *(Android 13+, isteğe bağlı)* | Aktif profili gösteren ön plan servisi bildirimini göstermek |
| `BLUETOOTH` *(API ≤ 30)* & `BLUETOOTH_CONNECT` *(Android 12+, isteğe bağlı)* | Şu an bağlı olmayan eşleştirilmiş Bluetooth ses cihazlarını da listelemek *(bağlı cihaz algılama izinsiz çalışır)* |

---

## Kurulum ve Çalıştırma

### Gereksinimler

* **Flutter SDK** (Dart `^3.13.5`)
* **Android SDK** (`minSdk 24` / Android 7.0+; gerçek 10 bant, Preamp ve Kanal Dengesi için Android 9.0 / API 28+ önerilir)
* **Java 17** (Gradle derlemesi için)

### Adımlar

```bash
# 1. Depoyu klonlayın
git clone https://github.com/Keremcaglayan/equalizer_app.git
cd equalizer_app

# 2. Bağımlılıkları yükleyin
flutter pub get

# 3. Bağlı emülatörde veya Android cihazda çalıştırın
flutter run
```

### Fiziksel Telefona APK Derleme

> **Not:** Emülatörde (`x86_64`) `flutter run` çalıştırdığınızda `app-debug.apk` yalnızca `x86_64` `libflutter.so` içerebilir ve ARM telefonlarda açılmayabilir. Fiziksel telefona göndermek için **`--release`** APK derleyin:

```bash
flutter build apk --release
```

Çıktı dosyası (`arm64-v8a`, `armeabi-v7a` ve `x86_64` dahil):
`build/app/outputs/flutter-apk/app-release.apk`

*(Not: Mevcut `build.gradle.kts` şablonunda `release` derlemesi kolay test amacıyla `debug` anahtarıyla imzalanmaktadır. Mağaza yayını için kendi imza anahtarınızı tanımlayın.)*

---

## Test ve Doğrulama

```bash
flutter analyze
flutter test
```

`test/widget_test.dart` içerisinde sahte `AudioBridge` ile toplam **12 birim ve widget testi** yer alır:

* Ana ekranın 10 bant, canlı eğri, bağlı cihaz satırı ve alt menüyle açılması
* Bağlı cihaz adına dokunarak **Cihazlar** sekmesine geçiş
* Soğuk açılışta EQ'nun kapalı başlaması ve son kaydırıcı değerlerinin korunması (**K1**)
* Ön plan servisi zaten çalışıyorsa açılışta EQ'nun açık kalması (**K7**)
* Hazır profil (**FPS Oyun**) seçimi ve başlık/bant güncellemesi (**K2**)
* Değiştirilmemiş hazır profilde **Kaydet** kilidi, değişiklik sonrası yeni profil kaydı
* **Sıfırla** butonu ve çift dokunmayla tekil değer sıfırlama
* `EQP1:` metin kodu ve `.json` dosya biçiminde dışa/içe aktarma (**K6**)
* Ses efektleri ve arka plan anahtarının platform köprüsüne iletilmesi (**K1, K4, K5, K7**)
* Gerçek cihaz akışında otomatik profil geçişi (**K3**) ve `onAppResumed` arka plan senkronizasyonu
* Donanım kısıtı mesajının ana ekranda gösterilmesi

Kabul ölçütlerinin tamamı için [SPEC.md §7](SPEC.md) tablosuna bakabilirsiniz.

---

## Bilinen Teknik Notlar

* **Global Oturum (Session 0):** Bazı cihaz/üretici (OEM) yazılımları global ses oturumundaki efektleri kısıtlayabilir veya kendi yerleşik ses efektleriyle (Dolby Atmos vb.) çakıştırabilir.
* **Android Emülatörü ve Bluetooth:** Android emülatörleri bilgisayarın fiziksel Bluetooth donanımını aktaramadığı için **K3** *(Bluetooth yeniden bağlanma)* ve kulakla dinleme testleri fiziksel Android cihazda yapılmalıdır.
* **Windows Geliştirici Modu:** `flutter pub get` sırasında Windows masaüstü eklenti sembolik bağlantı uyarısı görünebilir; Android APK derlemesi için gerekli değildir. Masaüstü (Windows) derlemesi için `start ms-settings:developers` üzerinden Geliştirici Modu açılabilir.

---

## Proje Belgeleri

* [SPEC.md](SPEC.md) — Kapsam, ekran akışları, veri modelleri, kabul ölçütleri (K1–K7) ve değişiklik günlüğü
* [AI_DEV_LOG.md](AI_DEV_LOG.md) — Yapay zekâ destekli geliştirme oturumları ve prompt kayıtları

---

## Geliştirici

* **Ad Soyad:** Kerem Çağlayan
* **Öğrenci No:** 25380101042
* **Uygulamanın adı:** Ses ve Kulaklık İçin Ekolayzer Uygulaması
* **Sürüm:** 1.2
* **Bölümü:** Bilgisayar Programcılığı 