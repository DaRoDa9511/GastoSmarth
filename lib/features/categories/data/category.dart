import 'package:material_ui/material_ui.dart';
import 'package:gastosmart/core/theme/app_icons.dart';
import 'package:gastosmart/core/l10n/strings.dart';

/// Categoría de gasto. Corresponde a la tabla `categories` en Supabase.
@immutable
class Category {
  const Category({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.colorValue,
    this.isDefault = false,
  });

  final String id;
  final String name;
  final String iconKey;
  final int colorValue;
  final bool isDefault;

  /// Nombre para mostrar: las categorías por defecto se traducen.
  String get label => isDefault ? S.current.defaultCategory(name) : name;

  Color get color => Color(colorValue);
  IconData get icon => CategoryIcons.of(iconKey);

  /// "Otros" por defecto: recibe los gastos sin categoría, no se borra.
  bool get isFallback => isDefault && name == 'Otros';

  Category copyWith({String? name, String? iconKey, int? colorValue}) =>
      Category(
        id: id,
        name: name ?? this.name,
        iconKey: iconKey ?? this.iconKey,
        colorValue: colorValue ?? this.colorValue,
        isDefault: isDefault,
      );

  factory Category.fromJson(Map<String, dynamic> json) => Category(
    id: json['id'] as String,
    name: json['name'] as String,
    iconKey: (json['icon'] as String?) ?? 'tag',
    colorValue:
        int.tryParse(
          ((json['color'] as String?) ?? '').replaceFirst('#', 'FF'),
          radix: 16,
        ) ??
        0xFF8A8173,
    isDefault: (json['is_default'] as bool?) ?? false,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'icon': iconKey,
    'color': '#${(colorValue & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}',
  };

  @override
  bool operator ==(Object other) => other is Category && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Íconos disponibles para categorías (se guarda la clave en la BD).
abstract final class CategoryIcons {
  static final Map<String, IconData> all = {
    'food': AppIcons.forkKnife,
    'coffee': AppIcons.coffee,
    'cart': AppIcons.shoppingCart,
    'bus': AppIcons.bus,
    'car': AppIcons.car,
    'home': AppIcons.houseLine,
    'bolt': AppIcons.lightning,
    'wifi': AppIcons.wifiHigh,
    'game': AppIcons.gameController,
    'film': AppIcons.filmSlate,
    'health': AppIcons.firstAidKit,
    'gym': AppIcons.barbell,
    'study': AppIcons.graduationCap,
    'book': AppIcons.bookOpen,
    'clothes': AppIcons.tShirt,
    'gift': AppIcons.gift,
    'pet': AppIcons.pawPrint,
    'travel': AppIcons.airplaneTilt,
    'phone': AppIcons.deviceMobile,
    'tag': AppIcons.tag,
  };

  static IconData of(String key) => all[key] ?? AppIcons.tag;
}
