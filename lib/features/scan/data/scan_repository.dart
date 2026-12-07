import 'dart:math';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/cloud/cloudinary.dart';
import '../../../core/supabase/db_tables.dart';
import '../../../core/supabase/supabase_client.dart';

/// Datos que la IA extrae de un recibo. Todos pueden venir vacíos.
class ScanResult {
  const ScanResult({
    this.merchant,
    this.date,
    this.total,
    this.categoryId,
    required this.imagePath,
    this.storagePath,
    this.aiFailed = false,
  });

  final String? merchant;
  final DateTime? date;
  final double? total;
  final String? categoryId;

  /// Foto en el dispositivo (o blob en web), para mostrarla al instante.
  final String imagePath;

  /// Ruta de la foto en Supabase Storage; es la que se guarda en el gasto.
  final String? storagePath;

  /// La foto se subió pero la IA no pudo leerla: el usuario completa a mano.
  final bool aiFailed;

  /// Ruta que se guarda en `receipt_path`.
  String get receiptPath => storagePath ?? imagePath;
}

/// Contrato del escaneo.
abstract interface class ScanRepository {
  Future<ScanResult> analyze(XFile file);

  /// Borra la foto subida de un escaneo que no se guardó.
  Future<void> discard(ScanResult scan);
}

/// Simula la lectura del recibo con un resultado plausible.
class MockScanRepository implements ScanRepository {
  final _rnd = Random();

  static const _samples = [
    ('Éxito', 'cat-food'),
    ('Farmatodo', 'cat-health'),
    ('Terpel', 'cat-transport'),
    ('Librería Nacional', 'cat-study'),
    ('Homecenter', 'cat-home'),
    ('Cine Colombia', 'cat-fun'),
  ];

  @override
  Future<ScanResult> analyze(XFile file) async {
    await Future<void>.delayed(const Duration(milliseconds: 2600));
    final (merchant, category) = _samples[_rnd.nextInt(_samples.length)];
    final total = ((8000 + _rnd.nextInt(140000)) / 100).round() * 100.0;
    return ScanResult(
      merchant: merchant,
      date: DateTime.now(),
      total: total,
      categoryId: category,
      imagePath: file.path,
    );
  }

  @override
  Future<void> discard(ScanResult scan) async {}
}

/// Sube la foto al bucket de recibos y la Edge Function la lee con IA.
///
/// Con Cloudinary configurado, la foto definitiva se guarda en Cloudinary
/// (su URL va en `receipt_path`) y la copia de Supabase Storage solo se usa
/// mientras la IA la lee; después se borra.
class SupabaseScanRepository implements ScanRepository {
  static const _uuid = Uuid();

  @override
  Future<ScanResult> analyze(XFile file) async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) throw StateError('Sesión cerrada');

    final (ext, contentType) = imageType(file.mimeType, file.name);
    final path = '$userId/${_uuid.v4()}.$ext';
    final bytes = await file.readAsBytes();
    await supabase.storage
        .from(Db.receiptsBucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType),
        );

    // La IA y la subida a Cloudinary van en paralelo.
    final (data, cloudUrl) = await (
      _readWithAi(path),
      _toCloudinary(bytes, '${_uuid.v4()}.$ext', userId),
    ).wait;
    var finalPath = path;
    if (cloudUrl != null) {
      finalPath = cloudUrl;
      await _removeFromStorage(path);
    }
    if (data == null) {
      // La foto ya quedó guardada: se sigue al formulario para llenarlo a mano.
      return ScanResult(
        imagePath: file.path,
        storagePath: finalPath,
        aiFailed: true,
      );
    }
    return ScanResult(
      merchant: data['merchant'] as String?,
      date: parseReceiptDate(data['date'] as String?),
      total: (data['total'] as num?)?.toDouble(),
      categoryId: data['category_id'] as String?,
      imagePath: file.path,
      storagePath: finalPath,
    );
  }

  Future<Map<String, dynamic>?> _readWithAi(String path) async {
    try {
      final res = await supabase.functions.invoke(
        Db.scanFunction,
        body: {'path': path},
      );
      return Map<String, dynamic>.from(res.data as Map);
    } on FunctionException {
      return null;
    }
  }

  /// URL de Cloudinary, o null si no está configurado o falló (entonces la
  /// foto se queda en Supabase Storage).
  Future<String?> _toCloudinary(
    Uint8List bytes,
    String fileName,
    String userId,
  ) async {
    if (!Cloudinary.enabled) return null;
    try {
      return await Cloudinary.uploadImage(
        bytes,
        fileName: fileName,
        folder: 'gastosmart/$userId',
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _removeFromStorage(String path) async {
    try {
      await supabase.storage.from(Db.receiptsBucket).remove([path]);
    } catch (_) {
      // Queda huérfana en Storage, pero no afecta al usuario.
    }
  }

  @override
  Future<void> discard(ScanResult scan) async {
    final path = scan.storagePath;
    // Las fotos de Cloudinary solo se pueden borrar con el API secret, que
    // no está en la app: se quedan en la carpeta del usuario.
    if (path == null || Cloudinary.isCloudinaryUrl(path)) return;
    try {
      await supabase.storage.from(Db.receiptsBucket).remove([path]);
    } catch (_) {
      // Si falla, la foto queda huérfana pero no afecta al usuario.
    }
  }

  /// Extensión y tipo MIME de la foto. Si no se reconoce, se asume JPEG.
  static (String, String) imageType(String? mimeType, String name) {
    final mime = mimeType?.toLowerCase() ?? '';
    final lower = name.toLowerCase();
    if (mime == 'image/png' || lower.endsWith('.png')) {
      return ('png', 'image/png');
    }
    if (mime == 'image/webp' || lower.endsWith('.webp')) {
      return ('webp', 'image/webp');
    }
    return ('jpg', 'image/jpeg');
  }

  /// `2026-12-01` → fecha local. Fechas futuras o inválidas se ignoran.
  static DateTime? parseReceiptDate(String? value, {DateTime? now}) {
    if (value == null) return null;
    final d = DateTime.tryParse(value);
    if (d == null) return null;
    final local = DateTime(d.year, d.month, d.day);
    final today = now ?? DateTime.now();
    if (local.isAfter(DateTime(today.year, today.month, today.day))) {
      return null;
    }
    if (local.year < today.year - 3) return null;
    return local;
  }
}
