// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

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
      for (final accountId in memberAccountIds) {
        await deleteAllMessagesBySenderInTeam(
          teamId: teamId,
          senderAccountId: accountId,
        );
      }
    }
    return result;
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
    while (true) {
      final params = NIMMessageSearchExParams(
        conversationId: conversationId,
        senderAccountIds: [senderAccountId],
        direction: NIMSearchDirection.V2NIM_SEARCH_DIRECTION_BACKWARD,
        limit: 50,
      );
      final result = await ChatMessageRepo.searchMessageEx(params, limit: 50);
      if (!result.isSuccess || result.data == null) {
        break;
      }
      final messages = <NIMMessage>[];
      for (final item in result.data!.items ?? []) {
        if (item.conversationId == conversationId) {
          messages.addAll(item.messages ?? []);
        }
      }
      if (messages.isEmpty) {
        break;
      }
      await ChatMessageRepo.deleteMessageList(messages);
      if (result.data!.hasMore != true) {
        break;
      }
    }
  }
}
