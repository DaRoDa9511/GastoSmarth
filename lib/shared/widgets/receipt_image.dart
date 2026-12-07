import '../../core/cloud/cloudinary.dart';

import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:gastosmart/core/theme/app_icons.dart';

import '../../core/config/env.dart';
import '../../core/supabase/db_tables.dart';
import '../../core/supabase/supabase_client.dart';
import '../../core/theme/app_colors.dart';

/// Muestra la foto de un recibo.
///
/// - `blob:` / `http(s):` → imagen web (foto recién elegida en web).
/// - Ruta absoluta del dispositivo → archivo local (foto recién tomada).
/// - `<user_id>/<archivo>` → foto guardada en Supabase Storage, vía URL firmada.
class ReceiptImage extends StatelessWidget {
  const ReceiptImage({super.key, required this.path, this.fit = BoxFit.cover});

  final String path;
  final BoxFit fit;

  static bool isStoragePath(String path) =>
      !path.startsWith('blob:') &&
      !path.startsWith('http') &&
      !path.startsWith('/') &&
      !path.contains(':\\') &&
      !path.startsWith('file:') &&
      path.contains('/');

  @override
  Widget build(BuildContext context) {
    if (!Env.useMockData && isStoragePath(path)) {
      return _StorageImage(path: path, fit: fit, error: _error);
    }
    final isRemote = kIsWeb || path.startsWith('http');
    return isRemote
        ? Image.network(
            Cloudinary.optimized(path),
            fit: fit,
            errorBuilder: _error,
          )
        : Image.file(File(path), fit: fit, errorBuilder: _error);
  }

  static Widget _error(BuildContext context, Object error, StackTrace? stack) =>
      const ColoredBox(
        color: AppColors.paperDeep,
        child: Center(
          child: Icon(AppIcons.imageBroken, color: AppColors.inkFaint),
        ),
      );
}

class _StorageImage extends StatefulWidget {
  const _StorageImage({
    required this.path,
    required this.fit,
    required this.error,
  });

  final String path;
  final BoxFit fit;
  final ImageErrorWidgetBuilder error;

  @override
  State<_StorageImage> createState() => _StorageImageState();
}

class _StorageImageState extends State<_StorageImage> {
  // Las URLs firmadas se reutilizan mientras la app está abierta.
  static final _cache = <String, Future<String>>{};

  late Future<String> _url = _signed(widget.path);

  static Future<String> _signed(String path) => _cache.putIfAbsent(
    path,
    () => supabase.storage
        .from(Db.receiptsBucket)
        .createSignedUrl(path, 60 * 60)
        .catchError((Object e) {
          _cache.remove(path);
          throw e;
        }),
  );

  @override
  void didUpdateWidget(covariant _StorageImage old) {
    super.didUpdateWidget(old);
    if (old.path != widget.path) _url = _signed(widget.path);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _url,
      builder: (context, snap) {
        if (snap.hasError) return widget.error(context, snap.error!, null);
        if (!snap.hasData) {
          return const ColoredBox(
            color: AppColors.paperDeep,
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }
        return Image.network(
          snap.data!,
          fit: widget.fit,
          errorBuilder: widget.error,
        );
      },
    );
  }
}
