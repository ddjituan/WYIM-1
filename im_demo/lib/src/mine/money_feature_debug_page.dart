import 'dart:convert';
import 'dart:async';

import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit_ui/view/money/red_packet_send_page.dart';
import 'package:nim_chatkit_ui/view/money/transfer_send_page.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/item/chat_kit_message_money_item.dart';
import 'package:nim_core_v2/nim_core.dart';

class MoneyFeatureDebugPage extends StatefulWidget {
  const MoneyFeatureDebugPage({Key? key}) : super(key: key);

  @override
  State<MoneyFeatureDebugPage> createState() => _MoneyFeatureDebugPageState();
}

class _MoneyFeatureDebugPageState extends State<MoneyFeatureDebugPage> {
  final List<_DebugWireMessage> _events = <_DebugWireMessage>[];
  final List<String> _flowLogs = <String>[];

  bool _useRealApi = false;

  static const String _debugTeamId = 'debug_team_001';

  String get _selfAccount {
    final account = IMKitClient.account();
    if (account == null || account.isEmpty) {
      return 'debug_self';
    }
    return account;
  }

  String get _peerAccount => 'debug_peer';
  String get _peerDisplayName => '测试好友';

  void _append(_DebugWireMessage message) {
    setState(() {
      _events.insert(0, message);
    });
  }

  void _log(String text) {
    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    final ss = now.second.toString().padLeft(2, '0');
    setState(() {
      _flowLogs.insert(0, '[$hh:$mm:$ss] $text');
      if (_flowLogs.length > 100) {
        _flowLogs.removeRange(100, _flowLogs.length);
      }
    });
  }

  Future<void> _showLoading() async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 28, vertical: 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 14),
                Text('正在支付...'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _hideLoading() {
    if (mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }

  Future<void> _appendFromRoundtrip({
    required String command,
    required String customMessageKey,
    required String raw,
    required String fallbackSenderId,
    required int fallbackCreateTime,
    required bool isOutgoing,
    Future<int> Function()? apiCall,
  }) async {
    _log('客户端请求: $command');
    if (_useRealApi && apiCall != null) {
      await _showLoading();
      final code = await apiCall();
      _hideLoading();
      if (!mounted) {
        return;
      }
      _log('API 响应: responseCode=$code');
      if (code != MoneyApiService.success) {
        ChatToast.toast('API 失败: $code');
        return;
      }
      _log('API 成功，等待服务端下发消息（本地不追加模拟消息）');
      ChatToast.toast('API 调用成功，请在聊天中查看消息');
      return;
    }

    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) {
      return;
    }
    _log('本地模拟: $command 成功，追加消息');
    _append(
      _DebugWireMessage(
        customMessageKey: customMessageKey,
        raw: raw,
        fallbackSenderId: fallbackSenderId,
        fallbackCreateTime: fallbackCreateTime,
        isOutgoing: isOutgoing,
        debugMsgId: 'dbg_${DateTime.now().millisecondsSinceEpoch}',
      ),
    );
  }

  String _subTypeForMode(GroupRedPacketMode mode, {required bool isGroup}) {
    if (!isGroup) {
      return MoneyApiService.redPacketTypePersonal;
    }
    return switch (mode) {
      GroupRedPacketMode.luck => MoneyApiService.redPacketTypeGroupLucky,
      GroupRedPacketMode.normal => MoneyApiService.redPacketTypeGroupNormal,
      GroupRedPacketMode.exclusive =>
        MoneyApiService.redPacketTypeGroupExclusive,
    };
  }

  String _legacyModeForSubType(String subType) {
    return switch (subType) {
      MoneyApiService.redPacketTypeGroupLucky => 'luck',
      MoneyApiService.redPacketTypeGroupNormal => 'normal',
      MoneyApiService.redPacketTypeGroupExclusive => 'exclusive',
      _ => 'normal',
    };
  }

  void _simulateSendRedPacket({
    required bool fromSelf,
    required String subType,
    required int count,
    String? toUsername,
    String? teamId,
    String remark = '恭喜发财，大吉大利',
    String? amount,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final tradeNo = 'dbg_$now';
    final senderId = fromSelf ? _selfAccount : _peerAccount;
    final effectiveAmount = amount ?? (fromSelf ? '88.88' : '66.66');
    final effectiveCount =
        subType == MoneyApiService.redPacketTypeGroupExclusive ? 1 : count;

    final state = ChatRedPacketState(
      username: senderId,
      amount: effectiveAmount,
      remainAmount: effectiveAmount,
      num: effectiveCount,
      remainNum: effectiveCount,
      expiredTs: now + const Duration(hours: 24).inMilliseconds,
      subType: subType,
      teamId: teamId,
      toUsername: toUsername,
      remark: remark,
      mode: _legacyModeForSubType(subType),
      exclusiveReceiverId:
          subType == MoneyApiService.redPacketTypeGroupExclusive
              ? toUsername
              : null,
    );

    final params = <String, dynamic>{'type': subType};
    if (subType == MoneyApiService.redPacketTypePersonal) {
      params['to_username'] = toUsername ?? _peerAccount;
      params['amount'] = effectiveAmount;
    } else {
      params['team_id'] = teamId ?? _debugTeamId;
      if (subType == MoneyApiService.redPacketTypeGroupNormal) {
        params['single_amount'] =
            (double.parse(effectiveAmount) / effectiveCount).toStringAsFixed(2);
        params['num'] = effectiveCount;
      } else if (subType == MoneyApiService.redPacketTypeGroupExclusive) {
        params['to_username'] = toUsername;
        params['amount'] = effectiveAmount;
      } else {
        params['amount'] = effectiveAmount;
        params['num'] = effectiveCount;
      }
    }
    if (remark.isNotEmpty) {
      params['remark'] = remark;
    }

    final rawMap = state.toMap()..['trade_no'] = tradeNo;

    unawaited(
      _appendFromRoundtrip(
        command: 'send_red_packet',
        customMessageKey: kCustomMessageRedPacketKey,
        raw: jsonEncode(rawMap),
        fallbackSenderId: senderId,
        fallbackCreateTime: now,
        isOutgoing: fromSelf,
        apiCall: () => MoneyApiService.sendRedPacket(params),
      ),
    );
  }

  void _simulateSendTransfer({
    required bool fromSelf,
    String? amount,
    String remark = '测试转账',
    bool isGroup = false,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final tradeNo = 'dbg_$now';
    final senderId = fromSelf ? _selfAccount : _peerAccount;
    final receiverId = fromSelf ? _peerAccount : _selfAccount;
    final effectiveAmount = amount ?? (fromSelf ? '36.00' : '56.00');

    final raw = <String, dynamic>{
      'type': 'transfer',
      'sub_type': isGroup
          ? MoneyApiService.transferTypeGroup
          : MoneyApiService.transferTypePersonal,
      'username': senderId,
      'to_username': receiverId,
      'amount': effectiveAmount,
      'remark': remark,
      'expired_ts': now + const Duration(days: 1).inMilliseconds,
      'state': ChatMoneyMessage.transferStateCreated,
      'trade_no': tradeNo,
      if (isGroup) 'team_id': _debugTeamId,
    };

    final params = <String, dynamic>{
      'type': raw['sub_type'],
      'to_username': receiverId,
      'amount': effectiveAmount,
      if (remark.isNotEmpty) 'remark': remark,
      if (isGroup) 'team_id': _debugTeamId,
    };

    unawaited(
      _appendFromRoundtrip(
        command: 'send_transfer',
        customMessageKey: kCustomMessageTransferKey,
        raw: jsonEncode(raw),
        fallbackSenderId: senderId,
        fallbackCreateTime: now,
        isOutgoing: fromSelf,
        apiCall: () => MoneyApiService.sendTransfer(params),
      ),
    );
  }

  Future<void> _openRedPacketSendPage({required bool isGroup}) async {
    RedPacketSendDraft? captured;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => RedPacketSendPage(
          conversationId: isGroup ? _debugTeamId : _peerAccount,
          conversationType:
              isGroup ? NIMConversationType.team : NIMConversationType.p2p,
          onConfirmPay: (draft) async {
            captured = draft;
            return MoneyApiService.success;
          },
        ),
      ),
    );
    final draft = captured;
    if (draft == null || !mounted) {
      return;
    }

    final subType = _subTypeForMode(draft.mode, isGroup: isGroup);
    String? toUsername;
    if (!isGroup) {
      toUsername = _peerAccount;
    } else if (draft.mode == GroupRedPacketMode.exclusive) {
      toUsername = draft.exclusiveReceiverId ?? _selfAccount;
    }

    _simulateSendRedPacket(
      fromSelf: true,
      subType: subType,
      count: draft.packetCount,
      toUsername: toUsername,
      teamId: isGroup ? _debugTeamId : null,
      remark: draft.greeting,
      amount: draft.totalAmountText,
    );
  }

  Future<void> _openTransferSendPage() async {
    final draft = await Navigator.of(context).push<TransferSendDraft>(
      MaterialPageRoute<TransferSendDraft>(
        builder: (_) => TransferSendPage(
          conversationId: _peerAccount,
          conversationType: NIMConversationType.p2p,
          receiverId: _peerAccount,
          receiverName: _peerDisplayName,
          onConfirmPay: (draft) async {
            if (_useRealApi) {
              final params = <String, dynamic>{
                'type': MoneyApiService.transferTypePersonal,
                'to_username': _peerAccount,
                'amount': draft.amountText,
                if (draft.remark.isNotEmpty) 'remark': draft.remark,
              };
              return MoneyApiService.sendTransfer(params);
            }
            return MoneyApiService.success;
          },
        ),
      ),
    );
    if (draft == null || !mounted) {
      return;
    }
    if (!_useRealApi) {
      _simulateSendTransfer(
        fromSelf: true,
        amount: draft.amountText,
        remark: draft.remark,
      );
    }
  }

  Future<String?> _handleRedPacketGrab(
      int index, ChatMoneyMessage money) async {
    if (_useRealApi) {
      final tradeNo = money.tradeNo;
      if (tradeNo == null || tradeNo.isEmpty) {
        ChatToast.toast('消息无效，请稍后重试');
        return null;
      }
      _log('API 请求: grab_red_packet, trade_no=$tradeNo');
      await _showLoading();
      final code = await MoneyApiService.grabRedPacket(tradeNo);
      _hideLoading();
      if (!mounted) {
        return null;
      }
      _log('API 响应: responseCode=$code');
      if (code != MoneyApiService.success) {
        ChatToast.toast(MoneyApiService.grabRedPacketMessageForCode(code));
        return null;
      }
      ChatToast.toast('抢包成功');
      return _resolveRedPacketClaimAmount(money) ?? '';
    }

    return _consumeRedPacketLocally(index, money);
  }

  String? _resolveRedPacketClaimAmount(ChatMoneyMessage money) {
    final receivers = money.effectiveRedPacketState?.receivers ?? [];
    for (final receiver in receivers.reversed) {
      if (receiver.username == _selfAccount && receiver.bonus.isNotEmpty) {
        return receiver.bonus;
      }
    }

    try {
      final followup = money.buildFollowup(operatorId: _selfAccount);
      final updatedReceivers =
          followup.effectiveRedPacketState?.receivers ?? [];
      for (final receiver in updatedReceivers.reversed) {
        if (receiver.username == _selfAccount && receiver.bonus.isNotEmpty) {
          return receiver.bonus;
        }
      }
    } catch (_) {
      // ignore
    }
    return null;
  }

  Future<String?> _consumeRedPacketLocally(
    int index,
    ChatMoneyMessage money,
  ) async {
    ChatMoneyMessage next;
    try {
      next = money.buildFollowup(operatorId: _selfAccount);
    } on StateError catch (e) {
      _toastStateError(e.message);
      return null;
    }

    final updatedState = next.effectiveRedPacketState ?? money.redPacketState;
    if (updatedState == null) {
      ChatToast.toast('红包状态异常');
      return null;
    }

    final selfReceive = updatedState.receivers
        .where((receiver) => receiver.username == _selfAccount)
        .lastOrNull;

    _log('本地模拟: grab_red_packet 成功');
    setState(() {
      _events[index] = _events[index].copyWith(
        raw: jsonEncode(updatedState.toMap()),
      );
    });
    return selfReceive?.bonus ?? '';
  }

  Future<bool?> _handleMoneyAction(int index, ChatMoneyMessage money) async {
    if (money.isRedPacket) {
      final amount = await _handleRedPacketGrab(index, money);
      return amount != null && amount.isNotEmpty;
    }

    if (_useRealApi) {
      final tradeNo = money.tradeNo;
      if (tradeNo == null || tradeNo.isEmpty) {
        ChatToast.toast('消息无效，请稍后重试');
        return false;
      }
      _log('API 请求: receive_transfer, trade_no=$tradeNo');
      await _showLoading();
      final code = await MoneyApiService.receiveTransfer(tradeNo);
      _hideLoading();
      if (!mounted) {
        return false;
      }
      _log('API 响应: responseCode=$code');
      if (code != MoneyApiService.success) {
        ChatToast.toast(
          MoneyApiService.transferActionMessageForCode(
            code,
            isReject: false,
          ),
        );
        return false;
      }
      ChatToast.toast('收款成功');
      return true;
    }

    return _consumeLocally(index, money, reject: false);
  }

  Future<bool?> _handleMoneyReject(int index, ChatMoneyMessage money) async {
    if (_useRealApi) {
      final tradeNo = money.tradeNo;
      if (tradeNo == null || tradeNo.isEmpty) {
        ChatToast.toast('消息无效，请稍后重试');
        return false;
      }
      _log('API 请求: reject_transfer, trade_no=$tradeNo');
      await _showLoading();
      final code = await MoneyApiService.rejectTransfer(tradeNo);
      _hideLoading();
      if (!mounted) {
        return false;
      }
      _log('API 响应: responseCode=$code');
      if (code != MoneyApiService.success) {
        ChatToast.toast(
          MoneyApiService.transferActionMessageForCode(code, isReject: true),
        );
        return false;
      }
      ChatToast.toast('已退还');
      return true;
    }

    return _consumeLocally(index, money, reject: true);
  }

  Future<bool?> _consumeLocally(
    int index,
    ChatMoneyMessage money, {
    required bool reject,
  }) async {
    if (money.isRedPacket) {
      ChatMoneyMessage next;
      try {
        next = money.buildFollowup(operatorId: _selfAccount);
      } on StateError catch (e) {
        _toastStateError(e.message);
        return false;
      }

      final updatedState = next.effectiveRedPacketState ?? money.redPacketState;
      if (updatedState == null) {
        ChatToast.toast('红包状态异常');
        return false;
      }

      _log('本地模拟: grab_red_packet 成功');
      setState(() {
        _events[index] = _events[index].copyWith(
          raw: jsonEncode(updatedState.toMap()),
        );
      });
      return true;
    }

    if (money.isTransfer) {
      final raw = _parseTransferRaw(_events[index].raw);
      if (raw == null) {
        ChatToast.toast('转账消息解析失败');
        return false;
      }
      raw['state'] = reject
          ? ChatMoneyMessage.transferStateRejected
          : ChatMoneyMessage.transferStateReceived;

      _log('本地模拟: ${reject ? 'reject_transfer' : 'receive_transfer'} 成功');
      setState(() {
        _events[index] = _events[index].copyWith(
          raw: jsonEncode(raw),
        );
      });
      return true;
    }

    return false;
  }

  void _toastStateError(String message) {
    if (message.contains('already claimed')) {
      ChatToast.toast('你已领取过该红包');
    } else if (message.contains('expired')) {
      ChatToast.toast('红包已过期');
    } else if (message.contains('empty')) {
      ChatToast.toast('红包已领完');
    } else {
      ChatToast.toast('当前红包不可领取');
    }
  }

  Map<String, dynamic>? _parseTransferRaw(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {}
    return null;
  }

  String _senderDisplayName(ChatMoneyMessage money) {
    if (money.senderId == _selfAccount) {
      return '我';
    }
    if (money.senderId == _peerAccount) {
      return _peerDisplayName;
    }
    return money.senderId;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Debug 红包/转账'),
        centerTitle: true,
        actions: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('真实API', style: TextStyle(fontSize: 12)),
              Switch(
                value: _useRealApi,
                onChanged: (v) => setState(() => _useRealApi = v),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: const Color(0xFFFFF7ED),
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: const Text(
              '点击消息气泡可体验微信风格开红包/收款页。关闭「真实API」时使用本地模拟。',
              style: TextStyle(fontSize: 12, color: Color(0xFF9A3412)),
            ),
          ),
          Container(
            width: double.infinity,
            color: const Color(0xFFF6F8FC),
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _sectionLabel('微信 UI'),
                _buildActionButton('打开发红包页', () {
                  unawaited(_openRedPacketSendPage(isGroup: false));
                }),
                _buildActionButton('打开群发红包页', () {
                  unawaited(_openRedPacketSendPage(isGroup: true));
                }),
                _buildActionButton('打开转账页', () {
                  unawaited(_openTransferSendPage());
                }),
                _sectionLabel('快速模拟'),
                _buildActionButton('本人发红包', () {
                  _simulateSendRedPacket(
                    fromSelf: true,
                    subType: MoneyApiService.redPacketTypePersonal,
                    count: 1,
                    toUsername: _peerAccount,
                  );
                }),
                _buildActionButton('他人发个人红包', () {
                  _simulateSendRedPacket(
                    fromSelf: false,
                    subType: MoneyApiService.redPacketTypePersonal,
                    count: 1,
                    toUsername: _selfAccount,
                    remark: '给你个红包',
                  );
                }),
                _buildActionButton('群拼手气红包', () {
                  _simulateSendRedPacket(
                    fromSelf: false,
                    subType: MoneyApiService.redPacketTypeGroupLucky,
                    count: 5,
                    teamId: _debugTeamId,
                    remark: '拼手气啦',
                  );
                }),
                _buildActionButton('群普通红包', () {
                  _simulateSendRedPacket(
                    fromSelf: false,
                    subType: MoneyApiService.redPacketTypeGroupNormal,
                    count: 5,
                    teamId: _debugTeamId,
                    amount: '50.00',
                    remark: '人人有份',
                  );
                }),
                _buildActionButton('群专属红包', () {
                  _simulateSendRedPacket(
                    fromSelf: false,
                    subType: MoneyApiService.redPacketTypeGroupExclusive,
                    count: 1,
                    teamId: _debugTeamId,
                    toUsername: _selfAccount,
                    amount: '8.88',
                    remark: '专属红包',
                  );
                }),
                _buildActionButton('本人转账', () {
                  _simulateSendTransfer(fromSelf: true);
                }),
                _buildActionButton('他人转账', () {
                  _simulateSendTransfer(fromSelf: false);
                }),
                _buildActionButton('群转账', () {
                  _simulateSendTransfer(fromSelf: false, isGroup: true);
                }),
                _buildActionButton('清空记录', () {
                  setState(() {
                    _events.clear();
                    _flowLogs.clear();
                  });
                }),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            color: const Color(0xFFEEF2FF),
            child: Text(
              '流程日志（${_useRealApi ? '真实 API' : '本地模拟'}）',
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF4338CA),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          SizedBox(
            height: 96,
            child: _flowLogs.isEmpty
                ? const Center(
                    child: Text(
                      '暂无流程日志',
                      style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                    ),
                  )
                : ListView.builder(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    itemCount: _flowLogs.length,
                    itemBuilder: (context, index) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 1.5),
                        child: Text(
                          _flowLogs[index],
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF334155),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Expanded(
            child: _events.isEmpty
                ? const Center(
                    child: Text(
                      '点击上方按钮模拟消息，再点击气泡测试 UI 流程。',
                      style: TextStyle(color: Color(0xFF6B7280)),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: _events.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final event = _events[index];
                      final parsed = event.money;
                      if (parsed == null) {
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEE2E2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: SelectableText(
                            '解析失败\nkey=${event.customMessageKey}\nraw=${event.raw}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF991B1B),
                            ),
                          ),
                        );
                      }
                      final isSelf = parsed.senderId == _selfAccount;
                      final canAction = parsed.canTakeAction(_selfAccount);
                      final canReject = parsed.canRejectTransfer(_selfAccount);
                      return Align(
                        alignment: isSelf
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Column(
                          crossAxisAlignment: isSelf
                              ? CrossAxisAlignment.end
                              : CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                '${parsed.isRedPacket ? '红包' : '转账'} · ${parsed.tradeNo ?? event.debugMsgId}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: parsed.isRedPacket
                                      ? const Color(0xFFB45309)
                                      : const Color(0xFF1D4ED8),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            ChatKitMessageMoneyItem(
                              money: parsed,
                              isSelf: isSelf,
                              senderDisplayName: _senderDisplayName(parsed),
                              onRedPacketGrab: canAction && parsed.isRedPacket
                                  ? () => _handleRedPacketGrab(index, parsed)
                                  : null,
                              onActionTap: canAction && parsed.isTransfer
                                  ? () => _handleMoneyAction(index, parsed)
                                  : null,
                              onRejectTap: canReject
                                  ? () => _handleMoneyReject(index, parsed)
                                  : null,
                            ),
                            const SizedBox(height: 6),
                            SizedBox(
                              width: 248,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF3F4F6),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                padding: const EdgeInsets.all(8),
                                child: SelectableText(
                                  const JsonEncoder.withIndent('  ').convert(
                                    jsonDecode(event.raw),
                                  ),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF4B5563),
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 2),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 11,
            color: Color(0xFF64748B),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton(String text, VoidCallback onTap) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        visualDensity: VisualDensity.compact,
        foregroundColor: const Color(0xFF2563EB),
        side: const BorderSide(color: Color(0xFFBFDBFE)),
      ),
      child: Text(text, style: const TextStyle(fontSize: 12)),
    );
  }
}

class _DebugWireMessage {
  const _DebugWireMessage({
    required this.customMessageKey,
    required this.raw,
    required this.fallbackSenderId,
    required this.fallbackCreateTime,
    required this.isOutgoing,
    required this.debugMsgId,
  });

  final String customMessageKey;
  final String raw;
  final String fallbackSenderId;
  final int fallbackCreateTime;
  final bool isOutgoing;
  final String debugMsgId;

  ChatMoneyMessage? get money {
    return ChatMoneyMessage.fromAttachment(
      customMessageKey: customMessageKey,
      raw: raw,
      fallbackSenderId: fallbackSenderId,
      fallbackCreateTime: fallbackCreateTime,
    );
  }

  _DebugWireMessage copyWith({
    String? customMessageKey,
    String? raw,
    String? fallbackSenderId,
    int? fallbackCreateTime,
    bool? isOutgoing,
    String? debugMsgId,
  }) {
    return _DebugWireMessage(
      customMessageKey: customMessageKey ?? this.customMessageKey,
      raw: raw ?? this.raw,
      fallbackSenderId: fallbackSenderId ?? this.fallbackSenderId,
      fallbackCreateTime: fallbackCreateTime ?? this.fallbackCreateTime,
      isOutgoing: isOutgoing ?? this.isOutgoing,
      debugMsgId: debugMsgId ?? this.debugMsgId,
    );
  }
}
