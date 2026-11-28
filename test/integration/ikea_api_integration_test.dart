@Tags(['integration'])
library;

import 'package:ikea_spareparts/services/ikea_api_service.dart';
import 'package:test/test.dart';

void main() {
  test('IKEA API returns valid SparePart contract for 10114318', () async {
    final service = IkeaApiService();
    try {
      final part = await service.fetchPart('10114318');
      expect(part, isNotNull);
      expect(part!.itemId, '10114318');
      expect(part.status, isNotEmpty);
    } finally {
      service.close();
    }
  });
}
