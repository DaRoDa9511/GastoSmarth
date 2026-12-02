import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:gastosmart/core/theme/app_icons.dart';

import '../../core/theme/app_colors.dart';

/// Muestra la foto de un recibo desde una ruta local (móvil) o blob (web).
/// Cuando se conecte Supabase, aquí se usará la URL firmada de Storage.
class ReceiptImage extends StatelessWidget {
  const ReceiptImage({
    super.key,
    required this.path,
    this.fit = BoxFit.cover,
  });

  final String path;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final isRemote = kIsWeb || path.startsWith('http');
    final image = isRemote
        ? Image.network(path, fit: fit, errorBuilder: _error)
        : Image.file(File(path), fit: fit, errorBuilder: _error);
    return image;
  }

  Widget _error(BuildContext context, Object error, StackTrace? stack) =>
      const ColoredBox(
        color: AppColors.paperDeep,
        child: Center(
          child: Icon(
            AppIcons.imageBroken,
            color: AppColors.inkFaint,
          ),
        ),
      );
}
