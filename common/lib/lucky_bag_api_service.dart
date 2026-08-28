import 'dart:convert';

import 'package:common/error_code.dart';
import 'package:nim_core_v2/nim_core.dart';

/// 福袋业务 API：通过更新用户资料扩展字段调用服务端。
class LuckyBagApiService {
  LuckyBagApiService._();

  static const int success = 20000;

  static Future<int> _invoke(Map<String, dynamic> extension) async {
    final params = NIMUserUpdateParam(serverExtension: jsonEncode(extension));
    final result = await NimCore.instance.userService.updateSelfUserProfile(
      params,
    );
    return result.code;
  }

  /// 群主发福袋
  static Future<int> sendLuckyBag({
    required String teamId,
    required String prizeName,
    required int num,
    required int durationMinutes,
    required String joinCode,
    List<int>? limitLevels,
    List<String>? fixedWinners,
  }) {
    final payload = <String, dynamic>{
      'action': 'send_lucky_bag',
      'team_id': teamId,
      'prize_name': prizeName,
      'num': num,
      'duration': durationMinutes,
      'join_code': joinCode,
    };
    if (limitLevels != null && limitLevels.isNotEmpty) {
      payload['limit_level'] = limitLevels;
    }
    if (fixedWinners != null && fixedWinners.isNotEmpty) {
      payload['fixed_winners'] = fixedWinners;
    }
    print("ddd==${jsonEncode(payload)}");
    return _invoke(payload);
  }

  /// 参与福袋
  static Future<int> joinLuckyBag(String luckyBagId) {
    return _invoke(<String, dynamic>{
      'action': 'join_lucky_bag',
      'lucky_bag_id': luckyBagId,
    });
  }

  static String sendMessageForCode(int code, {String? locale}) {
    if (code == success) {
      return '福袋已发送';
    }
    switch (code) {
      case 20001:
        return '群号非法或不存在';
      case 20002:
        return '奖品名称字符数超出限制';
      case 20003:
        return '中奖人数格式不正确';
      case 20004:
        return '时长格式不正确';
      case 20005:
        return '有进行中的福袋';
      case 20006:
        return '参与条件非法';
      case 20007:
        return '内定账号非法';
      case 20009:
        return '非法操作';
      default:
        return _fallback(code, locale: locale);
    }
  }

  static String joinMessageForCode(int code, {String? locale}) {
    if (code == success) {
      return '已参与福袋';
    }
    switch (code) {
      case 20001:
        return '福袋不存在';
      case 20002:
        return '福袋已结束';
      case 20009:
        return '非法操作';
      default:
        return _fallback(code, locale: locale);
    }
  }

  static String _fallback(int code, {String? locale}) {
    try {
      return ErrorCode.message(code, locale: locale);
    } catch (_) {
      return '操作失败($code)';
    }
  }
}
