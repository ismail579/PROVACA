# Provaca – Yol Haritası

Teslim: **10 Aralık** (kod + Rapor 2 GitHub'da). Sunum: 17 / 24 Aralık.

Görev dağılımı Rapor 1'deki gibi:

- **İsmail Demirbağ:** arayüz, Navigator ve alt menü, kayıt ekranı, slayt modu
- **Muhammed Karakobak:** Firebase (Auth, Firestore), SQLite, Gemini entegrasyonu, dolgu kelime ve hız hesapları, grafikler
- **Ortak:** test, raporlar, sunum

Kural: her aşama bitince çalışır halde commit atılır. Önce kayıt → analiz → sonuç akışı uçtan uca çalışacak, diğer her şey onun üstüne eklenecek.

## 1. Gün – Çalışan çekirdek

| # | Aşama | Sorumlu | Durum |
|---|---|---|---|
| 0 | Kurulum: Flutter projesi, paket adı `com.provaca.app`, Firebase bağlantısı (`flutterfire configure`), telefonda çalıştırma | Ortak | devam ediyor |
| 1 | Klasör yapısı (`models`, `services`, `screens`, `widgets`), tema, isimli rotalar, alt menü | İsmail | |
| 2 | Açılış, giriş, kayıt ekranları + Firebase Auth | İsmail (ekran) / Muhammed (servis) | |
| 3 | Prova ayarları + kayıt ekranı: mikrofon izni, kayıt, süre sayacı | İsmail | |
| 4 | Gemini ile yazıya dökme, dolgu kelime sayımı ve WPM (Dart), Gemini JSON geri bildirim, sonuç ekranı | Muhammed (analiz) / İsmail (sonuç ekranı) | |
| ✔ | Sonucu Firestore'a kaydet, commit + push | Muhammed | |

## 2. Gün – Tamamlama

| # | Aşama | Sorumlu | Öncelik |
|---|---|---|---|
| 5 | Geçmiş listesi, prova detayı, SQLite çevrimdışı kopya | Muhammed | Şart |
| 6 | İstatistik ekranı (fl_chart: puan, hız, dolgu kelime) | Muhammed | Şart |
| 7 | Profil / ayarlar: kişisel dolgu kelime listesi, çıkış | İsmail | Şart |
| 8 | Slayt modu: PDF yükleme, slayt başına süre | İsmail | Zaman kalırsa |
| 9 | Son düzenlemeler: ikon, hata/boş durumlar, Firestore kuralları, release APK | Ortak | Şart |
| 10 | Rapor 2, README, push, hocaya git linki | Ortak | Şart |

## Riskler

- **App Check:** Gemini erişimi App Check isteyebilir; geliştirmede debug token kullanılacak.
- **"ııı" sesleri:** Gemini bunları her zaman yazmayabilir; olmazsa yalnızca kelime şeklindeki dolgular sayılır.
- **Firestore test modu:** Kurallar şu an herkese açık. 9. aşamada kullanıcı bazlı kurala geçilecek.
