import 'package:common/user_type.dart';
import 'package:common/utils/display_name_helper.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_chatkit_ui/model/user_card_attachment.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:common/avatar.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:nim_chatkit/router/imkit_router_constants.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit/router/imkit_router_factory.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';

class ChatKitMessageUserCardItem extends StatelessWidget {
  final NIMMessage message;
  final UserCardAttachment userCard;

  const ChatKitMessageUserCardItem(
      {Key? key, required this.message, required this.userCard})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (IMKitClient.account() == userCard.id) {
          gotoMineInfoPage(context);
        } else {
          NavigationHelper.pushNamed(
            context,
            RouterConstants.PATH_USER_INFO_PAGE,
            arguments: {'accId': userCard.id},
          );
        }
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        width: 240,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IgnorePointer(
                  child: CustomAvatar(
                    avatar: userCard.avatar,
                    name: userCard.name,
                    width: 40,
                    height: 40,
                    radius: 20,
                    bgCode: CustomAvatarColor.avatarColor(content: userCard.id),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        DisplayNameHelper.resolve(
                          displayName: userCard.name,
                          accountId: userCard.id,
                        ),
                        style: const TextStyle(
                          fontSize: 16,
                          color: CommonColors.color_333333,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (getIt<IMLoginService>().userInfo?.gender ==
                          CustomUserType.admin) ...[
                        const SizedBox(height: 4),
                        Text(
                          S.of(context).chatUserCardId(userCard.id),
                          style: const TextStyle(
                            fontSize: 12,
                            color: CommonColors.color_999999,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ]
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(width: 5),
            const Divider(height: 5),
            Text(
              S.of(context).chatMessageNameCard,
              style: const TextStyle(
                fontSize: 12,
                color: CommonColors.color_999999,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
