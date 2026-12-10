import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'core/routes.dart';
import 'core/theme.dart';
import 'firebase_options.dart';

Future<void> main() async {
  // Firebase, uygulama çizilmeden önce başlatılmalı.
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // App Check: Gemini'ye sadece bizim uygulamamızdan istek gelmesini sağlar.
  // Token herkese açık depoya yazılmaz, derlerken dışarıdan verilir:
  //   flutter run --dart-define-from-file=dart_defines.json
  // - Token verildiyse "debug" sağlayıcı o token ile çalışır. Geliştirme ve
  //   GitHub'da paylaşılan APK bu yolu kullanır (APK'nin token'ı ayrıdır,
  //   Firebase konsolundan tek başına iptal edilebilir).
  // - Token yoksa mağaza sürümünde Play Integrity kullanılır.
  const debugToken = String.fromEnvironment('APPCHECK_DEBUG_TOKEN');
  await FirebaseAppCheck.instance.activate(
    providerAndroid: debugToken.isNotEmpty
        ? const AndroidDebugProvider(debugToken: debugToken)
        : kReleaseMode
            ? const AndroidPlayIntegrityProvider()
            : const AndroidDebugProvider(),
  );
  runApp(const ProvacaApp());
}

class ProvacaApp extends StatelessWidget {
  const ProvacaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Provaca',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      initialRoute: AppRoutes.splash,
      onGenerateRoute: AppRoutes.onGenerateRoute,
    );
  }
}
