import 'package:common/avatar.dart';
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
      final resolvedName =
          displayName.isNotEmpty ? displayName : accountId;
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
