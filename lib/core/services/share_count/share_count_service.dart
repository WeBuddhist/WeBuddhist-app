import 'package:flutter/foundation.dart';
import 'package:flutter_pecha/core/analytics/share_analytics.dart';
import 'package:flutter_pecha/core/di/core_providers.dart';
import 'package:flutter_pecha/core/services/share_count/share_count_remote_datasource.dart';
import 'package:flutter_pecha/core/utils/app_logger.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Reads and records share counts. Failures are logged and come back as
/// null: a count must never break the share it describes.
class ShareCountService {
  ShareCountService({required ShareCountRemoteDatasource remoteDatasource})
    : _remote = remoteDatasource;

  final ShareCountRemoteDatasource _remote;
  final _logger = AppLogger('ShareCountService');

  /// The backend's limit on `channel`.
  static const _maxChannelLength = 255;

  Future<int?> fetchCount(ShareSurface surface, String contentId) async {
    try {
      return await _remote.fetchCount(surface, contentId);
    } catch (e, stackTrace) {
      _logger.warning('Failed to load share count', e, stackTrace);
      return null;
    }
  }

  /// Records one confirmed share and returns the new count. [channel] is the
  /// app the share sheet reported.
  Future<int?> trackShare(
    ShareSurface surface,
    String contentId, {
    String? format,
    String? channel,
  }) async {
    try {
      return await _remote.trackShare(
        surface,
        contentId,
        format: format,
        platform: _platform,
        channel: _cleanChannel(channel),
      );
    } catch (e, stackTrace) {
      _logger.warning('Failed to record share', e, stackTrace);
      return null;
    }
  }

  static String? get _platform {
    if (kIsWeb) return 'web';
    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS => 'ios',
      TargetPlatform.android => 'android',
      _ => null,
    };
  }

  static String? _cleanChannel(String? channel) {
    final trimmed = channel?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    return trimmed.length > _maxChannelLength
        ? trimmed.substring(0, _maxChannelLength)
        : trimmed;
  }
}

final shareCountServiceProvider = Provider<ShareCountService>((ref) {
  return ShareCountService(
    remoteDatasource: ShareCountRemoteDatasource(dio: ref.watch(dioProvider)),
  );
});
