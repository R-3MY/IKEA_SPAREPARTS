import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ikea_spareparts/services/ikea_api_service.dart';
import 'package:test/test.dart';

void main() {
  group('IkeaApiService', () {
    test('returns SparePart on HTTP 202', () async {
      final client = MockClient((request) async {
        expect(
          request.url.toString(),
          'https://api.prod.apo.ingka.com/search/family/10114315',
        );
        return http.Response(
          jsonEncode([
            {
              'itemId': '10114315',
              'partName': 'SLEEVE',
              'partDescription': 'Desc',
              'stock': 10,
              'status': 'AVAILABLE',
            },
          ]),
          202,
        );
      });

      final service = IkeaApiService(client: client);
      final part = await service.fetchPart('10114315');

      expect(part, isNotNull);
      expect(part!.itemId, '10114315');
      expect(part.isAvailable, isTrue);
    });

    test('returns null on empty list', () async {
      final client = MockClient((_) async => http.Response('[]', 200));
      final service = IkeaApiService(client: client);

      expect(await service.fetchPart('00000000'), isNull);
      service.close();
    });

    test('returns null when response is not a list or element is not a map',
        () async {
      final nonListClient = MockClient((_) async => http.Response('{}', 200));
      expect(
          await IkeaApiService(client: nonListClient).fetchPart('1'), isNull);

      final nonMapClient =
          MockClient((_) async => http.Response('["bad"]', 200));
      expect(await IkeaApiService(client: nonMapClient).fetchPart('1'), isNull);
    });

    test('throws on non-200/202 status code', () async {
      final client = MockClient((_) async => http.Response('Bad Request', 400));
      final service = IkeaApiService(client: client);

      expect(
        () => service.fetchPart('10114318'),
        throwsA(isA<Exception>()),
      );
    });
  });
}
