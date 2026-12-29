import 'package:material_ui/material_ui.dart';
import 'package:gastosmart/core/l10n/strings.dart';

enum ExpenseOrigin { manual, ocr }

/// Gasto registrado. Corresponde a la tabla `expenses` en Supabase.
@immutable
class Expense {
  const Expense({
    required this.id,
    required this.amount,
    required this.spentAt,
    required this.categoryId,
    this.merchant,
    this.note,
    this.receiptPath,
    this.origin = ExpenseOrigin.manual,
    this.latitude,
    this.longitude,
  });

  final String id;
  final double amount;
  final DateTime spentAt;
  final String? categoryId;
  final String? merchant;
  final String? note;

  /// Foto del recibo: ruta local (mock), ruta en Supabase Storage o URL de
  /// Cloudinary.
  final String? receiptPath;
  final ExpenseOrigin origin;

  /// Dónde se hizo el gasto (opcional). Se muestra en el mapa.
  final double? latitude;
  final double? longitude;

  bool get hasLocation => latitude != null && longitude != null;

  bool get isScanned => origin == ExpenseOrigin.ocr;

  String get title => (merchant?.trim().isNotEmpty ?? false)
      ? merchant!.trim()
      : S.current.noMerchant;

  Expense copyWith({
    double? amount,
    DateTime? spentAt,
    String? categoryId,
    String? merchant,
    String? note,
    String? receiptPath,
    ExpenseOrigin? origin,
    double? latitude,
    double? longitude,
    bool clearLocation = false,
  }) => Expense(
    id: id,
    amount: amount ?? this.amount,
    spentAt: spentAt ?? this.spentAt,
    categoryId: categoryId ?? this.categoryId,
    merchant: merchant ?? this.merchant,
    note: note ?? this.note,
    receiptPath: receiptPath ?? this.receiptPath,
    origin: origin ?? this.origin,
    latitude: clearLocation ? null : latitude ?? this.latitude,
    longitude: clearLocation ? null : longitude ?? this.longitude,
  );

  factory Expense.fromJson(Map<String, dynamic> json) => Expense(
    id: json['id'] as String,
    amount: (json['amount'] as num).toDouble(),
    // La base guarda fecha y hora en UTC; se muestra en la hora local.
    spentAt: DateTime.parse(json['spent_at'] as String).toLocal(),
    categoryId: json['category_id'] as String?,
    merchant: json['merchant'] as String?,
    note: json['note'] as String?,
    receiptPath: json['receipt_path'] as String?,
    origin: json['origin'] == 'ocr' ? ExpenseOrigin.ocr : ExpenseOrigin.manual,
    latitude: (json['latitude'] as num?)?.toDouble(),
    longitude: (json['longitude'] as num?)?.toDouble(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'amount': amount,
    'spent_at': spentAt.toUtc().toIso8601String(),
    'category_id': categoryId,
    'merchant': merchant,
    'note': note,
    'receipt_path': receiptPath,
    'origin': origin.name,
    'latitude': latitude,
    'longitude': longitude,
  };
}
