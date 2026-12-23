// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit/repo/chat_message_repo.dart';
import 'package:nim_chatkit/repo/team_repo.dart';
import 'package:nim_core_v2/nim_core.dart';

import 'package:nim_teamkit_ui/l10n/S.dart';

class TeamMemberRemoveDialogResult {
  const TeamMemberRemoveDialogResult({
    required this.deleteMessages,
  });

  final bool deleteMessages;
}

class TeamMemberMessagePurgeResult {
  const TeamMemberMessagePurgeResult({
    required this.found,
    required this.deleted,
    required this.revoked,
    required this.failed,
    required this.searchFailed,
  });

  final int found;
  final int deleted;
  final int revoked;
  final int failed;
  final bool searchFailed;

  bool get hasHandled => deleted > 0 || revoked > 0;
}

class _DeleteOutcome {
  int deleted = 0;
  int failed = 0;
  final List<NIMMessage> needRevoke = <NIMMessage>[];
}

enum _TeamMembership { inTeam, absent, unknown }

class TeamMemberMessageHelper {
  TeamMemberMessageHelper._();

  static const String _logTag = 'TeamMemberMessage';

  /// 云端检索单页上限，同时不超过批量删除的单次条数。
  static const int _pageSize = 50;

  /// 撤回成员发言时只处理最近这么多条，避免全量撤回过慢。
  static const int recentRevokeCount = 10;

  /// 目标账号不在群中。
  static const int teamMemberNotExist = 109404;

  /// 防止检索游标异常时无限翻页。
  static const int _maxPages = 1000;

  static Future<TeamMemberRemoveDialogResult?> showRemoveMemberDialog(
    BuildContext context, {
    required String title,
    required String content,
    required String confirmText,
    required String cancelText,
  }) async {
    bool deleteMessages = false;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text(title),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(content),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () {
                      setState(() {
                        deleteMessages = !deleteMessages;
                      });
                    },
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Checkbox(
                          value: deleteMessages,
                          onChanged: (value) {
                            setState(() {
                              deleteMessages = value ?? false;
                            });
                          },
                        ),
                        Flexible(
                          child: Text(
                              S.of(dialogContext).teamRemoveRecent50Messages),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: Text(cancelText),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: Text(confirmText),
                ),
              ],
            );
          },
        );
      },
    );
    if (confirmed != true) {
      return null;
    }
    return TeamMemberRemoveDialogResult(deleteMessages: deleteMessages);
  }

  static Future<NIMResult<void>> removeTeamMembersAndDeleteMessages({
    required String teamId,
    required NIMTeamType teamType,
    required List<String> memberAccountIds,
    bool deleteMessages = false,
    Future<bool> Function(NIMMessage message)? revokeMessage,
  }) async {
    final toKick = <String>[];
    for (final accountId in memberAccountIds) {
      final membership = await _membershipOf(teamId, teamType, accountId);
      if (membership == _TeamMembership.absent) {
        LogUtils.instance.i(
          _logTag,
          'member already left team=$teamId account=$accountId, treat remove as success',
        );
        continue;
      }
      toKick.add(accountId);
    }

    NIMResult<void> result = NIMResult.success();
    if (toKick.isNotEmpty) {
      result = await TeamRepo.removeTeamMembers(teamId, teamType, toKick);
      if (!result.isSuccess && result.code == teamMemberNotExist) {
        LogUtils.instance.i(
          _logTag,
          'kick returned not-in-team code=$teamMemberNotExist team=$teamId, treat remove as success',
        );
        result = NIMResult.success();
      }
    }

    if (result.isSuccess && deleteMessages) {
      for (final accountId in memberAccountIds) {
        await purgeSenderMessages(
          teamId: teamId,
          teamType: teamType,
          senderAccountId: accountId,
          maxCount: recentRevokeCount,
          revokeOnly: true,
          revokeMessage: revokeMessage,
        );
      }
    }
    return result;
  }

  /// 处理某个成员在本群的发言。
  ///
  /// [maxCount] 为空时翻页处理全部发言；有值时只处理最近的这么多条。
  /// 撤回场景默认传入 [recentRevokeCount]。
  /// [revokeOnly] 为 true 时只撤回。否则先删除，单条删除失败再撤回该条。
  static Future<TeamMemberMessagePurgeResult> purgeSenderMessages({
    required String teamId,
    required String senderAccountId,
    NIMTeamType teamType = NIMTeamType.typeNormal,
    int? maxCount,
    bool revokeOnly = false,
    Future<bool> Function(NIMMessage message)? revokeMessage,
  }) async {
    final conversationId = await _conversationId(teamId, teamType);
    if (conversationId == null) {
      LogUtils.instance.e(
        _logTag,
        'conversation id empty team=$teamId type=$teamType',
      );
      return const TeamMemberMessagePurgeResult(
        found: 0,
        deleted: 0,
        revoked: 0,
        failed: 0,
        searchFailed: true,
      );
    }

    final cloudEnabled = await IMKitClient.enableCloudMessageSearch;
    final local = await _collectSource(
      conversationId: conversationId,
      senderAccountId: senderAccountId,
      cloud: false,
      maxCount: maxCount,
    );
    final cloud = cloudEnabled
        ? await _collectSource(
            conversationId: conversationId,
            senderAccountId: senderAccountId,
            cloud: true,
            maxCount: maxCount,
          )
        : null;

    final merged = <String, NIMMessage>{};
    for (final message in local.messages) {
      _mergeMessage(merged, message);
    }
    for (final message in cloud?.messages ?? const <NIMMessage>[]) {
      _mergeMessage(merged, message, fromCloud: true);
    }
    final messages = merged.values.toList()
      ..sort((a, b) => (b.createTime ?? 0).compareTo(a.createTime ?? 0));
    if (maxCount != null && messages.length > maxCount) {
      messages.removeRange(maxCount, messages.length);
    }

    var deleted = 0;
    var revoked = 0;
    var failed = 0;
    if (messages.isNotEmpty) {
      if (revokeOnly) {
        final count = await _revokeMessages(
          messages,
          revokeMessage: revokeMessage,
        );
        revoked = count;
        failed = messages.length - count;
      } else {
        final outcome = await _deleteMessages(messages);
        deleted = outcome.deleted;
        failed = outcome.failed;
        if (outcome.needRevoke.isNotEmpty) {
          final count = await _revokeMessages(outcome.needRevoke);
          revoked = count;
          failed += outcome.needRevoke.length - count;
        }
      }
    }

    final searchFailed = local.failed || (cloud?.failed ?? false);
    LogUtils.instance.i(
      _logTag,
      'purge team=$teamId sender=$senderAccountId revokeOnly=$revokeOnly '
      'max=$maxCount found=${messages.length} deleted=$deleted revoked=$revoked '
      'failed=$failed searchFailed=$searchFailed',
    );
    return TeamMemberMessagePurgeResult(
      found: messages.length,
      deleted: deleted,
      revoked: revoked,
      failed: failed,
      searchFailed: searchFailed,
    );
  }

  static Future<({List<NIMMessage> messages, bool failed})> _collectSource({
    required String conversationId,
    required String senderAccountId,
    required bool cloud,
    required int? maxCount,
  }) async {
    final messages = <NIMMessage>[];
    final seen = <String>{};
    var pageToken = '';
    String? previousToken;
    var failed = false;

    for (var page = 0; page < _maxPages; page++) {
      if (maxCount != null && messages.length >= maxCount) {
        break;
      }
      final result = await _searchMessages(
        conversationId: conversationId,
        senderAccountId: senderAccountId,
        pageToken: pageToken,
        cloud: cloud,
      );
      if (!result.isSuccess || result.data == null) {
        failed = true;
        LogUtils.instance.e(
          _logTag,
          'search failed cloud=$cloud sender=$senderAccountId code=${result.code} page=$page',
        );
        break;
      }

      final data = result.data!;
      for (final item in data.items ?? const <NIMMessageSearchItem>[]) {
        if (item.conversationId != conversationId) {
          continue;
        }
        for (final message in item.messages ?? const <NIMMessage>[]) {
          if (!_isMemberSpeech(message, senderAccountId)) {
            continue;
          }
          if (!seen.add(_messageKey(message))) {
            continue;
          }
          messages.add(message);
          if (maxCount != null && messages.length >= maxCount) {
            break;
          }
        }
        if (maxCount != null && messages.length >= maxCount) {
          break;
        }
      }

      final nextToken = data.nextPageToken ?? '';
      final tokenStuck = nextToken.isEmpty ||
          nextToken == pageToken ||
          nextToken == previousToken;
      if (data.hasMore != true || tokenStuck) {
        if (data.hasMore == true && tokenStuck) {
          failed = true;
        }
        break;
      }
      previousToken = pageToken;
      pageToken = nextToken;
    }

    return (messages: messages, failed: failed);
  }

  static Future<_TeamMembership> _membershipOf(
    String teamId,
    NIMTeamType teamType,
    String accountId,
  ) async {
    try {
      final result = await NimCore.instance.teamService
          .getTeamMemberListByIds(teamId, teamType, [accountId]);
      if (result.code == teamMemberNotExist) {
        return _TeamMembership.absent;
      }
      if (!result.isSuccess) {
        LogUtils.instance.w(
          _logTag,
          'membership query failed team=$teamId account=$accountId code=${result.code}',
        );
        return _TeamMembership.unknown;
      }
      final members = result.data ?? const <NIMTeamMember>[];
      final matched =
          members.where((member) => member.accountId == accountId).toList();
      if (matched.isEmpty || matched.every((member) => !member.inTeam)) {
        return _TeamMembership.absent;
      }
      return _TeamMembership.inTeam;
    } catch (error, stackTrace) {
      LogUtils.instance.e(
        _logTag,
        'membership query exception team=$teamId account=$accountId $error $stackTrace',
      );
      return _TeamMembership.unknown;
    }
  }

  static Future<String?> _conversationId(
    String teamId,
    NIMTeamType teamType,
  ) async {
    final util = NimCore.instance.conversationIdUtil;
    final result = teamType == NIMTeamType.typeSuper
        ? await util.superTeamConversationId(teamId)
        : await util.teamConversationId(teamId);
    final conversationId = result.data;
    if (conversationId == null || conversationId.isEmpty) {
      return null;
    }
    return conversationId;
  }

  static Future<NIMResult<NIMMessageSearchResult>> _searchMessages({
    required String conversationId,
    required String senderAccountId,
    required String pageToken,
    required bool cloud,
  }) async {
    final params = NIMMessageSearchExParams(
      conversationId: conversationId,
      senderAccountIds: [senderAccountId],
      direction: NIMSearchDirection.V2NIM_SEARCH_DIRECTION_BACKWARD,
      limit: _pageSize,
      pageToken: pageToken,
    );
    try {
      if (cloud) {
        return NimCore.instance.messageService.searchCloudMessagesEx(params);
      }
      return NimCore.instance.messageService.searchLocalMessages(params);
    } catch (error, stackTrace) {
      LogUtils.instance.e(
        _logTag,
        'search exception cloud=$cloud $error $stackTrace',
      );
      return NIMResult.failure(message: error.toString());
    }
  }

  static bool _isMemberSpeech(NIMMessage message, String senderAccountId) {
    if (message.senderId != senderAccountId) {
      return false;
    }
    switch (message.messageType) {
      case NIMMessageType.notification:
      case NIMMessageType.tip:
        return false;
      default:
        return true;
    }
  }

  static bool _isLocalOnly(NIMMessage message) {
    if (message.sendingState == NIMMessageSendingState.failed ||
        message.sendingState == NIMMessageSendingState.sending) {
      return true;
    }
    final serverId = message.messageServerId;
    return serverId == null || serverId.isEmpty || serverId == '0';
  }

  static String _messageKey(NIMMessage message) {
    final clientId = message.messageClientId;
    if (clientId != null && clientId.isNotEmpty) {
      return 'client:$clientId';
    }
    final serverId = message.messageServerId;
    if (serverId != null && serverId.isNotEmpty && serverId != '0') {
      return 'server:$serverId';
    }
    return 'time:${message.createTime ?? 0}_${message.senderId ?? ''}';
  }

  static void _mergeMessage(
    Map<String, NIMMessage> merged,
    NIMMessage message, {
    bool fromCloud = false,
  }) {
    final key = _messageKey(message);
    final current = merged[key];
    if (current == null) {
      merged[key] = message;
      return;
    }
    // 云端检索结果带服务器 id 时，用它做云端删除，其他端才会同步去掉。
    if (fromCloud && !_isLocalOnly(message)) {
      merged[key] = message;
      return;
    }
    if (_isLocalOnly(current) && !_isLocalOnly(message)) {
      merged[key] = message;
    }
  }

  static Future<_DeleteOutcome> _deleteMessages(
      List<NIMMessage> messages) async {
    if (messages.length > _pageSize) {
      final outcome = _DeleteOutcome();
      for (var start = 0; start < messages.length; start += _pageSize) {
        final end = start + _pageSize < messages.length
            ? start + _pageSize
            : messages.length;
        final part = await _deleteMessages(messages.sublist(start, end));
        outcome.deleted += part.deleted;
        outcome.failed += part.failed;
        outcome.needRevoke.addAll(part.needRevoke);
      }
      return outcome;
    }
    final outcome = _DeleteOutcome();
    final unsent = messages.where(_isUnsent).toList();
    final sent = messages.where((message) => !_isUnsent(message)).toList();
    if (unsent.isNotEmpty) {
      final localDeleted = await _deleteLocalMessages(unsent);
      if (localDeleted) {
        outcome.deleted += unsent.length;
      } else {
        for (final message in unsent) {
          if (await _deleteLocalMessages([message])) {
            outcome.deleted++;
          } else {
            outcome.failed++;
          }
        }
      }
    }
    if (sent.isEmpty) {
      return outcome;
    }

    NIMResult<void>? batchResult;
    try {
      batchResult = await ChatMessageRepo.deleteMessageList(sent);
    } catch (error, stackTrace) {
      LogUtils.instance.e(
        _logTag,
        'delete message list threw $error $stackTrace',
      );
    }
    if (batchResult != null && batchResult.isSuccess) {
      outcome.deleted += sent.length;
      return outcome;
    }
    LogUtils.instance.w(
      _logTag,
      'delete message list failed code=${batchResult?.code} count=${sent.length}, retry one by one',
    );

    for (final message in sent) {
      NIMResult<void>? singleResult;
      try {
        singleResult = await ChatMessageRepo.deleteMessage(message);
      } catch (error, stackTrace) {
        LogUtils.instance.e(
          _logTag,
          'delete message threw id=${message.messageClientId} $error $stackTrace',
        );
      }
      if (singleResult != null && singleResult.isSuccess) {
        outcome.deleted++;
        continue;
      }
      LogUtils.instance.w(
        _logTag,
        'delete message failed id=${message.messageClientId} code=${singleResult?.code}, fallback to revoke',
      );
      outcome.needRevoke.add(message);
    }
    return outcome;
  }

  static bool _isUnsent(NIMMessage message) {
    return message.sendingState == NIMMessageSendingState.failed ||
        message.sendingState == NIMMessageSendingState.sending;
  }

  static Future<bool> _deleteLocalMessages(List<NIMMessage> messages) async {
    if (messages.isEmpty) {
      return true;
    }
    try {
      final result = messages.length == 1
          ? await NimCore.instance.messageService.deleteMessage(
              message: messages.first,
              onlyDeleteLocal: true,
            )
          : await NimCore.instance.messageService.deleteMessages(
              messages: messages,
              onlyDeleteLocal: true,
            );
      if (result.isSuccess) {
        return true;
      }
      LogUtils.instance.w(
        _logTag,
        'delete local failed code=${result.code} count=${messages.length}',
      );
      return false;
    } catch (error, stackTrace) {
      LogUtils.instance.e(
        _logTag,
        'delete local threw count=${messages.length} $error $stackTrace',
      );
      return false;
    }
  }

  static Future<int> _revokeMessages(
    List<NIMMessage> messages, {
    Future<bool> Function(NIMMessage message)? revokeMessage,
  }) async {
    var revoked = 0;
    for (final message in messages) {
      final success = revokeMessage != null
          ? await revokeMessage(message)
          : await _revokeMessage(message);
      if (success) {
        revoked++;
      }
      await Future<void>.delayed(const Duration(milliseconds: 80));
    }
    return revoked;
  }

  static Future<NIMMessage> _resolveMessage(NIMMessage message) async {
    final clientId = message.messageClientId;
    if (clientId == null || clientId.isEmpty) {
      return message;
    }
    try {
      final loaded = await NimCore.instance.messageService
          .getMessageListByIds(messageClientIds: [clientId]);
      if (loaded.isSuccess && loaded.data?.isNotEmpty == true) {
        return loaded.data!.first;
      }
    } catch (error, stackTrace) {
      LogUtils.instance.e(
        _logTag,
        'resolve message failed id=$clientId $error $stackTrace',
      );
    }
    return message;
  }

  static Future<bool> _revokeMessage(NIMMessage message) async {
    final resolved = await _resolveMessage(message);
    if (_isLocalOnly(resolved)) {
      return _deleteLocalMessages([resolved]);
    }
    message = resolved;

    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final result = await ChatMessageRepo.revokeMessage(
          message,
          revokeParams: NIMMessageRevokeParams(
            serverExtension: message.serverExtension,
          ),
        );
        if (result.isSuccess) {
          return true;
        }
        LogUtils.instance.w(
          _logTag,
          'revoke failed id=${message.messageClientId} code=${result.code} attempt=$attempt',
        );
        if (result.code == ChatMessageRepo.errorRevokeTimeout) {
          return false;
        }
      } catch (error, stackTrace) {
        LogUtils.instance.e(
          _logTag,
          'revoke threw id=${message.messageClientId} $error $stackTrace',
        );
      }
      if (attempt == 0) {
        await Future<void>.delayed(const Duration(milliseconds: 200));
      }
    }
    return false;
  }
}
