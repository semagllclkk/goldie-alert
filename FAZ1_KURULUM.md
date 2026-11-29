# Goldie Alert — Faz 1 kurulum (Windows 11 PowerShell)

## 1. Dosyaları kopyala
Zip içindeki `lib/` ve `test/` klasörlerini `goldie-alert/` klasörüne kopyala.
Aynı isimli dosya varsa (ör. `lib/main.dart`, `test/widget_test.dart`) üzerine yazılır;
önce eskilerini yedeklemek istersen:

```powershell
cd goldie-alert
Copy-Item lib lib_yedek -Recurse
Copy-Item test test_yedek -Recurse
```

## 2. Paketleri ekle (sürümü Flutter kendisi seçer)
```powershell
flutter pub add fl_chart intl
flutter pub add flutter_localizations --sdk=flutter
```

## 3. pubspec.yaml içinde `flutter:` bölümünü kontrol et
Altına şunlar eklenebilir (asset klasörlerin zaten var, boş klasör sorun çıkarmaz):

```yaml
flutter:
  uses-material-design: true
  assets:
    - assets/images/
    - assets/icons/
    - assets/pixel_art/
```

Görseller `assets/images/` içinde bulunmalı (yollar
`lib/core/constants/app_assets.dart` içinde). `pubspec.yaml` içindeki `assets:`
girişleri eksikse veya girintisi bozuksa görseller görünmez. Pubspec'i değiştirdikten
sonra `flutter run`'ı durdurup yeniden başlat (hot reload asset listesini yenilemez).
Nunito fontu eklemezsen uygulama sistem fontuyla çalışır.

## 4. Test dosyasındaki paket adı
`test/widget_test.dart` içindeki `package:goldie_alert/...` satırlarında
`goldie_alert` yerine pubspec.yaml'daki `name:` değerini yaz
(klasör adın `goldie-alert` ama paket adı tire içeremez, büyük ihtimalle `goldie_alert`).

## 5. Çalıştır
```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```
Telefonda: Geliştirici seçenekleri → USB hata ayıklama açık olmalı, `flutter devices` ile telefonu gör.

---
# Faz 2 ek adımları

Faz 2 kapsamında `http` paketi, Android internet izni ve Truncgil fiyat sağlayıcısı
projeye eklenmiştir. Ağ erişimi olmadan testleri çalıştırmak için sahte sağlayıcı kullanılır.
