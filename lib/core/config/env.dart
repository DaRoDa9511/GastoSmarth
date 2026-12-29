/// Configuración leída en tiempo de compilación.
///
/// Se pasa con:
/// `flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`
///
/// Nunca escribas aquí claves reales: este archivo se sube a GitHub.
abstract final class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Cloudinary (fotos de recibos). Solo datos públicos: nombre de la nube
  /// y un *upload preset* sin firma. El API secret NO va en la app.
  static const cloudinaryCloudName = String.fromEnvironment(
    'CLOUDINARY_CLOUD_NAME',
  );
  static const cloudinaryUploadPreset = String.fromEnvironment(
    'CLOUDINARY_UPLOAD_PRESET',
  );

  /// Mientras no haya credenciales, la app usa datos de ejemplo en memoria.
  static bool get useMockData => supabaseUrl.isEmpty || supabaseAnonKey.isEmpty;
}
