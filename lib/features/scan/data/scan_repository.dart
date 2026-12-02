import 'dart:math';

/// Datos que la IA extrae de un recibo. Todos pueden venir vacíos.
class ScanResult {
  const ScanResult({
    this.merchant,
    this.date,
    this.total,
    this.categoryId,
    required this.imagePath,
  });

  final String? merchant;
  final DateTime? date;
  final double? total;
  final String? categoryId;
  final String imagePath;
}

/// Contrato del escaneo. La versión real sube la foto a Supabase Storage
/// y llama a la Edge Function `scan-receipt`.
abstract interface class ScanRepository {
  Future<ScanResult> analyze(String imagePath);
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
  Future<ScanResult> analyze(String imagePath) async {
    await Future<void>.delayed(const Duration(milliseconds: 2600));
    final (merchant, category) = _samples[_rnd.nextInt(_samples.length)];
    final total = ((8000 + _rnd.nextInt(140000)) / 100).round() * 100.0;
    return ScanResult(
      merchant: merchant,
      date: DateTime.now(),
      total: total,
      categoryId: category,
      imagePath: imagePath,
    );
  }
}
