import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:gastosmart/core/l10n/strings.dart';

/// Convierte un error (de Supabase o de red) en un mensaje corto para el usuario.
///
/// [duplicate] es el mensaje cuando se repite un valor único (código 23505),
/// por ejemplo una categoría con el mismo nombre.
String friendlyError(Object error, {String? fallback, String? duplicate}) {
  if (error is PostgrestException) {
    switch (error.code) {
      case '23505':
        return duplicate ?? S.current.errorDuplicate;
      case '42501':
        return S.current.errorPermission;
    }
  }
  final text = error.toString().toLowerCase();
  if (text.contains('socket') ||
      text.contains('failed host lookup') ||
      text.contains('clientexception') ||
      text.contains('network') ||
      text.contains('timeout')) {
    return S.current.errorOffline;
  }
  return fallback ?? S.current.errorGeneric;
}
