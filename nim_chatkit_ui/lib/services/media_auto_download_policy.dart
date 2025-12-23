import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:nim_chatkit_ui/services/media_settings_service.dart';
import 'package:nim_core_v2/nim_core.dart';

class MediaAutoDownloadPolicy {
  static const int _wifiLimitBytes = 10 * 1024 * 1024;
  static const int _mobileLimitBytes = 3 * 1024 * 1024;

  static bool _isMobilePlatform() {
    if (kIsWeb) {
      return false;
    }
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  static ConnectivityResult _resolveConnectivity(dynamic raw) {
    if (raw is List<ConnectivityResult>) {
      if (raw.contains(ConnectivityResult.wifi)) {
        return ConnectivityResult.wifi;
      }
      if (raw.contains(ConnectivityResult.ethernet)) {
        return ConnectivityResult.ethernet;
      }
      if (raw.contains(ConnectivityResult.mobile)) {
        return ConnectivityResult.mobile;
      }
      return raw.isNotEmpty ? raw.first : ConnectivityResult.none;
    }
    if (raw is ConnectivityResult) {
      return raw;
    }
    return ConnectivityResult.none;
  }

  static int? _attachmentSizeBytes(NIMMessageAttachment attachment) {
    try {
      final dynamic candidate = attachment;
      final dynamic sizeCandidate =
          candidate.size ?? candidate.fileSize ?? candidate.dataSize;
      if (sizeCandidate is int) {
        return sizeCandidate;
      }
      if (sizeCandidate is num) {
        return sizeCandidate.toInt();
      }
    } catch (_) {
      // Swallow reflection failures; we fall back to null.
    }
    return null;
  }

  static Future<bool> shouldAutoDownload({
    required MediaSettings settings,
    required NIMMessageAttachment attachment,
  }) async {
    if (!settings.autoDownload) {
      return false;
    }

    if (!_isMobilePlatform()) {
      return true;
    }

    final connectivity = _resolveConnectivity(
      await Connectivity().checkConnectivity(),
    );
    final sizeBytes = _attachmentSizeBytes(attachment);

    if (connectivity == ConnectivityResult.mobile) {
      if (sizeBytes == null) {
        return false;
      }
      return sizeBytes <= _mobileLimitBytes;
    }

    if (connectivity == ConnectivityResult.wifi ||
        connectivity == ConnectivityResult.ethernet) {
      if (sizeBytes == null) {
        return true;
      }
      return sizeBytes <= _wifiLimitBytes;
    }

    return false;
  }
}
