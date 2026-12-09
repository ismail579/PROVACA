import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// Mikrofon kaydını yönetir. Ses dosyası sadece telefonda tutulur,
/// buluta yüklenmez; analiz için doğrudan Gemini'ye gönderilir.
class RecorderService {
  final AudioRecorder _recorder = AudioRecorder();

  /// Konuşma için yeterli kalite: tek kanal, 16 kHz, AAC.
  /// 5 dakikalık prova yaklaşık 1,2 MB tutar.
  static const _config = RecordConfig(
    encoder: AudioEncoder.aacLc,
    sampleRate: 16000,
    numChannels: 1,
    bitRate: 32000,
  );

  /// İzin yoksa kullanıcıdan ister. Reddedilirse false döner.
  Future<bool> ensurePermission() => _recorder.hasPermission();

  Future<void> start() async {
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory('${dir.path}/recordings');
    if (!folder.existsSync()) folder.createSync(recursive: true);
    final path = '${folder.path}/prova_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _recorder.start(_config, path: path);
  }

  Future<void> pause() => _recorder.pause();
  Future<void> resume() => _recorder.resume();

  /// Kaydı bitirir ve dosya yolunu döndürür.
  Future<String?> stop() => _recorder.stop();

  /// Kaydı iptal eder ve dosyayı siler.
  Future<void> cancel() => _recorder.cancel();

  /// Ses seviyesi (dBFS, yaklaşık -60 sessizlik ile 0 en yüksek arası).
  Stream<double> levels() => _recorder
      .onAmplitudeChanged(const Duration(milliseconds: 120))
      .map((a) => a.current);

  Future<void> dispose() => _recorder.dispose();
}
