<div align="center">
  <img src="assets/images/goldie_alert_logo.png" alt="Goldie Alert" width="720">
  <p><strong>Altın fiyatlarını takip et, haftalık değişimi incele ve hedef fiyatın için alarm kur.</strong></p>
  <p>
    <img src="assets/images/01_goldie_mascot.png" alt="Goldie maskotu" width="128">
  </p>
</div>

<div align="center">

[![Flutter](https://img.shields.io/badge/Flutter-Dart-blue?logo=flutter)](https://flutter.dev)
[![Tests](https://img.shields.io/badge/tests-Flutter%20test-5B8C5A)](#test-ve-analiz)
[![Platform](https://img.shields.io/badge/platform-Android%20%7C%20iOS%20%7C%20Desktop%20%7C%20Web-F2A7C6)](#gereksinimler)

</div>

**Goldie Alert**, gram altın fiyatlarını takip etmek ve fiyat hedeflerine göre
yerel bildirim alarmları kurmak için geliştirilmiş Flutter uygulamasıdır.
Pembe-piksel sanat tasarımıyla güncel fiyatı, yedi günlük küresel spot
referansını ve alarm durumlarını tek yerde sunar.

## Özellikler

| Fiyat takibi | Haftalık grafik | Fiyat alarmları |
|---|---|---|
| <img src="assets/images/02_gold_coin.png" alt="Altın para görseli" width="112"> | <img src="assets/images/08_upward_chart.png" alt="Yükselen grafik görseli" width="112"> | <img src="assets/images/07_notification_bell.png" alt="Bildirim zili görseli" width="112"> |
| Gram altın alış ve satış fiyatı, son güncelleme bilgisi ve manuel yenileme. | Son yedi günlük spot fiyatını incele; grafiğe dokunup sürükleyerek günlük değeri gör. | Alış veya satış fiyatı için hedefin üzerine çıkma ya da altına düşme koşulu kur. |

- Fiyatlar uygulama açıkken yaklaşık dakikada bir yenilenir; uygulama yeniden
  açıldığında da güncelleme denenir.
- Alarmlar ve kullanıcı tercihleri cihazda saklanır.
- Ayarlar ekranından alarm bildirimlerini etkinleştir veya devre dışı bırak.
- Arayüz Türkçe ve Türk lirası biçimlendirmesiyle hazırlanmıştır.

## Fiyat verileri hakkında

Uygulama farklı amaçlara hizmet eden iki fiyat serisini birbirinden ayrı tutar:

- **Güncel gram altın alış/satış:** Truncgil Finans'ın `GRA` verisi kullanılır.
  Sağlayıcıdaki `Buying` / `Selling` alanları uygulamada kuyumcu alış/satış
  yönünde yorumlanır.
- **Haftalık grafik:** GoldPrice.dev günlük XAU/USD spot barları, Frankfurter'ın
  geçmiş USD/TRY referans kurlarıyla TRY/gram'a çevrilir:
  `USD/ons × USD/TRY ÷ 31,1034768`.

Grafikteki spot referansı **kuyumcu alış veya satış teklifi değildir**. Günlük
geçmiş verisi gün içi hareketleri göstermez; veri sağlayıcısının ücretsiz spot
yanıtları gecikmeli olabilir. Hafta sonu ve veri bulunmayan tarihler için
değer üretilmez. Grafikteki kaynak bağlantıları uygulamanın içinden açılabilir.

Alarm kontrolü, uygulama yeni fiyat verisi aldığında yapılır. Uygulama arka
plandayken sürekli fiyat izleme veya alarm tetikleme garantisi yoktur.
Bildirimler Android ve iOS'ta, kullanıcı izni verildiğinde çalışır.

## Gereksinimler

- Flutter SDK ve Dart SDK (`pubspec.yaml` içindeki sürüm aralığıyla uyumlu)
- Android, iOS, macOS, Windows, Linux veya web için ilgili Flutter platform
  araçları
- Android/iOS yerel bildirimleri için gerçek cihaz veya uygun bir emülatör

## Başlangıç

```bash
git clone https://github.com/semagllclkk/goldie-alert.git
cd goldie-alert
flutter pub get
flutter run
```

### Test ve analiz

```bash
flutter test
flutter analyze
```

### Android debug APK

```bash
flutter build apk --debug
```

APK şu konumda oluşturulur:
`build/app/outputs/flutter-apk/app-debug.apk`.

## Proje yapısı

```text
lib/
├── core/                 # Tema, sabitler ve yardımcı biçimlendiriciler
├── features/
│   ├── alarms/           # Alarm modeli, yerel saklama ve bildirim akışı
│   ├── dashboard/        # Güncel fiyat sağlayıcısı ve cihaz geçmişi
│   ├── history/          # Haftalık tarihsel veri ve geçmiş ekranı
│   └── settings/          # Bildirim ve kaynak bilgileri
└── shared/               # Ortak modeller ve görsel bileşenler
assets/
├── icons/                # Uygulama ikonu ve logo
└── images/               # Goldie maskotu ve piksel-art görselleri
test/                     # Widget, veri sağlayıcısı ve alarm testleri
```

## Kullanılan teknolojiler

- **Flutter / Dart** — çok platformlu kullanıcı arayüzü
- **fl_chart** — etkileşimli haftalık fiyat grafiği
- **http** — fiyat ve kur servislerine istekler
- **shared_preferences** — cihazda alarm ve fiyat geçmişi saklama
- **flutter_local_notifications** — yerel bildirimler
- **intl** — Türkçe tarih ve fiyat biçimlendirmesi

## Gizlilik ve kullanım

Uygulama hesabı gerekmez. Alarmlar, bildirim tercihi ve Truncgil'den alınan
fiyat ölçümleri cihazda saklanır. Fiyat ve geçmiş grafik verilerini almak için
seçili sağlayıcılara ağ isteği yapılır. Fiyatlar yalnızca bilgilendirme
amaçlıdır; kuyumcu teklifi veya yatırım tavsiyesi değildir. İşlem yapmadan
önce işlem yapacağın yerdeki fiyatı ayrıca kontrol et.
