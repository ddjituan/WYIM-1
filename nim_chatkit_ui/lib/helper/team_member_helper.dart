// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:nim_core_v2/nim_core.dart';
import 'package:nim_teamkit_ui/helper/team_member_message_helper.dart';

class TeamMemberHelper {
  TeamMemberHelper._();

  static Future<NIMResult<void>> removeTeamMembersAndDeleteMessages({
    required String teamId,
    required NIMTeamType teamType,
    required List<String> memberAccountIds,
    bool deleteMessages = false,
    Future<bool> Function(NIMMessage message)? revokeMessage,
  }) {
    return TeamMemberMessageHelper.removeTeamMembersAndDeleteMessages(
      teamId: teamId,
      teamType: teamType,
      memberAccountIds: memberAccountIds,
      deleteMessages: deleteMessages,
      revokeMessage: revokeMessage,
    );
  }
}
