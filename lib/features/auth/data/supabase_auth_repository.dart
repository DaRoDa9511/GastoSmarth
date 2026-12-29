import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/local/local_db.dart';
import '../../../core/supabase/db_tables.dart';
import '../../../core/supabase/supabase_client.dart';
import 'auth_repository.dart';
import 'user_profile.dart';

import 'package:gastosmart/core/l10n/strings.dart';

/// Autenticación real con Supabase Auth + tabla `profiles`.
///
/// La sesión la guarda `supabase_flutter`, así que se mantiene al cerrar
/// y volver a abrir la app. El perfil y las 7 categorías por defecto los
/// crea el trigger `on_auth_user_created` en la base de datos.
class SupabaseAuthRepository implements AuthRepository {
  @override
  Future<UserProfile?> currentUser() async {
    final user = supabase.auth.currentUser;
    if (user == null) return null;
    try {
      return await _loadProfile(user);
    } on sb.AuthException {
      // Sesión guardada pero inválida (p. ej. usuario borrado): se cierra.
      await supabase.auth.signOut();
      return null;
    } on sb.PostgrestException {
      await supabase.auth.signOut();
      return null;
    } catch (_) {
      // Sin conexión: se abre con el perfil guardado en el teléfono.
      final cached = await _cachedProfile(user.id);
      return cached ??
          UserProfile(
            id: user.id,
            email: user.email ?? '',
            fullName:
                (user.userMetadata?['full_name'] as String?) ??
                S.current.defaultUserName,
          );
    }
  }

  @override
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final res = await supabase.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      return await _loadProfile(res.user!);
    } on sb.AuthException catch (e) {
      throw AuthException(_translate(e));
    }
  }

  @override
  Future<UserProfile> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    try {
      final res = await supabase.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'full_name': fullName.trim()},
      );
      final user = res.user;
      if (user == null || res.session == null) {
        throw AuthException(AuthException.confirmEmail);
      }
      return await _loadProfile(user);
    } on sb.AuthException catch (e) {
      throw AuthException(_translate(e));
    }
  }

  @override
  Future<void> signOut() => supabase.auth.signOut();

  @override
  Future<UserProfile> updateProfile(UserProfile profile) async {
    await supabase
        .from(Db.profiles)
        .update({
          'full_name': profile.fullName,
          'currency': profile.currency,
          'language': profile.language,
        })
        .eq('id', profile.id);
    await _keepCopy(profile);
    return profile;
  }

  Future<UserProfile> _loadProfile(sb.User user) async {
    // Proyecto compartido: el perfil y las categorías se crean aquí
    // (no hay trigger en auth.users). Si ya existen, no hace nada.
    if (Db.usesBootstrap) await supabase.rpc(Db.bootstrap);
    final row = await supabase
        .from(Db.profiles)
        .select('full_name, currency, language')
        .eq('id', user.id)
        .maybeSingle();
    final metaName = user.userMetadata?['full_name'] as String?;
    final name = (row?['full_name'] as String?)?.trim();
    final profile = UserProfile(
      id: user.id,
      email: user.email ?? '',
      fullName: (name?.isNotEmpty ?? false)
          ? name!
          : (metaName ?? S.current.defaultUserName),
      currency: (row?['currency'] as String?) ?? 'COP',
      language: row?['language'] as String?,
    );
    await _keepCopy(profile);
    return profile;
  }

  Future<UserProfile?> _cachedProfile(String id) async {
    try {
      return await LocalDb.profile(id);
    } catch (_) {
      return null;
    }
  }

  Future<void> _keepCopy(UserProfile p) async {
    try {
      await LocalDb.saveProfile(p);
    } catch (_) {
      // La copia local es opcional.
    }
  }

  String _translate(sb.AuthException e) {
    final msg = e.message.toLowerCase();
    if (msg.contains('invalid login credentials')) {
      return S.current.wrongCredentials;
    }
    if (msg.contains('already registered') || msg.contains('already exists')) {
      return S.current.emailTaken;
    }
    if (msg.contains('password')) {
      return S.current.passwordTooShort;
    }
    if (msg.contains('email not confirmed')) {
      return S.current.emailNotConfirmed;
    }
    if (msg.contains('email') && msg.contains('invalid')) {
      return S.current.emailNotValid;
    }
    if (msg.contains('signups not allowed') ||
        msg.contains('signup is disabled')) {
      return S.current.signupsClosed;
    }
    if (msg.contains('rate limit')) {
      return S.current.tooManyAttempts;
    }
    return e.message;
  }
}
