import 'user_profile.dart';

import 'package:gastosmart/core/l10n/strings.dart';

/// Contrato de autenticación. La versión real usará Supabase Auth.
abstract interface class AuthRepository {
  Future<UserProfile?> currentUser();
  Future<UserProfile> signIn({required String email, required String password});
  Future<UserProfile> signUp({
    required String fullName,
    required String email,
    required String password,
  });
  Future<void> signOut();
  Future<UserProfile> updateProfile(UserProfile profile);
}

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;
  @override
  String toString() => message;

  /// La cuenta se creó pero falta confirmar el correo (no es un error).
  static String get confirmEmail => S.current.confirmEmail;
}

/// Autenticación simulada en memoria (sin backend).
class MockAuthRepository implements AuthRepository {
  UserProfile? _user;

  static const _delay = Duration(milliseconds: 700);

  @override
  Future<UserProfile?> currentUser() async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    return _user;
  }

  @override
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(_delay);
    if (password.length < 6) {
      throw AuthException(S.current.wrongCredentials);
    }
    final name = email.split('@').first;
    return _user = UserProfile(
      id: 'mock-user',
      email: email.trim(),
      fullName: name.isEmpty
          ? S.current.defaultUserName
          : name[0].toUpperCase() + name.substring(1),
    );
  }

  @override
  Future<UserProfile> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(_delay);
    return _user = UserProfile(
      id: 'mock-user',
      email: email.trim(),
      fullName: fullName.trim(),
    );
  }

  @override
  Future<void> signOut() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    _user = null;
  }

  @override
  Future<UserProfile> updateProfile(UserProfile profile) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return _user = profile;
  }
}
