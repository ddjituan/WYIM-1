// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:nim_chatkit/repo/team_repo.dart';
import 'package:nim_core_v2/nim_core.dart';

import 'chat_message_helper.dart';

class TeamMemberHelper {
  TeamMemberHelper._();

  static Future<NIMResult<void>> removeTeamMembersAndDeleteMessages({
    required String teamId,
    required NIMTeamType teamType,
    required List<String> memberAccountIds,
    bool deleteMessages = true,
  }) async {
    final result =
        await TeamRepo.removeTeamMembers(teamId, teamType, memberAccountIds);
    if (result.isSuccess && deleteMessages) {
      for (final accountId in memberAccountIds) {
        await ChatMessageHelper.deleteAllMessagesBySenderInTeam(
          teamId: teamId,
          senderAccountId: accountId,
        );
      }
    }
    return result;
  }
}
