import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/spare_part.dart';

/// Sends stock alert notifications to a Discord webhook.
class DiscordService {
  final String webhookUrl;
  final String? roleId;
  final http.Client _client;

  DiscordService({
    required this.webhookUrl,
    this.roleId,
    http.Client? client,
  }) : _client = client ?? http.Client();

  /// Sends an embed notification for [part] (in-stock or out-of-stock debug).
  Future<void> notifyPart(SparePart part) async {
    final isAvailable = part.isAvailable;
    final mention =
        isAvailable && roleId != null && roleId!.isNotEmpty ? '<@&$roleId> ' : '';

    final content = isAvailable
        ? '$mention**Pièce IKEA en stock !**'
        : '**[DEBUG] Pièce IKEA hors stock**';

    final payload = <String, dynamic>{
      'content': content,
      'embeds': [
        {
          'title': '${part.partName} (${part.itemId})',
          'description': part.partDescription.isNotEmpty
              ? part.partDescription
              : 'Aucune description disponible.',
          'color': isAvailable ? 0x0058A3 : 0xE74C3C,
          'thumbnail': {'url': part.imageUrl},
          'fields': [
            {
              'name': 'Référence',
              'value': '`#${part.itemId}`',
              'inline': true,
            },
            {
              'name': 'Stock',
              'value': '${part.stock}',
              'inline': true,
            },
            {
              'name': 'Statut',
              'value': part.status,
              'inline': true,
            },
          ],
          'timestamp': DateTime.now().toUtc().toIso8601String(),
        },
      ],
    };

    final response = await _client.post(
      Uri.parse(webhookUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Discord webhook returned ${response.statusCode}: ${response.body}',
      );
    }
  }

  void close() => _client.close();
}
