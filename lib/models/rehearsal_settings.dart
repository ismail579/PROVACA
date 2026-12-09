/// Prova başlamadan önce kullanıcının seçtiği ayarlar.
/// Ayarlar ekranından kayıt ekranına Navigator argümanı olarak taşınır.
class RehearsalSettings {
  final String title;

  /// Hedef süre (saniye). null ise hedef yok.
  final int? targetSeconds;

  const RehearsalSettings({required this.title, this.targetSeconds});
}
