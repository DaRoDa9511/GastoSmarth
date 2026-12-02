/// Configuración leída en tiempo de compilación.
///
/// Se pasa con:
/// `flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`
///
/// Nunca escribas aquí claves reales: este archivo se sube a GitHub.
abstract final class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Mientras no haya credenciales, la app usa datos de ejemplo en memoria.
  static bool get useMockData =>
      supabaseUrl.isEmpty || supabaseAnonKey.isEmpty;
}
