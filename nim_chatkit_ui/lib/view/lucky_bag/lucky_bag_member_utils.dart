import 'package:common/avatar.dart';
import 'package:common/widgets/member_level_name.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_chatkit/services/message/nim_chat_cache.dart';
import 'package:nim_chatkit_ui/helper/chat_message_user_helper.dart';
import 'package:nim_core_v2/nim_core.dart';

class LuckyBagWinnerRow {
  const LuckyBagWinnerRow({
    required this.accountId,
    required this.displayName,
    this.avatar,
    this.avatarName,
  });

  final String accountId;
  final String displayName;
  final String? avatar;
  final String? avatarName;
}

abstract final class LuckyBagMemberUtils {
  LuckyBagMemberUtils._();

  static String formatLimitLevelsDisplay(
    List<int> levels, {
    required String noneLabel,
  }) {
    if (levels.isEmpty) {
      return noneLabel;
    }
    return levels.map(MemberLevel.label).join(' / ');
  }

  static bool meetsLimitLevels(int? userLevel, List<int> limitLevels) {
    if (limitLevels.isEmpty) {
      return true;
    }
    if (userLevel == null) {
      return false;
    }
    return limitLevels.contains(userLevel);
  }

  static Future<int?> loadUserMemberLevel(
    String teamId,
    String accountId, {
    NIMTeamType teamType = NIMTeamType.typeNormal,
  }) async {
    if (teamId.isEmpty || accountId.isEmpty) {
      return null;
    }
    var member = NIMChatCache.instance.getTeamMember(accountId, teamId);
    if (member == null) {
      await getTeamMemberListByIdsDedup(teamId, teamType, [accountId]);
      member = NIMChatCache.instance.getTeamMember(accountId, teamId);
    }
    return MemberLevel.parse(member?.userInfo?.mobile);
  }

  static Future<bool> resolveConditionMet({
    required String teamId,
    required List<int> limitLevels,
    NIMTeamType teamType = NIMTeamType.typeNormal,
  }) async {
    if (limitLevels.isEmpty) {
      return true;
    }
    final accountId = IMKitClient.account();
    if (accountId == null || accountId.isEmpty) {
      return false;
    }
    final level = int.tryParse(getIt<IMLoginService>().userInfo?.mobile ?? '');
    return meetsLimitLevels(level, limitLevels);
  }

  /// 昵称脱敏：保留首字，其余替换为等长 *。
  static String desensitize(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return trimmed;
    }
    if (trimmed.length == 1) {
      return '$trimmed*';
    }
    return trimmed[0] + '*' * (trimmed.length - 1);
  }

  static Future<List<LuckyBagWinnerRow>> loadWinnerRows({
    required String teamId,
    required List<String> winnerIds,
    NIMTeamType teamType = NIMTeamType.typeNormal,
  }) async {
    if (teamId.isEmpty || winnerIds.isEmpty) {
      return const <LuckyBagWinnerRow>[];
    }
    final uniqueWinnerIds = <String>[];
    final seen = <String>{};
    for (final rawId in winnerIds) {
      final accountId = rawId.trim();
      if (accountId.isEmpty || seen.contains(accountId)) {
        continue;
      }
      seen.add(accountId);
      uniqueWinnerIds.add(accountId);
    }
    if (uniqueWinnerIds.isEmpty) {
      return const <LuckyBagWinnerRow>[];
    }
    await getTeamMemberListByIdsDedup(teamId, teamType, uniqueWinnerIds);
    final rows = <LuckyBagWinnerRow>[];
    for (final accountId in uniqueWinnerIds) {
      final displayName = await getUserNickInTeam(
        teamId,
        accountId,
        showAlias: true,
      );
      final resolvedName = displayName.isNotEmpty ? displayName : accountId;
      final avatar = await accountId.getAvatar();
      rows.add(
        LuckyBagWinnerRow(
          accountId: accountId,
          displayName: desensitize(resolvedName),
          avatar: avatar,
          avatarName: resolvedName,
        ),
      );
    }
    return rows;
  }
}
