import 'package:flutter/material.dart';

import '../core/routes.dart';
import '../services/auth_service.dart';
import '../widgets/app_logo.dart';

/// Uygulama açılırken gösterilir. Kullanıcı daha önce giriş yaptıysa
/// ana sayfaya, yapmadıysa giriş ekranına yönlendirir.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _decide();
  }

  Future<void> _decide() async {
    await Future.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    final loggedIn = AuthService.instance.currentUser != null;
    // pushReplacementNamed: açılış ekranı geri tuşuyla tekrar açılmasın diye
    // yığından çıkarılır.
    Navigator.pushReplacementNamed(
      context,
      loggedIn ? AppRoutes.home : AppRoutes.login,
    );
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppLogo(size: 88),
            SizedBox(height: 32),
            CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
