import 'package:supabase_flutter/supabase_flutter.dart';

/// Acceso corto al cliente de Supabase.
///
/// Solo se usa cuando `Env.useMockData` es `false` (es decir, cuando la app
/// se ejecuta con `SUPABASE_URL` y `SUPABASE_ANON_KEY`).
SupabaseClient get supabase => Supabase.instance.client;
