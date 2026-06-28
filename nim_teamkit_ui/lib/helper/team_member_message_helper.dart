// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';

import 'package:nim_chatkit/repo/chat_message_repo.dart';
import 'package:nim_chatkit/repo/team_repo.dart';
import 'package:nim_core_v2/nim_core.dart';

class TeamMemberMessageHelper {
  TeamMemberMessageHelper._();

  static Future<NIMResult<void>> removeTeamMembersAndDeleteMessages({
    required String teamId,
    required NIMTeamType teamType,
    required List<String> memberAccountIds,
  }) async {
    final result =
        await TeamRepo.removeTeamMembers(teamId, teamType, memberAccountIds);
    if (result.isSuccess) {
      _deleteMessagesBySenderInTeamBackground(
        teamId: teamId,
        senderAccountIds: memberAccountIds,
      );
    }
    return result;
  }

  static void _deleteMessagesBySenderInTeamBackground({
    required String teamId,
    required List<String> senderAccountIds,
  }) {
    unawaited(() async {
      try {
        for (final accountId in senderAccountIds) {
          await deleteAllMessagesBySenderInTeam(
            teamId: teamId,
            senderAccountId: accountId,
          );
        }
      } catch (_) {
        // Intentionally swallow cleanup failures so member removal stays silent.
      }
    }());
  }

  static Future<void> deleteAllMessagesBySenderInTeam({
    required String teamId,
    required String senderAccountId,
  }) async {
    final conversationId =
        (await NimCore.instance.conversationIdUtil.teamConversationId(teamId))
            .data;
    if (conversationId == null || conversationId.isEmpty) {
      return;
    }
    var retryCount = 0;
    while (true) {
      final params = NIMMessageSearchExParams(
        conversationId: conversationId,
        senderAccountIds: [senderAccountId],
        direction: NIMSearchDirection.V2NIM_SEARCH_DIRECTION_BACKWARD,
        limit: 50,
      );
      final result = await ChatMessageRepo.searchMessageEx(params, limit: 50);
      if (!result.isSuccess || result.data == null) {
        if (retryCount >= 3) {
          break;
        }
        retryCount += 1;
        await Future<void>.delayed(const Duration(milliseconds: 200));
        continue;
      }
      retryCount = 0;
      final messages = <NIMMessage>[];
      for (final item in result.data!.items ?? []) {
        if (item.conversationId == conversationId) {
          messages.addAll(item.messages ?? []);
        }
      }
      if (messages.isEmpty) {
        break;
      }
      for (var index = 0; index < messages.length; index += 50) {
        final end = index + 50 > messages.length ? messages.length : index + 50;
        await ChatMessageRepo.deleteMessageList(messages.sublist(index, end));
      }
      if (result.data!.hasMore != true) {
        break;
      }
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
  }
}
