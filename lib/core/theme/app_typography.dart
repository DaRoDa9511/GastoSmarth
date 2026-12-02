import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Tipografía:
/// - Bricolage Grotesque para títulos (carácter propio).
/// - DM Sans para el cuerpo (legible).
/// - IBM Plex Mono para montos, como una impresora de recibos.
abstract final class AppTypography {
  static TextStyle display({double size = 32, Color color = AppColors.ink}) =>
      GoogleFonts.bricolageGrotesque(
        fontSize: size,
        fontWeight: FontWeight.w700,
        height: 1.05,
        letterSpacing: -0.8,
        color: color,
      );

  static TextStyle title({double size = 20, Color color = AppColors.ink}) =>
      GoogleFonts.bricolageGrotesque(
        fontSize: size,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
        color: color,
      );

  static TextStyle money({
    double size = 16,
    Color color = AppColors.ink,
    FontWeight weight = FontWeight.w600,
  }) =>
      GoogleFonts.ibmPlexMono(
        fontSize: size,
        fontWeight: weight,
        letterSpacing: -0.4,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  /// Etiquetas pequeñas en mayúsculas, estilo encabezado de recibo.
  static TextStyle label({Color color = AppColors.inkSoft}) =>
      GoogleFonts.ibmPlexMono(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        letterSpacing: 1.4,
        color: color,
      );

  static TextTheme textTheme() {
    final base = GoogleFonts.dmSansTextTheme().apply(
      bodyColor: AppColors.ink,
      displayColor: AppColors.ink,
    );
    return base.copyWith(
      displayLarge: display(size: 44),
      displayMedium: display(size: 36),
      displaySmall: display(size: 30),
      headlineMedium: title(size: 26),
      headlineSmall: title(size: 22),
      titleLarge: title(size: 20),
      titleMedium: GoogleFonts.dmSans(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ),
      bodyLarge: GoogleFonts.dmSans(fontSize: 16, color: AppColors.ink),
      bodyMedium: GoogleFonts.dmSans(fontSize: 14, color: AppColors.ink),
      bodySmall: GoogleFonts.dmSans(fontSize: 12, color: AppColors.inkSoft),
    );
  }
}
