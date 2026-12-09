import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'core/routes.dart';
import 'core/theme.dart';
import 'firebase_options.dart';

Future<void> main() async {
  // Firebase, uygulama çizilmeden önce başlatılmalı.
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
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
