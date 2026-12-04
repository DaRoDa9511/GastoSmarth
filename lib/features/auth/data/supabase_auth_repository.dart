import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/supabase/supabase_client.dart';
import 'auth_repository.dart';
import 'user_profile.dart';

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
    } catch (_) {
      // Sesión guardada pero inválida (p. ej. usuario borrado): se cierra.
      await supabase.auth.signOut();
      return null;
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
        throw const AuthException(
          'Revisa tu correo para confirmar la cuenta y luego inicia sesión.',
        );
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
        .from('profiles')
        .update({'full_name': profile.fullName, 'currency': profile.currency})
        .eq('id', profile.id);
    return profile;
  }

  Future<UserProfile> _loadProfile(sb.User user) async {
    final row = await supabase
        .from('profiles')
        .select('full_name, currency')
        .eq('id', user.id)
        .maybeSingle();
    final metaName = user.userMetadata?['full_name'] as String?;
    final name = (row?['full_name'] as String?)?.trim();
    return UserProfile(
      id: user.id,
      email: user.email ?? '',
      fullName: (name?.isNotEmpty ?? false) ? name! : (metaName ?? 'Usuario'),
      currency: (row?['currency'] as String?) ?? 'COP',
    );
  }

  String _translate(sb.AuthException e) {
    final msg = e.message.toLowerCase();
    if (msg.contains('invalid login credentials')) {
      return 'Correo o contraseña incorrectos.';
    }
    if (msg.contains('already registered') || msg.contains('already exists')) {
      return 'Ya existe una cuenta con ese correo.';
    }
    if (msg.contains('password')) {
      return 'La contraseña debe tener al menos 6 caracteres.';
    }
    if (msg.contains('email not confirmed')) {
      return 'Confirma tu correo antes de iniciar sesión.';
    }
    if (msg.contains('rate limit')) {
      return 'Demasiados intentos. Espera un momento e intenta de nuevo.';
    }
    return e.message;
  }
}
