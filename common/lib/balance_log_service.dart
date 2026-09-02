import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:common/balance_log_models.dart';
import 'package:common/money_api_service.dart';
import 'package:common/system_accounts.dart';
import 'package:nim_core_v2/nim_core.dart';

void _dddLog(String message) {
  // ignore: avoid_print
  print('ddd== balanceLog $message');
}

class BalanceLogFetchResult {
  const BalanceLogFetchResult({
    required this.items,
    required this.responseCode,
  });

  final List<BalanceLogItem> items;
  final int responseCode;

  bool get isSuccess => responseCode == MoneyApiService.success;
}

/// 零钱明细：通过更新资料扩展字段请求，等待 register 账号回传数据。
class BalanceLogService {
  BalanceLogService._();

  static final BalanceLogService instance = BalanceLogService._();

  static const Duration _requestTimeout = Duration(seconds: 20);

  final Map<String, Completer<BalanceLogResponse>> _pending =
      <String, Completer<BalanceLogResponse>>{};
  StreamSubscription<List<NIMMessage>>? _subscription;

  void start() {
    if (_subscription != null) {
      return;
    }
    _dddLog('listener start');
    _subscription ??=
        NimCore.instance.messageService.onReceiveMessages.listen((messages) {
      unawaited(_handleIncomingMessages(messages));
    });
  }

  Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
    for (final completer in _pending.values) {
      if (!completer.isCompleted) {
        completer.completeError(StateError('balance log service stopped'));
      }
    }
    _pending.clear();
  }

  Future<BalanceLogFetchResult> fetchLogs({String? lastId}) async {
    start();
    final requestId = _newRequestId();
    _dddLog(
      'fetchLogs request requestId=$requestId lastId=${lastId ?? ''} '
      'pending=${_pending.length}',
    );
    final completer = Completer<BalanceLogResponse>();
    _pending[requestId] = completer;
    try {
      final code = await MoneyApiService.getBalanceLogs(
        requestId: requestId,
        lastId: lastId,
      );
      _dddLog('fetchLogs api responseCode=$code requestId=$requestId');
      if (code != MoneyApiService.success) {
        _pending.remove(requestId);
        return BalanceLogFetchResult(items: const [], responseCode: code);
      }
      final response = await completer.future.timeout(_requestTimeout);
      _dddLog(
        'fetchLogs success requestId=$requestId itemCount=${response.items.length} '
        'responseCode=${response.responseCode}',
      );
      return BalanceLogFetchResult(
        items: response.items,
        responseCode: response.responseCode ?? MoneyApiService.success,
      );
    } on TimeoutException {
      _dddLog('fetchLogs timeout requestId=$requestId');
      _pending.remove(requestId);
      return const BalanceLogFetchResult(items: [], responseCode: -1);
    } finally {
      _pending.remove(requestId);
    }
  }

  Future<void> _handleIncomingMessages(List<NIMMessage> messages) async {
    for (final message in messages) {
      if (!SystemAccounts.shouldHideMessage(message)) {
        continue;
      }
      final raw = _readMessageRaw(message);
      _dddLog(
        'incoming register message clientId=${message.messageClientId} '
        'type=${message.messageType} raw=$raw',
      );
      final response = BalanceLogResponse.fromMessage(message);
      if (response != null) {
        _dddLog(
          'parsed response requestId=${response.requestId} '
          'itemCount=${response.items.length} '
          'responseCode=${response.responseCode} data=${jsonEncode(_responseToLogMap(response))}',
        );
        final completer = _pending.remove(response.requestId);
        if (completer != null && !completer.isCompleted) {
          _dddLog('matched pending requestId=${response.requestId}');
          completer.complete(response);
        } else {
          _dddLog(
            'no pending request for requestId=${response.requestId} '
            'pendingKeys=${_pending.keys.toList()}',
          );
        }
      } else {
        _dddLog('register message is not balance log payload');
      }
      await _deleteLocalMessage(message);
    }
  }

  Map<String, dynamic> _responseToLogMap(BalanceLogResponse response) {
    return <String, dynamic>{
      'request_id': response.requestId,
      'responseCode': response.responseCode,
      'items': response.items
          .map(
            (e) => <String, dynamic>{
              'id': e.id,
              'type': e.type,
              'change_money': e.changeMoney,
              'created_ts': e.createdTs,
            },
          )
          .toList(),
    };
  }

  String? _readMessageRaw(NIMMessage message) {
    if (message.messageType == NIMMessageType.text) {
      return message.text;
    }
    try {
      return message.attachment?.raw;
    } catch (_) {
      return null;
    }
  }

  Future<void> _deleteLocalMessage(NIMMessage message) async {
    try {
      await NimCore.instance.messageService.deleteMessage(
        message: message,
        onlyDeleteLocal: true,
      );
      _dddLog('deleted local message clientId=${message.messageClientId}');
    } catch (error) {
      _dddLog(
        'delete local message failed clientId=${message.messageClientId} '
        'error=$error',
      );
    }
  }

  String _newRequestId() {
    final millis = DateTime.now().millisecondsSinceEpoch.toString();
    final suffix = Random().nextInt(9999).toString().padLeft(4, '0');
    final raw = '$millis$suffix';
    return raw.length <= 20 ? raw : raw.substring(raw.length - 20);
  }
}
