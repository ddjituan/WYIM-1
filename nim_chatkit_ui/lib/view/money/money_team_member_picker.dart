import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit_ui/helper/chat_message_user_helper.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';
import 'package:nim_teamkit_ui/view/pages/team_kit_member_list_page.dart';

/// 群发红包/群转账选择成员（复用群成员列表页）
class MoneyTeamMemberPicker {
  MoneyTeamMemberPicker._();

  static Future<({String accountId, String displayName})?> pickSingle({
    required BuildContext context,
    required String teamId,
    bool showOwnerAndManager = true,
  }) async {
    final self = IMKitClient.account();
    final selected = await pickMultiple(
      context: context,
      teamId: teamId,
      maxSelectCount: 1,
      showOwnerAndManager: showOwnerAndManager,
    );
    if (selected == null || selected.isEmpty) {
      return null;
    }
    final picked = selected.first;
    if (picked.accountId == self) {
      ChatToast.toast(S.of().moneySelectMember);
      return null;
    }
    return picked;
  }

  static Future<List<({String accountId, String displayName})>?> pickMultiple({
    required BuildContext context,
    required String teamId,
    required int maxSelectCount,
    bool showOwnerAndManager = true,
  }) async {
    if (maxSelectCount <= 0) {
      return null;
    }
    final selected = await NavigationHelper.pushPage<List<String>?>(
      context,
      (_) => TeamKitMemberListPage(
        tId: teamId,
        isSelectModel: true,
        maxSelectCount: maxSelectCount,
        showAIMember: false,
        showOwnerAndManager: showOwnerAndManager,
      ),
    );
    if (selected == null || selected.isEmpty) {
      return null;
    }
    final results = <({String accountId, String displayName})>[];
    for (final accountId in selected) {
      if (accountId.isEmpty) {
        continue;
      }
      var displayName = await accountId.getUserName();
      if (displayName.isEmpty) {
        displayName = accountId;
      }
      results.add((accountId: accountId, displayName: displayName));
    }
    return results.isEmpty ? null : results;
  }
}
