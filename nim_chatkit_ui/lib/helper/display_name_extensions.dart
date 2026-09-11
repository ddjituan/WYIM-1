import 'package:common/utils/display_name_helper.dart';
import 'package:nim_chatkit/model/contact_info.dart';
import 'package:nim_chatkit/model/team_models.dart';

extension ContactInfoDisplayName on ContactInfo {
  String getVisibleName({bool needAlias = true}) {
    return DisplayNameHelper.resolve(
      displayName: getName(needAlias: needAlias),
      accountId: user.accountId,
    );
  }
}

extension UserInfoWithTeamDisplayName on UserInfoWithTeam {
  String getVisibleName({bool needAlias = true, bool needTeamNick = true}) {
    return DisplayNameHelper.resolve(
      displayName: getName(
        needAlias: needAlias,
        needTeamNick: needTeamNick,
      ),
      accountId: teamInfo.accountId,
    );
  }
}
