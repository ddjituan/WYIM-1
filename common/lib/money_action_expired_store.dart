import 'package:flutter/foundation.dart';

/// 抢红包 / 收款时后端返回过期码后的本地标记（消息附件可能尚未更新）。
class MoneyActionExpiredStore {
  MoneyActionExpiredStore._();

  static final MoneyActionExpiredStore instance = MoneyActionExpiredStore._();

  final ValueNotifier<int> revision = ValueNotifier<int>(0);
  final Set<String> _redPacketKeys = <String>{};
  final Set<String> _transferKeys = <String>{};

  void _notify() {
    revision.value = revision.value + 1;
  }

  void markRedPacket(String? key) {
    if (key == null || key.isEmpty) {
      return;
    }
    if (_redPacketKeys.add(key)) {
      _notify();
    }
  }

  void markTransfer(String? tradeNo) {
    if (tradeNo == null || tradeNo.isEmpty) {
      return;
    }
    if (_transferKeys.add(tradeNo)) {
      _notify();
    }
  }

  bool isRedPacketExpired(String? key) {
    if (key == null || key.isEmpty) {
      return false;
    }
    return _redPacketKeys.contains(key);
  }

  bool isTransferExpired(String? tradeNo) {
    if (tradeNo == null || tradeNo.isEmpty) {
      return false;
    }
    return _transferKeys.contains(tradeNo);
  }
}
