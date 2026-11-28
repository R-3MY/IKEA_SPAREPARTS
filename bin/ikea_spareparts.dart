import 'dart:async';
import 'dart:io';

import 'package:ikea_spareparts/services/discord_service.dart';
import 'package:ikea_spareparts/services/ikea_api_service.dart';

const int _defaultIntervalSeconds = 86400; // 1 day

/// Loads `.env` file if present, without overriding existing [Platform.environment].
Map<String, String> _loadEnv() {
  final env = Map<String, String>.from(Platform.environment);
  final dotEnvFile = File('.env');
  if (!dotEnvFile.existsSync()) return env;

  for (final rawLine in dotEnvFile.readAsLinesSync()) {
    final line = rawLine.trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    final sepIndex = line.indexOf('=');
    if (sepIndex <= 0) continue;
    final key = line.substring(0, sepIndex).trim();
    var value = line.substring(sepIndex + 1).trim();
    if ((value.startsWith('"') && value.endsWith('"')) ||
        (value.startsWith("'") && value.endsWith("'"))) {
      value = value.substring(1, value.length - 1);
    }
    env.putIfAbsent(key, () => value);
  }
  return env;
}

Future<void> main(List<String> args) async {
  final env = _loadEnv();

  final runOnce = args.contains('--once');
  final notifyAll = args.contains('--notify-all') ||
      args.contains('--debug') ||
      (env['NOTIFY_ALL']?.toLowerCase() == 'true');

  final rawPartIds = env['IKEA_PART_IDS'] ?? '';
  final partIds = rawPartIds
      .split(',')
      .map((id) => id.trim())
      .where((id) => id.isNotEmpty)
      .toList();

  if (partIds.isEmpty) {
    stderr.writeln('Error: IKEA_PART_IDS environment variable is required.');
    exit(1);
  }

  final webhookUrl = env['DISCORD_WEBHOOK_URL']?.trim() ?? '';
  if (webhookUrl.isEmpty) {
    stderr.writeln(
      'Error: DISCORD_WEBHOOK_URL environment variable is required.',
    );
    exit(1);
  }

  final roleId = env['DISCORD_ROLE_ID']?.trim();
  final intervalSeconds = runOnce
      ? 0
      : (int.tryParse(env['CHECK_INTERVAL_SECONDS'] ?? '') ??
          _defaultIntervalSeconds);

  final ikeaApi = IkeaApiService();
  final discord = DiscordService(webhookUrl: webhookUrl, roleId: roleId);
  final notifiedInStock = <String>{};

  var running = true;
  Completer<void>? sleepCompleter;

  void handleSignal(ProcessSignal signal) {
    stdout.writeln('Received $signal, shutting down...');
    running = false;
    if (sleepCompleter != null && !sleepCompleter.isCompleted) {
      sleepCompleter.complete();
    }
  }

  final sigintSub = ProcessSignal.sigint.watch().listen(handleSignal);
  final sigtermSub = ProcessSignal.sigterm.watch().listen(handleSignal);

  stdout.writeln(
    'Monitoring ${partIds.length} IKEA spare part(s): ${partIds.join(', ')}'
    '${notifyAll ? ' [NOTIFY_ALL/DEBUG]' : ''}',
  );

  while (running) {
    await _checkAllParts(
      partIds: partIds,
      ikeaApi: ikeaApi,
      discord: discord,
      notifiedInStock: notifiedInStock,
      notifyAll: notifyAll,
      isRunning: () => running,
    );

    if (intervalSeconds <= 0 || !running) {
      break;
    }

    sleepCompleter = Completer<void>();
    final timer = Timer(Duration(seconds: intervalSeconds), () {
      if (!sleepCompleter!.isCompleted) {
        sleepCompleter.complete();
      }
    });
    await sleepCompleter.future;
    timer.cancel();
  }

  await sigintSub.cancel();
  await sigtermSub.cancel();
  ikeaApi.close();
  discord.close();
}

Future<void> _checkAllParts({
  required List<String> partIds,
  required IkeaApiService ikeaApi,
  required DiscordService discord,
  required Set<String> notifiedInStock,
  required bool notifyAll,
  required bool Function() isRunning,
}) async {
  for (final partId in partIds) {
    if (!isRunning()) break;
    try {
      final part = await ikeaApi.fetchPart(partId);
      if (part == null) {
        stdout.writeln('[$partId] Not found.');
        continue;
      }

      stdout.writeln(
        '[$partId] ${part.partName} -> ${part.status} (stock: ${part.stock})',
      );

      if (part.isAvailable) {
        if (notifyAll || !notifiedInStock.contains(partId)) {
          await discord.notifyPart(part);
          notifiedInStock.add(partId);
          stdout.writeln('[$partId] Discord notification sent (in stock).');
        }
      } else {
        notifiedInStock.remove(partId);
        if (notifyAll) {
          await discord.notifyPart(part);
          stdout.writeln(
            '[$partId] Discord notification sent (debug: out of stock).',
          );
        }
      }
    } catch (e) {
      stderr.writeln('[$partId] Error: $e');
    }
  }
}
