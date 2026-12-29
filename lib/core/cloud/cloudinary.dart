import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config/env.dart';

class CloudinaryException implements Exception {
  const CloudinaryException(this.message);
  final String message;

  @override
  String toString() => 'CloudinaryException: $message';
}

/// Fotos de recibos en Cloudinary.
///
/// Se usa **subida sin firma** (unsigned upload preset): la app solo conoce
/// el nombre de la nube y el preset, que son públicos. El API secret nunca
/// está en la app ni en GitHub.
abstract final class Cloudinary {
  static bool get enabled =>
      Env.cloudinaryCloudName.isNotEmpty &&
      Env.cloudinaryUploadPreset.isNotEmpty;

  /// Sube una imagen y devuelve su URL pública (https).
  static Future<String> uploadImage(
    Uint8List bytes, {
    required String fileName,
    required String folder,
    http.Client? client,
  }) async {
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/${Env.cloudinaryCloudName}/image/upload',
    );
    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = Env.cloudinaryUploadPreset
      ..fields['folder'] = folder
      ..files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: fileName),
      );
    final c = client ?? http.Client();
    try {
      final streamed = await c
          .send(request)
          .timeout(const Duration(seconds: 40));
      final res = await http.Response.fromStream(streamed);
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode != 200) {
        final error = body['error'] as Map<String, dynamic>?;
        throw CloudinaryException(
          (error?['message'] as String?) ?? 'HTTP ${res.statusCode}',
        );
      }
      return body['secure_url'] as String;
    } finally {
      if (client == null) c.close();
    }
  }

  static bool isCloudinaryUrl(String url) =>
      url.startsWith('https://res.cloudinary.com/');

  /// Versión optimizada para mostrar: máximo 1200 px, calidad y formato
  /// automáticos (transformación en la URL de Cloudinary).
  static String optimized(String url) => isCloudinaryUrl(url)
      ? url.replaceFirst(
          '/image/upload/',
          '/image/upload/c_limit,w_1200,q_auto,f_auto/',
        )
      : url;
}
