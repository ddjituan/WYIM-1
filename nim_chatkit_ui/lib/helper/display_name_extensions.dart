import 'package:common/utils/display_name_helper.dart';
import 'package:nim_chatkit/model/contact_info.dart';
import 'package:nim_chatkit/model/team_models.dart';

extension ContactInfoDisplayName on ContactInfo {
  String getVisibleName({bool needAlias = true}) {
    return DisplayNameHelper.resolveFromContact(
      alias: friend?.alias,
      nickname: user.name,
      accountId: user.accountId,
      useAlias: needAlias,
    );
  }
}

extension UserInfoWithTeamDisplayName on UserInfoWithTeam {
  String getVisibleName({bool needAlias = true, bool needTeamNick = true}) {
    return DisplayNameHelper.resolveFromTeamMember(
      alias: alias,
      teamNick: teamInfo.teamNick,
      nickname: userInfo?.name,
      accountId: teamInfo.accountId,
      useAlias: needAlias,
      useTeamNick: needTeamNick,
    );
  }
}
