import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;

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

  /// Downloads [imageUrl] and adds a white margin with rounded corners.
  Future<Uint8List?> _buildRoundedThumbnail(String imageUrl) async {
    try {
      final res = await _client.get(Uri.parse(imageUrl));
      if (res.statusCode != 200) return null;

      final src = img.decodeImage(res.bodyBytes);
      if (src == null) return null;

      final pad = math.max(12, (math.max(src.width, src.height) * 0.1).round());
      final outW = src.width + pad * 2;
      final outH = src.height + pad * 2;
      final radius = math.max(12, (math.min(outW, outH) * 0.08).round());

      final canvas = img.Image(width: outW, height: outH, numChannels: 4);
      img.fill(canvas, color: img.ColorRgba8(255, 255, 255, 255));
      img.compositeImage(canvas, src, dstX: pad, dstY: pad);

      final r2 = radius * radius;
      for (var y = 0; y < outH; y++) {
        for (var x = 0; x < outW; x++) {
          final dx = x < radius
              ? radius - x
              : (x >= outW - radius ? x - (outW - radius - 1) : 0);
          final dy = y < radius
              ? radius - y
              : (y >= outH - radius ? y - (outH - radius - 1) : 0);
          if (dx > 0 && dy > 0 && (dx * dx + dy * dy) > r2) {
            canvas.setPixelRgba(x, y, 0, 0, 0, 0);
          }
        }
      }

      return Uint8List.fromList(img.encodePng(canvas));
    } catch (_) {
      return null;
    }
  }

  /// Sends an embed notification for [part] (in-stock or out-of-stock debug).
  Future<void> notifyPart(SparePart part) async {
    final isAvailable = part.isAvailable;
    final hasRole = roleId != null && roleId!.isNotEmpty;
    final title = part.partName.isNotEmpty ? part.partName : 'Pièce IKEA';

    final processedImage = await _buildRoundedThumbnail(part.imageUrl);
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
      final response = await http.Response.fromStream(streamed);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(
          'Discord webhook returned ${response.statusCode}: ${response.body}',
        );
      }
      return;
    }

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
