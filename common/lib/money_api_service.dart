import 'dart:convert';

import 'package:nim_core_v2/nim_core.dart';

import 'package:common/error_code.dart';

/// 红包/转账业务 API，通过更新用户资料扩展字段调用服务端。
class MoneyApiService {
  MoneyApiService._();

  static const int success = 20000;

  static const String redPacketTypePersonal = 'personal';
  static const String redPacketTypeGroupLucky = 'group_lucky';
  static const String redPacketTypeGroupNormal = 'group_normal';
  static const String redPacketTypeGroupExclusive = 'group_exclusive';

  static const String transferTypePersonal = 'personal';
  static const String transferTypeGroup = 'group';

  static Future<int> _invoke(Map<String, dynamic> extension) async {
    final params = NIMUserUpdateParam(serverExtension: jsonEncode(extension));
    final result = await NimCore.instance.userService.updateSelfUserProfile(
      params,
    );
    return result.code;
  }

  /// 发红包
  static Future<int> sendRedPacket(Map<String, dynamic> params) {
    return _invoke(<String, dynamic>{'action': 'send_red_packet', ...params});
  }

  /// 抢红包
  static Future<int> grabRedPacket(String tradeNo) {
    return _invoke(<String, dynamic>{
      'action': 'grab_red_packet',
      'trade_no': tradeNo,
    });
  }

  /// 发起转账
  static Future<int> sendTransfer(Map<String, dynamic> params) {
    return _invoke(<String, dynamic>{'action': 'send_transfer', ...params});
  }

  /// 接收转账
  static Future<int> receiveTransfer(String tradeNo) {
    return _invoke(<String, dynamic>{
      'action': 'receive_transfer',
      'trade_no': tradeNo,
    });
  }

  /// 退还转账
  static Future<int> rejectTransfer(String tradeNo) {
    return _invoke(<String, dynamic>{
      'action': 'reject_transfer',
      'trade_no': tradeNo,
    });
  }

  /// 从自定义消息 attachment.raw 中读取 trade_no。
  static String? resolveTradeNo(NIMMessage message) {
    return resolveTradeNoFromRaw(_readAttachmentRaw(message));
  }

  static String? resolveTradeNoFromRaw(String? raw) {
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        return null;
      }
      final tradeNo = decoded['trade_no']?.toString();
      if (tradeNo != null && tradeNo.isNotEmpty) {
        return tradeNo;
      }
    } catch (_) {
      // ignore malformed attachment
    }
    return null;
  }

  static String? _readAttachmentRaw(NIMMessage message) {
    try {
      return message.attachment?.raw;
    } catch (_) {
      return null;
    }
  }

  static String messageForCode(int code, {String? locale, String? fallback}) {
    const Map<int, String> overrides = <int, String>{
      // send_red_packet
      20001: '红包类型非法',
      20002: '群号非法或不存在',
      20003: '接收人非法或不存在',
      20004: '红包金额格式非法',
      20005: '红包数量格式非法',
      20006: '红包数量超限',
      20007: '祝福语字符数超限',
      20008: '余额不足',
      20009: '非法操作',
      // grab_red_packet
      // 20001: '红包不存在',
      // 20002: '红包已抢完',
      // 20003: '红包已过期',
    };

    if (overrides.containsKey(code)) {
      return overrides[code]!;
    }

    try {
      return ErrorCode.message(code, locale: locale, fallback: fallback);
    } catch (_) {
      return fallback ?? '操作失败($code)';
    }
  }

  static String grabRedPacketMessageForCode(int code, {String? locale}) {
    switch (code) {
      case success:
        return '抢包成功';
      case 20001:
        return '红包不存在';
      case 20002:
        return '红包已抢完';
      case 20003:
        return '红包已过期';
      case 20009:
        return '非法操作';
      default:
        return messageForCode(code, locale: locale);
    }
  }

  static String transferActionMessageForCode(
    int code, {
    required bool isReject,
    String? locale,
  }) {
    if (code == success) {
      return isReject ? '已退还' : '收款成功';
    }
    switch (code) {
      case 20001:
        return '转账不存在';
      case 20002:
        return '已接收';
      case 20003:
        return '已退还';
      case 20004:
        return '已过期';
      case 20009:
        return '非法操作';
      default:
        return messageForCode(code, locale: locale);
    }
  }

  static String sendTransferMessageForCode(int code, {String? locale}) {
    if (code == success) {
      return '转账已发送';
    }
    switch (code) {
      case 20001:
        return '转账类型非法';
      case 20002:
        return '接收人非法或不存在';
      case 20003:
        return '群号非法或不存在';
      case 20004:
        return '转账金额格式非法';
      case 20005:
        return '备注字符数超限';
      case 20006:
        return '余额不足';
      case 20009:
        return '非法操作';
      default:
        return messageForCode(code, locale: locale);
    }
  }

  static String sendRedPacketMessageForCode(int code, {String? locale}) {
    if (code == success) {
      return '红包已发送';
    }
    return messageForCode(code, locale: locale);
  }
}
