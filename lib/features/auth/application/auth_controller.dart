import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../data/auth_repository.dart';
import '../data/supabase_auth_repository.dart';
import '../data/user_profile.dart';
import '../../../core/l10n/strings.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => Env.useMockData ? MockAuthRepository() : SupabaseAuthRepository(),
);

/// Usuario actual (`null` = sesión cerrada).
final authControllerProvider =
    AsyncNotifierProvider<AuthController, UserProfile?>(AuthController.new);

class AuthController extends AsyncNotifier<UserProfile?> {
  AuthRepository get _repo => ref.read(authRepositoryProvider);

  @override
  Future<UserProfile?> build() => _repo.currentUser();

  /// Devuelve un mensaje de error o `null` si todo salió bien.
  Future<String?> signIn(String email, String password) =>
      _run(() => _repo.signIn(email: email, password: password));

  Future<String?> signUp(String name, String email, String password) => _run(
    () => _repo.signUp(fullName: name, email: email, password: password),
  );

  Future<void> signOut() async {
    await _repo.signOut();
    state = const AsyncData(null);
  }

  Future<void> updateProfile(UserProfile profile) async {
    state = AsyncData(await _repo.updateProfile(profile));
  }

  Future<String?> _run(Future<UserProfile> Function() action) async {
    try {
      state = AsyncData(await action());
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (_) {
      return S.current.errorConnect;
    }
  }
}

/// Idioma de la app: el elegido en el perfil o, si no eligió, el del teléfono.
final languageProvider = Provider<String>(
  (ref) =>
      ref.watch(authControllerProvider).value?.language ?? S.deviceLanguage,
);

/// Moneda del usuario actual (por defecto COP).
final currencyProvider = Provider<String>(
  (ref) => ref.watch(authControllerProvider).value?.currency ?? 'COP',
);
