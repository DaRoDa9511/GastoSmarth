/// Nombres de tablas y funciones en Supabase.
///
/// En un proyecto solo de GastoSmart no hay prefijo (`schema.sql`).
/// En un proyecto compartido con otra app se usa `gs_`
/// (`schema_compartido.sql`) pasando `"DB_PREFIX": "gs_"` en env.json.
abstract final class Db {
  static const prefix = String.fromEnvironment('DB_PREFIX');

  static const profiles = '${prefix}profiles';
  static const categories = '${prefix}categories';
  static const expenses = '${prefix}expenses';
  static const chatMessages = '${prefix}chat_messages';

  /// Crea el perfil y las categorías la primera vez (solo proyecto compartido).
  static const bootstrap = '${prefix}bootstrap';
  static bool get usesBootstrap => prefix.isNotEmpty;

  /// Bucket privado con las fotos de los recibos (`<user_id>/<archivo>`).
  static const receiptsBucket = prefix == '' ? 'receipts' : 'gs-receipts';

  /// Edge Functions de IA.
  static const scanFunction = prefix == '' ? 'scan-receipt' : 'gs-scan-receipt';
  static const assistantFunction = prefix == ''
      ? 'assistant-chat'
      : 'gs-assistant-chat';
}
