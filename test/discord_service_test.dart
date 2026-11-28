import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ikea_spareparts/models/spare_part.dart';
import 'package:ikea_spareparts/services/discord_service.dart';
import 'package:ikea_spareparts/services/image_service.dart';
import 'package:image/image.dart' as img;
import 'package:test/test.dart';

void main() {
  const availablePart = SparePart(
    itemId: '10114315',
    partName: 'SLEEVE',
    partDescription: 'Desc',
    stock: 10,
    status: 'AVAILABLE',
  );

  group('ImageService', () {
    test('adds white padding and returns PNG bytes', () {
      final raw = img.Image(width: 20, height: 20);
      final inputBytes = Uint8List.fromList(img.encodePng(raw));

      final output = const ImageService().addRoundedWhitePadding(inputBytes);
      expect(output, isNotNull);

      final decoded = img.decodePng(output!);
      expect(decoded, isNotNull);
      expect(decoded!.width, greaterThan(20));
      expect(decoded.height, greaterThan(20));
    });

    test('returns null for invalid image bytes', () {
      final output = const ImageService().addRoundedWhitePadding(
        Uint8List.fromList([1, 2, 3, 4]),
      );
      expect(output, isNull);
    });
  });

  group('DiscordService', () {
    test('falls back to JSON POST when image download fails', () async {
      Map<String, dynamic>? sentBody;

      final client = MockClient((request) async {
        if (request.method == 'GET') {
          return http.Response('Not Found', 404);
        }
        sentBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response('', 204);
      });

      final service = DiscordService(
        webhookUrl: 'https://discord.com/api/webhooks/1/2',
        roleId: '999',
        client: client,
      );

      await service.notifyPart(availablePart);

      expect(sentBody, isNotNull);
      expect(sentBody!['content'], '<@&999>');
      expect(sentBody!['allowed_mentions'], {
        'roles': ['999'],
      });
      final embeds = sentBody!['embeds'] as List<dynamic>;
      final embed = embeds.first as Map<String, dynamic>;
      expect(embed['title'], 'SLEEVE');
      expect((embed['thumbnail'] as Map<String, dynamic>)['url'],
          availablePart.imageUrl);
    });

    test('sends multipart request with attachment when image download succeeds',
        () async {
      final raw = img.Image(width: 20, height: 20);
      final pngBytes = Uint8List.fromList(img.encodePng(raw));
      String? sentContentType;
      String? sentBody;

      final client = MockClient((request) async {
        if (request.method == 'GET') {
          return http.Response.bytes(pngBytes, 200);
        }
        sentContentType = request.headers['content-type'];
        sentBody = utf8.decode(request.bodyBytes, allowMalformed: true);
        return http.Response('', 204);
      });

      final service = DiscordService(
        webhookUrl: 'https://discord.com/api/webhooks/1/2',
        client: client,
      );

      await service.notifyPart(availablePart);
      service.close();

      expect(sentContentType, contains('multipart/form-data'));
      expect(sentBody, contains('attachment://10114315.png'));
    });

    test(
        'falls back to JSON POST when image download throws and uses out-of-stock color',
        () async {
      Map<String, dynamic>? sentBody;
      const outOfStockPart = SparePart(
        itemId: '10114318',
        partName: '',
        partDescription: '',
        stock: 0,
        status: 'OUT_OF_STOCK',
      );

      final client = MockClient((request) async {
        if (request.method == 'GET') {
          throw Exception('Network error');
        }
        sentBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response('', 204);
      });

      final service = DiscordService(
        webhookUrl: 'https://discord.com/api/webhooks/1/2',
        client: client,
      );

      await service.notifyPart(outOfStockPart);
      final embed = (sentBody!['embeds'] as List).first as Map<String, dynamic>;
      expect(embed['title'], 'Pièce IKEA');
      expect(embed['color'], 0xE74C3C);
    });

    test('uses default http.Client when none is provided', () {
      final service = DiscordService(
        webhookUrl: 'https://discord.com/api/webhooks/1/2',
      );
      expect(service.close, returnsNormally);
    });

    test('throws when webhook returns error', () async {
      final client = MockClient((request) async {
        if (request.method == 'GET') return http.Response('', 404);
        return http.Response('Server Error', 500);
      });

      final service = DiscordService(
        webhookUrl: 'https://discord.com/api/webhooks/1/2',
        client: client,
      );

      expect(
        () => service.notifyPart(availablePart),
        throwsA(isA<Exception>()),
      );
    });
  });
}
