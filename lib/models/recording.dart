import 'rehearsal_settings.dart';

/// Kayıt ekranından analiz ekranına geçen bilgiler.
class Recording {
  final String path;
  final Duration duration;
  final RehearsalSettings settings;

  const Recording({
    required this.path,
    required this.duration,
    required this.settings,
  });
}
