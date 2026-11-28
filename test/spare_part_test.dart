import 'package:ikea_spareparts/models/spare_part.dart';
import 'package:test/test.dart';

void main() {
  group('SparePart', () {
    test('parses available part and builds imageUrl', () {
      final part = SparePart.fromJson({
        'itemId': '10114315',
        'partName': 'SLEEVE SNAP FL ø5.5x7.6 BL S5',
        'partDescription': 'Line 1\r\nLine 2',
        'stock': 110,
        'status': 'AVAILABLE',
      });

      expect(part.itemId, '10114315');
      expect(part.partName, 'SLEEVE SNAP FL ø5.5x7.6 BL S5');
      expect(part.partDescription, 'Line 1\nLine 2');
      expect(part.stock, 110);
      expect(part.status, 'AVAILABLE');
      expect(part.isAvailable, isTrue);
      expect(
        part.imageUrl,
        'https://www.ikea.com/global/assets/customer-service/returns-claims/spareparts/images/10114315.png',
      );
    });

    test('marks out-of-stock part as unavailable', () {
      final part = SparePart.fromJson({
        'itemId': '10114318',
        'partName': 'BRACKET',
        'partDescription': '',
        'stock': 0,
        'status': 'OUT_OF_STOCK',
      });

      expect(part.isAvailable, isFalse);
    });
  });
}
