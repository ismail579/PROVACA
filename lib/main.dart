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
  // Geliştirirken "debug" sağlayıcı kullanılır; token Firebase konsoluna eklenir.
  // Token herkese açık depoya yazılmaz, derlerken dışarıdan verilir:
  //   flutter run --dart-define=APPCHECK_DEBUG_TOKEN=...
  // Mağaza sürümünde Play Integrity kullanılır.
  const debugToken = String.fromEnvironment('APPCHECK_DEBUG_TOKEN');
  await FirebaseAppCheck.instance.activate(
    providerAndroid: kReleaseMode
        ? const AndroidPlayIntegrityProvider()
        : AndroidDebugProvider(debugToken: debugToken.isEmpty ? null : debugToken),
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
