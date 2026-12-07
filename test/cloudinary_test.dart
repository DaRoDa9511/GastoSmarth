import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gastosmart/core/cloud/cloudinary.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('Cloudinary', () {
    test('sube sin firma (preset) y devuelve la URL segura', () async {
      late http.BaseRequest sent;
      late String body;
      final client = MockClient.streaming((request, stream) async {
        sent = request;
        body = await stream.bytesToString();
        return http.StreamedResponse(
          Stream.value(
            utf8.encode(
              jsonEncode({
                'secure_url':
                    'https://res.cloudinary.com/demo/image/upload/v1/gastosmart/u1/abc.jpg',
              }),
            ),
          ),
          200,
        );
      });

      final url = await Cloudinary.uploadImage(
        Uint8List.fromList([1, 2, 3]),
        fileName: 'recibo.jpg',
        folder: 'gastosmart/u1',
        client: client,
      );

      expect(url, startsWith('https://res.cloudinary.com/'));
      expect(sent.method, 'POST');
      expect(sent.url.path, endsWith('/image/upload'));
      expect(body, contains('name="upload_preset"'));
      expect(body, contains('gastosmart/u1'));
      // Nunca se envía el API secret ni una firma.
      expect(body, isNot(contains('api_secret')));
      expect(body, isNot(contains('signature')));
    });

    test('error de Cloudinary se convierte en CloudinaryException', () async {
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'error': {'message': 'Upload preset not found'},
          }),
          400,
        ),
      );
      expect(
        () => Cloudinary.uploadImage(
          Uint8List(1),
          fileName: 'x.jpg',
          folder: 'f',
          client: client,
        ),
        throwsA(
          isA<CloudinaryException>().having(
            (e) => e.message,
            'message',
            'Upload preset not found',
          ),
        ),
      );
    });

    test('optimized agrega transformación solo a URLs de Cloudinary', () {
      const cloud =
          'https://res.cloudinary.com/demo/image/upload/v1/gastosmart/a.jpg';
      expect(
        Cloudinary.optimized(cloud),
        'https://res.cloudinary.com/demo/image/upload/c_limit,w_1200,q_auto,f_auto/v1/gastosmart/a.jpg',
      );
      const other = 'https://example.com/a.jpg';
      expect(Cloudinary.optimized(other), other);
    });
  });
}
