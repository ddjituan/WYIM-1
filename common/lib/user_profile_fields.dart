import 'dart:convert';

import 'package:nim_core_v2/nim_core.dart';

/// 用户资料自定义字段映射：
/// - [NIMUserInfo.email]：企业号
/// - [NIMUserInfo.birthday]：余额
/// - [NIMUserInfo.mobile]：账号等级，格式为 `1000000000` + 等级
/// - [NIMUserInfo.gender]：账号类型（0=系统号 1=内部号 2=普通号）
/// - [NIMUserInfo.sign]：已释放，不再使用
/// - [NIMUserInfo.serverExtension]：扩展 JSON，见 [UserProfileExtension]
class UserProfileExtension {
  const UserProfileExtension({
    this.proxyIp,
    this.loginIp,
    this.loginLoc,
    this.offlineTs = 0,
  });

  const UserProfileExtension.empty() : this();

  final String? proxyIp;
  final String? loginIp;
  final String? loginLoc;
  final int offlineTs;

  factory UserProfileExtension.fromJson(Map<String, dynamic> json) {
    return UserProfileExtension(
      proxyIp: _readString(json['proxy_ip']),
      loginIp: _readString(json['login_ip']),
      loginLoc: _readString(json['login_loc']),
      offlineTs: _readInt(json['offline_ts']),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      if (proxyIp != null) 'proxy_ip': proxyIp,
      if (loginIp != null) 'login_ip': loginIp,
      if (loginLoc != null) 'login_loc': loginLoc,
      if (offlineTs > 0) 'offline_ts': offlineTs,
    };
  }
}

class UserProfileProxyCredentials {
  const UserProfileProxyCredentials({
    required this.host,
    required this.port,
    this.username,
    this.password,
  });

  final String host;
  final int port;
  final String? username;
  final String? password;
}

class UserProfileFields {
  UserProfileFields._();

  static UserProfileExtension parseExtension(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return const UserProfileExtension.empty();
    }
    final trimmed = raw.trim();
    if (!trimmed.startsWith('{')) {
      return UserProfileExtension(proxyIp: trimmed);
    }
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is Map) {
        return UserProfileExtension.fromJson(
          decoded.cast<String, dynamic>(),
        );
      }
    } catch (_) {
      // ignore malformed extension
    }
    return const UserProfileExtension.empty();
  }

  static UserProfileExtension fromUser(NIMUserInfo user) {
    return parseExtension(user.serverExtension);
  }

  static String? balanceOf(NIMUserInfo user) {
    final value = user.birthday?.trim();
    if (value == null || value.isEmpty) {
      return null;
    }
    return value;
  }

  static String? loginLocationText(UserProfileExtension extension) {
    final ip = extension.loginIp?.trim();
    final loc = extension.loginLoc?.trim();
    if (ip != null && ip.isNotEmpty) {
      if (loc != null && loc.isNotEmpty) {
        return '$ip-$loc';
      }
      return ip;
    }
    if (loc != null && loc.isNotEmpty) {
      return loc;
    }
    return null;
  }

  static String? loginLocationOf(NIMUserInfo user) {
    return loginLocationText(fromUser(user));
  }

  static int offlineTimestampOf(NIMUserInfo user) {
    return fromUser(user).offlineTs;
  }

  static DateTime? offlineDateTimeOf(NIMUserInfo user) {
    final timestamp = offlineTimestampOf(user);
    if (timestamp <= 0) {
      return null;
    }
    return DateTime.fromMillisecondsSinceEpoch(timestamp * 1000);
  }

  static UserProfileProxyCredentials? parseProxyCredentials(String? proxyIp) {
    final raw = proxyIp?.trim();
    if (raw == null || raw.isEmpty) {
      return null;
    }

    final parts = raw.split('|');
    final hostPort = parts.first.split(':');
    if (hostPort.length != 2) {
      return null;
    }

    final host = hostPort[0].trim();
    final port = int.tryParse(hostPort[1].trim());
    if (host.isEmpty || port == null) {
      return null;
    }

    return UserProfileProxyCredentials(
      host: host,
      port: port,
      username: parts.length > 1 ? parts[1].trim() : null,
      password: parts.length > 2 ? parts[2].trim() : null,
    );
  }

  static UserProfileProxyCredentials? proxyCredentialsOf(NIMUserInfo user) {
    return parseProxyCredentials(fromUser(user).proxyIp);
  }
}

String? _readString(dynamic value) {
  if (value == null) {
    return null;
  }
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}

int _readInt(dynamic value) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  if (value is String) {
    return int.tryParse(value.trim()) ?? 0;
  }
  return 0;
}
