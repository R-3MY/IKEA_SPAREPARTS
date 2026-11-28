/// Represents an IKEA spare part returned by the Ingka API.
class SparePart {
  final String itemId;
  final String partName;
  final String partDescription;
  final int stock;
  final String status;

  const SparePart({
    required this.itemId,
    required this.partName,
    required this.partDescription,
    required this.stock,
    required this.status,
  });

  bool get isAvailable => status == 'AVAILABLE' && stock > 0;

  String get imageUrl =>
      'https://www.ikea.com/global/assets/customer-service/returns-claims/spareparts/images/$itemId.png';

  factory SparePart.fromJson(Map<String, dynamic> json) {
    return SparePart(
      itemId: json['itemId'] as String? ?? '',
      partName: json['partName'] as String? ?? '',
      partDescription: (json['partDescription'] as String? ?? '')
          .replaceAll('\r\n', '\n')
          .trim(),
      stock: (json['stock'] as num?)?.toInt() ?? 0,
      status: json['status'] as String? ?? 'UNKNOWN',
    );
  }
}
