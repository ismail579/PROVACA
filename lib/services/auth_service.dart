import 'package:firebase_auth/firebase_auth.dart';

import 'firestore_service.dart';

/// Firebase Authentication işlemlerini tek bir sınıfta toplar.
/// Ekranlar Firebase'i doğrudan çağırmaz, bu servisi kullanır.
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;

  Future<void> signIn(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
  }

  /// Hesap açar, ad soyadı profile yazar ve Firestore'da kullanıcı belgesini oluşturur.
  Future<void> register(String name, String email, String password) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = cred.user!;
    await user.updateDisplayName(name.trim());
    await FirestoreService.instance.createUserProfile(
      uid: user.uid,
      name: name.trim(),
      email: email.trim(),
    );
  }

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  Future<void> signOut() => _auth.signOut();

  /// Firebase hata kodlarını kullanıcıya gösterilecek Türkçe mesaja çevirir.
  static String errorMessage(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'E-posta adresi geçersiz.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'E-posta veya şifre hatalı.';
        case 'email-already-in-use':
          return 'Bu e-posta ile zaten bir hesap var.';
        case 'weak-password':
          return 'Şifre en az 6 karakter olmalı.';
        case 'too-many-requests':
          return 'Çok fazla deneme yapıldı, biraz sonra tekrar deneyin.';
        case 'network-request-failed':
          return 'İnternet bağlantısı yok.';
      }
      return error.message ?? 'Bir hata oluştu.';
    }
    return 'Bir hata oluştu.';
  }
}
