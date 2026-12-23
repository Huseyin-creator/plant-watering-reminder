# Can Suyu 🌱

Ev bitkilerinin sulama günlerini takip eden, zamanı gelince telefona hatırlatma gönderen bir mobil uygulama. İstanbul Medeniyet Üniversitesi Bilgisayar Mühendisliği, Mobil Programlama dersi final projesi olarak Flutter ile geliştirdik. Veriler telefonun içindeki SQLite veritabanında tutuluyor, sunucu ya da internet bağlantısı gerekmiyor.

<p align="center">
  <img src="docs/ekranlar/01-giris.png" width="200">
  <img src="docs/ekranlar/03-bitkilerim.png" width="200">
  <img src="docs/ekranlar/04-detay.png" width="200">
</p>
<p align="center">
  <img src="docs/ekranlar/06b-sulandi.png" width="200">
  <img src="docs/ekranlar/07-bitki-ekle.png" width="200">
  <img src="docs/ekranlar/08-profil.png" width="200">
</p>

## Uygulama ne yapıyor?

Kullanıcı kayıt olup giriş yaptıktan sonra bitkilerini ekliyor. Bitki eklerken türünü seçince (Monstera, Orkide, Fesleğen gibi 15 tür) o türe uygun sulama aralığı kendiliğinden geliyor, istenirse değiştirilebiliyor. Ana sayfada bugün sulanması gereken ve günü geçmiş bitkiler en üstte görünüyor. Bitkinin detay ekranında 3D bir saksı modeli, bakım ipucu ve bakım geçmişi var. "Bugün" kartındaki Sulama ya da Gübre satırı işaretlenince kayıt veritabanına yazılıyor ve bir sonraki sulama günü için sabah 10.00'a yerel bildirim kuruluyor. Profil ekranında bitki sayısı ve o ay yapılan sulama sayısı görünüyor.

## Kullanılan teknolojiler

| Alan | Teknoloji |
|---|---|
| Arayüz | Flutter 3.47, Dart 3.13, Material Design 3 |
| Veritabanı | SQLite, [`sqflite`](https://pub.dev/packages/sqflite) paketi (cihaz içinde) |
| 3D model | [`model_viewer_plus`](https://pub.dev/packages/model_viewer_plus) (Google model-viewer, internetsiz çalışır) |
| Bildirimler | [`flutter_local_notifications`](https://pub.dev/packages/flutter_local_notifications) + `timezone` |
| Şifreleme | `crypto` (SHA-256 + rastgele salt) |
| Oturum | `shared_preferences` |

## Veritabanı

Dört tablo var: `users`, `plant_species`, `plants` ve `care_logs`. Bir kullanıcının birden çok bitkisi, bir bitkinin birden çok bakım kaydı olabiliyor. Kullanıcı silinirse bitkileri, bitki silinirse bakım kayıtları da `ON DELETE CASCADE` ile siliniyor. Sulama işlemi (bakım kaydı ekleme + son sulama tarihini güncelleme) tek bir transaction içinde yapılıyor, böylece ikisinden biri hata verirse diğeri de geri alınıyor.

```
users 1 ──< plants >── 1 plant_species
               │
               1
               └──< care_logs
```

Şema ve başlangıç verileri: [`lib/services/db.dart`](lib/services/db.dart). Uygulama ilk açıldığında tablolar oluşturuluyor, 15 bitki türü ve sunum için bir demo hesabı ekleniyor. SQLite'ta yabancı anahtar denetimi varsayılan olarak kapalı olduğu için `PRAGMA foreign_keys = ON` ile açıyoruz.

## Kurulum

Gerekenler: Flutter SDK, iOS için Xcode.

```bash
git clone https://github.com/Huseyin-creator/plant-watering-reminder.git
cd plant-watering-reminder
flutter pub get
flutter run            # telefonda hızlı çalışması için: flutter run --release
```

Ayrı bir veritabanı kurulumu yok. Demo hesabı: `huseyin@cansuyu.app` / `cansuyu123` (içinde 4 bitki ve bakım geçmişi var).

## Proje yapısı

```
lib/
  main.dart                 uygulamanın başlangıcı, tema ve yönlendirme
  theme.dart                renkler, yazı tipleri, hareket süreleri
  models/plant.dart         Species, Plant, CareLog
  services/
    db.dart                 SQLite veritabanı, şema ve başlangıç verileri
    auth_service.dart       kayıt, giriş, oturum
    plant_service.dart      bitki ve bakım sorguları
    notification_service.dart  sulama hatırlatmaları
  screens/                  giriş, kayıt, bitkilerim, bitki ekle, detay, profil
  widgets/                  3D sahne, durum etiketi, animasyon parçaları
test/                       birim ve widget testleri
integration_test/           ekran görüntüsü almak için kullandığımız akış testi
```

## Testler

```bash
flutter test
```

## Bilinen kısıtlar

Veriler sadece telefonda durduğu için uygulama silinirse veriler de gidiyor ve iki cihaz arasında eşitleme yok. Uygulamayı iOS simülatöründe ve iPhone'da test ettik, Android'de denemedik. Proje başında PostgreSQL ile başlamıştık; telefonun Mac'teki veritabanına ağ üzerinden bağlanması ve bağlantı şifresinin uygulama paketine girmesi sorun çıkarınca cihaz içi SQLite'a geçtik.

## Ekip

| Numara | Ad Soyad |
|---|---|
| 23120205021 | Yusuf Ayık |
| 23120205027 | Ahmet Yasin Geldi |
| 23120205052 | Hüseyin Melih Özbek |

Ders sorumlusu: Dr. Öğr. Üyesi Muhammet Sinan Başarslan

## Kaynaklar ve lisanslar

3D saksı modeli Quaternius'un "Houseplant" modelidir ([Poly Pizza](https://poly.pizza/m/bfLOqIV5uP), CC0). Figtree yazı tipi Google Fonts'tan alındı (SIL Open Font License 1.1). Ayrıntılar [`assets/models/CREDITS.md`](assets/models/CREDITS.md) dosyasında.
