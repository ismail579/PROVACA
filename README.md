<img src="docs/ikon/provaca_ikon_512.png" width="96" align="right">

# Provaca

Türkçe konuşmaya göre tasarlanmış, yapay zeka destekli bir sunum prova uygulaması.

Malatya Turgut Özal Üniversitesi, Bilgisayar Mühendisliği Bölümü, Mobil Programlama dersi projesi.

## Uygulama ne yapıyor?

Kullanıcı sunumunu telefonuna kaydediyor, uygulama da prova bittiğinde şunları gösteriyor:

- Kaç kez "şey", "yani", "işte", "hani", "ııı" gibi dolgu kelime kullanıldığı (kullanıcı kendi kelimelerini de ekleyebiliyor)
- Dakikada kaç kelime konuşulduğu ve bunun rahat dinlenen aralıkta (90–130) olup olmadığı
- Gemini'nin verdiği 100 üzerinden puan, güçlü yönler, 3 öneri ve akıcılık yorumu
- Dolgu kelimeleri renkli işaretlenmiş konuşma metni
- Önceki provalarla karşılaştırmalı gelişim grafikleri

## İndir (Android)

**[Provaca.apk dosyasını indir](https://github.com/ismail579/PROVACA/releases/latest/download/Provaca.apk)** – tüm sürümler: [Releases](https://github.com/ismail579/PROVACA/releases)

1. Linke telefondan tıklayıp APK'yi indirin.
2. Açınca telefon "bilinmeyen uygulamalar" için izin isteyebilir; tarayıcıya ya da Dosyalarım uygulamasına bu izni verin.
3. Kurulum bitince Provaca'yı açıp hesap oluşturun. İlk kayıtta mikrofon izni istenir.

Android 7.0 ve üzeri gerekir. Uygulama Play Store dışından kurulduğu için Play Protect uyarı gösterebilir; "Yine de yükle" ile devam edilebilir.

## Ekranlar

| Ana sayfa | Kayıt | Sonuç | Geçmiş | İstatistik |
|---|---|---|---|---|
| <img src="docs/ekranlar/01_ana_sayfa.png" width="160"> | <img src="docs/ekranlar/09_kayit.png" width="160"> | <img src="docs/ekranlar/05_sonuc.png" width="160"> | <img src="docs/ekranlar/02_gecmis.png" width="160"> | <img src="docs/ekranlar/03_istatistik.png" width="160"> |

## Teknolojiler

- Flutter / Dart (Android)
- Firebase Authentication, Cloud Firestore (kullanıcı bazlı güvenlik kuralları: `firestore.rules`)
- SQLite (sqflite) ile çevrimdışı kopya
- Firebase AI Logic (Gemini) ve Firebase App Check
- record (ses kaydı), fl_chart (grafikler)

## Klasör yapısı

```
lib/
  core/      tema ve rota tanımları
  models/    veri sınıfları
  services/  Firebase, SQLite, Gemini, kayıt ve analiz servisleri
  screens/   ekranlar (auth, home, rehearsal, history, stats, profile)
  widgets/   ortak bileşenler
  utils/     Türkçe metin ve biçimlendirme yardımcıları
test/        analiz servisi birim testleri
```

## Çalıştırma

App Check debug token'ı depoda tutulmuyor. Kök klasörde `dart_defines.json` dosyası oluşturulup token yazılmalı:

```json
{ "APPCHECK_DEBUG_TOKEN": "<Firebase konsoluna kaydedilen debug token>" }
```

Ardından:

```
flutter pub get
flutter run --dart-define-from-file=dart_defines.json
flutter test
```

## Raporlar

- [Rapor 1 – Proje Ön Raporu](raporlar/Provaca_Rapor1.pdf)
- [Rapor 2 – Proje Sonuç Raporu](raporlar/Provaca_Rapor_2.docx)

## Ekip

- İsmail Demirbağ
- Muhammed Karakobak
