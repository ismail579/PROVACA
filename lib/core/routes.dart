import 'package:flutter/material.dart';

import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/main_shell.dart';
import '../screens/profile/fillers_screen.dart';
import '../models/recording.dart';
import '../models/rehearsal.dart';
import '../models/rehearsal_settings.dart';
import '../screens/rehearsal/analyze_screen.dart';
import '../screens/rehearsal/record_screen.dart';
import '../screens/rehearsal/result_screen.dart';
import '../screens/rehearsal/setup_screen.dart';
import '../screens/splash_screen.dart';

/// Tüm ekran adları burada. Geçişlerde doğrudan string yazmak yerine
/// bu sabitler kullanılır: Navigator.pushNamed(context, AppRoutes.setup)
class AppRoutes {
  static const splash = '/';
  static const login = '/login';
  static const register = '/register';
  static const home = '/home';
  static const setup = '/rehearsal/setup';
  static const record = '/rehearsal/record';
  static const analyze = '/rehearsal/analyze';
  static const result = '/rehearsal/result';
  static const detail = '/history/detail';
  static const fillers = '/profile/fillers';

  /// Navigator isimli bir rota istediğinde bu fonksiyon çağrılır ve
  /// hangi ekranın açılacağına karar verir. Parametre gereken ekranlar
  /// [RouteSettings.arguments] ile veri alır.
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final Widget page;
    switch (settings.name) {
      case splash:
        page = const SplashScreen();
      case login:
        page = const LoginScreen();
      case register:
        page = const RegisterScreen();
      case home:
        page = const MainShell();
      case setup:
        page = const SetupScreen();
      case record:
        page = RecordScreen(settings: settings.arguments as RehearsalSettings);
      case analyze:
        page = AnalyzeScreen(recording: settings.arguments as Recording);
      case result:
        page = ResultScreen(rehearsal: settings.arguments as Rehearsal);
      case detail:
        page = ResultScreen(rehearsal: settings.arguments as Rehearsal, fromHistory: true);
      case fillers:
        page = const FillersScreen();
      default:
        page = Scaffold(
          body: Center(child: Text('Sayfa bulunamadı: ${settings.name}')),
        );
    }
    return MaterialPageRoute(builder: (_) => page, settings: settings);
  }
}
