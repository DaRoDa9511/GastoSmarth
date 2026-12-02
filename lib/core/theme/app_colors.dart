import 'package:material_ui/material_ui.dart';

/// Paleta de GastoSmart.
///
/// La identidad visual se inspira en un recibo impreso: papel cálido,
/// tinta casi negra y un acento "tomate" como el sello de una caja registradora.
abstract final class AppColors {
  // Superficies (papel)
  static const paper = Color(0xFFF5F0E6);
  static const paperDeep = Color(0xFFEBE3D3);
  static const card = Color(0xFFFFFCF6);

  // Tinta
  static const ink = Color(0xFF1D1B18);
  static const inkSoft = Color(0xFF5E5A52);
  static const inkFaint = Color(0xFF9A948A);
  static const line = Color(0xFFDDD4C4);

  // Acentos
  static const tomato = Color(0xFFE2512B);
  static const tomatoSoft = Color(0xFFF7D9CC);
  static const moss = Color(0xFF2F6B4F);
  static const mossSoft = Color(0xFFD6E6DA);
  static const mustard = Color(0xFFE0A526);
  static const mustardSoft = Color(0xFFF6E5BC);

  /// Colores disponibles para categorías (tonos tierra, nada neón).
  static const categoryPalette = <Color>[
    Color(0xFFE2512B), // tomate
    Color(0xFF3A6EA5), // azul tinta
    Color(0xFF2F6B4F), // musgo
    Color(0xFFE0A526), // mostaza
    Color(0xFFC2416B), // frambuesa
    Color(0xFF6B4FA0), // ciruela
    Color(0xFF2B8C8C), // petróleo
    Color(0xFF8A8173), // piedra
  ];
}
