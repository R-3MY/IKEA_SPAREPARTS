import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/spare_part.dart';

/// Client for querying IKEA spare parts availability.
class IkeaApiService {
  static const String _baseUrl = 'https://api.prod.apo.ingka.com/search/family';
  final http.Client _client;

  IkeaApiService({http.Client? client}) : _client = client ?? http.Client();

  /// Fetches stock information for [itemId]. Returns null if not found or on error.
  Future<SparePart?> fetchPart(String itemId) async {
    final uri = Uri.parse('$_baseUrl/$itemId');
    final response = await _client.get(
      uri,
      headers: {
        'accept':
            'text/html,application/xhtml+xml,application/xml;q=0.9,image/jxl,image/avif,image/webp,image/apng,*/*;q=0.8',
        'accept-language': 'fr-FR,fr;q=0.9',
        'priority': 'u=0, i',
        'upgrade-insecure-requests': '1',
      },
    );

    if (response.statusCode != 200 && response.statusCode != 202) {
      throw Exception(
        'IKEA API returned ${response.statusCode} for part $itemId',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! List || decoded.isEmpty) {
      return null;
    }

    final first = decoded.first;
    if (first is! Map<String, dynamic>) {
      return null;
    }

    return SparePart.fromJson(first);
  }

  void close() => _client.close();
}
