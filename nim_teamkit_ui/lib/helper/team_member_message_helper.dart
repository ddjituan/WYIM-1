// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:flutter/material.dart';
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

class TeamMemberMessageHelper {
  TeamMemberMessageHelper._();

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
    bool deleteMessages = true,
  }) async {
    final result =
        await TeamRepo.removeTeamMembers(teamId, teamType, memberAccountIds);
    if (result.isSuccess && deleteMessages) {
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

    final params = NIMMessageSearchExParams(
      conversationId: conversationId,
      senderAccountIds: [senderAccountId],
      direction: NIMSearchDirection.V2NIM_SEARCH_DIRECTION_BACKWARD,
      limit: 50,
    );
    final result = await ChatMessageRepo.searchMessageEx(params, limit: 50);
    if (!result.isSuccess || result.data == null) {
      return;
    }

    final messages = <NIMMessage>[];
    for (final item in result.data!.items ?? []) {
      if (item.conversationId == conversationId) {
        messages.addAll(item.messages ?? []);
      }
    }
    if (messages.isEmpty) {
      return;
    }

    await ChatMessageRepo.deleteMessageList(messages);
  }
}
