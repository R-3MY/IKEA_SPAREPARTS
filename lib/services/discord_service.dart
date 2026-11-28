import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../models/spare_part.dart';
import 'image_service.dart';

/// Sends stock alert notifications to a Discord webhook.
class DiscordService {
  final String webhookUrl;
  final String? roleId;
  final http.Client _client;
  final ImageService _imageService;

  DiscordService({
    required this.webhookUrl,
    this.roleId,
    http.Client? client,
    ImageService? imageService,
  })  : _client = client ?? http.Client(),
        _imageService = imageService ?? const ImageService();

  Future<Uint8List?> _fetchRoundedThumbnail(String imageUrl) async {
    try {
      final res = await _client.get(Uri.parse(imageUrl));
      if (res.statusCode != 200) return null;
      return _imageService.addRoundedWhitePadding(res.bodyBytes);
    } catch (_) {
      return null;
    }
  }

  void _assertSuccess(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Discord webhook returned ${response.statusCode}: ${response.body}',
      );
    }
  }

  /// Sends an embed notification for [part] (in-stock or out-of-stock debug).
  Future<void> notifyPart(SparePart part) async {
    final isAvailable = part.isAvailable;
    final hasRole = roleId != null && roleId!.isNotEmpty;
    final title = part.partName.isNotEmpty ? part.partName : 'Pièce IKEA';

    final processedImage = await _fetchRoundedThumbnail(part.imageUrl);
    final filename = '${part.itemId}.png';
    final thumbnailUrl =
        processedImage != null ? 'attachment://$filename' : part.imageUrl;

    final payload = <String, dynamic>{
      if (hasRole) 'content': '<@&$roleId>',
      if (hasRole)
        'allowed_mentions': {
          'roles': [roleId],
        },
      'embeds': [
        {
          'title': title,
          'color': isAvailable ? 0x0058A3 : 0xE74C3C,
          'thumbnail': {'url': thumbnailUrl},
          'fields': [
            {
              'name': 'Référence',
              'value': part.itemId,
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

    if (processedImage != null) {
      final request = http.MultipartRequest('POST', Uri.parse(webhookUrl))
        ..fields['payload_json'] = jsonEncode(payload)
        ..files.add(
          http.MultipartFile.fromBytes(
            'files[0]',
            processedImage,
            filename: filename,
          ),
        );

      final streamed = await _client.send(request);
      _assertSuccess(await http.Response.fromStream(streamed));
      return;
    }

    final response = await _client.post(
      Uri.parse(webhookUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );
    _assertSuccess(response);
  }

  void close() => _client.close();
}
