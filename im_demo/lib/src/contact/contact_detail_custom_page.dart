import 'dart:async';
import 'dart:convert';

import 'package:common/common.dart';
import 'package:common/error_code.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:go_router/go_router.dart';
import 'package:netease_common_ui/ui/dialog.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:netease_common_ui/utils/connectivity_checker.dart';
import 'package:netease_common_ui/widgets/transparent_scaffold.dart';
import 'package:netease_common_ui/widgets/update_text_info_page.dart';
import 'package:nim_chatkit/chatkit_utils.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit/manager/ai_user_manager.dart';
import 'package:nim_chatkit/model/contact_info.dart';
import 'package:nim_chatkit/repo/chat_message_repo.dart';
import 'package:nim_chatkit/repo/contact_repo.dart';
import 'package:nim_chatkit/repo/conversation_repo.dart';
import 'package:nim_conversationkit_ui/service/pin_manager.dart';
import 'package:nim_chatkit/router/imkit_router.dart';
import 'package:nim_chatkit/router/imkit_router_constants.dart';
import 'package:nim_chatkit/router/imkit_router_factory.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/contact/contact_provider.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:laicai_chat/l10n/S.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:nim_chatkit_ui/helper/display_name_extensions.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';
import 'contact_local_history_page.dart';
import 'package:common/utils/copy_menu_helper.dart';
import 'license_preview_page.dart';
import 'enterprise_info_page.dart';
import 'real_name_info_page.dart';
import 'package:netease_common_ui/base/default_language.dart';

class ContactDetailCustomPage extends StatefulWidget {
  const ContactDetailCustomPage({
    Key? key,
    required this.accId,
    this.fromP2PChat = false,
  }) : super(key: key);

  final String accId;
  final bool fromP2PChat;

  @override
  State<ContactDetailCustomPage> createState() =>
      _ContactDetailCustomPageState();
}

class _ContactDetailCustomPageState extends State<ContactDetailCustomPage> {
  static const Color _dividerColor = Color(0xFFEFF1F4);

  bool _isBlackList = false;
  bool _isFriend = false;
  bool _isAIUser = false;

  bool? _notifyEnabled;
  bool _stickTop = false;
  bool _stickTopProcessing = false;
  String? _conversationId;
  bool _settingsLoaded = false;

  late Future<ContactInfo?> _contactFuture;

  final List<StreamSubscription> _subscriptions = [];

  @override
  void initState() {
    super.initState();
    _contactFuture = _loadContact();
    _isBlackList = ContactRepo.isBlockList(widget.accId);
    _isAIUser = AIUserManager.instance.isAIUser(widget.accId);
    _evaluateFriendship();
    _initConversationSettings();

    _subscriptions
        .add(ContactRepo.registerFriendAddedObserver().listen((event) {
      if (event.accountId == widget.accId) {
        _refreshContact(friendsChangedTo: true);
      }
    }));

    _subscriptions
        .add(ContactRepo.registerFriendDeleteObserver().listen((event) {
      if (event.accountId == widget.accId) {
        _refreshContact(friendsChangedTo: false);
      }
    }));
  }

  @override
  void dispose() {
    for (final sub in _subscriptions) {
      sub.cancel();
    }
    super.dispose();
  }

  Future<ContactInfo?> _loadContact() async {
    final online = await haveConnectivity();
    return getIt<ContactProvider>()
        .getContact(widget.accId, needRefresh: online);
  }

  Future<void> _evaluateFriendship() async {
    if (!await haveConnectivity()) {
      final cached = getIt<ContactProvider>().getContactInCache(widget.accId);
      if (cached != null) {
        setState(() {
          _isFriend = cached.friend != null;
        });
      }
      return;
    }

    final friendResult = await ContactRepo.isFriend(widget.accId);
    if (!mounted) {
      return;
    }
    setState(() {
      _isFriend = friendResult;
    });
  }

  Future<void> _initConversationSettings() async {
    final convResult = await NimCore.instance.conversationIdUtil
        .p2pConversationId(widget.accId);
    final convId = convResult.data;
    bool stick = false;
    if (convId != null) {
      final conversation = await ConversationRepo.getConversation(convId);
      if (conversation.data != null) {
        stick = conversation.data!.stickTop;
      }
    }
    final notifyValue = await ChatMessageRepo.isNeedNotify(widget.accId);
    if (!mounted) {
      return;
    }
    setState(() {
      _conversationId = convId;
      _notifyEnabled = notifyValue;
      _stickTop = stick;
      _settingsLoaded = true;
    });
  }

  void _refreshContact({bool? friendsChangedTo}) {
    setState(() {
      if (friendsChangedTo != null) {
        _isFriend = friendsChangedTo;
        if (!friendsChangedTo) {
          _notifyEnabled = null;
          _stickTop = false;
          _conversationId = null;
          _settingsLoaded = false;
        }
      }
      _contactFuture = _loadContact();
    });
    if (friendsChangedTo == true) {
      _initConversationSettings();
    }
  }

  Future<void> _openAliasEditor(ContactInfo contact) async {
    if (!_isFriend) {
      return;
    }

    Future<bool> saveAlias(String alias) async {
      if (!await haveConnectivity()) {
        return false;
      }
      final trimmed = alias.trim();
      final result = await ContactRepo.updateAlias(widget.accId, trimmed);
      if (!result.isSuccess) {
        ChatToast.toast(ErrorCode.message(
          result.code,
          locale: CommonUIDefaultLanguage.commonDefaultLanguage,
        ));
      }
      return result.isSuccess;
    }

    await NavigationHelper.pushPage(
      context,
      (_) => UpdateTextInfoPage(
        title: S.of(context).contactComment,
        content: contact.friend?.alias,
        maxLength: 128,
        maxLines: 1,
        privilege: true,
        onSave: saveAlias,
        sureStr: S.of(context).contactSave,
      ),
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _contactFuture = _loadContact();
    });
  }

  Future<void> _handleDoNotDisturbChanged(bool doNotDisturb) async {
    final currentNotify = _notifyEnabled;
    if (currentNotify == null) {
      return;
    }
    final previous = currentNotify;
    final nextNotify = !doNotDisturb;
    setState(() {
      _notifyEnabled = nextNotify;
    });
    if (!await haveConnectivity()) {
      setState(() {
        _notifyEnabled = previous;
      });
      return;
    }
    final result = await ChatMessageRepo.setNotify(widget.accId, nextNotify);
    if (!result.isSuccess) {
      setState(() {
        _notifyEnabled = previous;
      });
      ChatToast.toast(ErrorCode.message(
        result.code,
        locale: CommonUIDefaultLanguage.commonDefaultLanguage,
      ));
    }
  }

  Future<void> _handleStickChanged(bool value) async {
    if (_stickTopProcessing) {
      return;
    }
    if (_conversationId == null) {
      ChatToast.toast(S.of(context).contactNoConversation);
      return;
    }
    final previous = _stickTop;
    setState(() {
      _stickTopProcessing = true;
      _stickTop = value;
    });
    if (!await haveConnectivity()) {
      setState(() {
        _stickTopProcessing = false;
        _stickTop = previous;
      });
      return;
    }

    final result = value
        ? await PinManager.instance.pin(_conversationId!)
        : await PinManager.instance.unpin(_conversationId!);
    if (!mounted) {
      return;
    }
    if (!result.isSuccess) {
      ChatToast.toast(ErrorCode.message(
        result.code,
        locale: CommonUIDefaultLanguage.commonDefaultLanguage,
      ));
    }
    await Global.conversationViewModel?.refreshConversationById(
      _conversationId!,
      notify: true,
      sort: true,
    );
    final latest = await ConversationRepo.getConversation(_conversationId!);
    if (!mounted) {
      return;
    }
    setState(() {
      _stickTop =
          latest.data?.stickTop ?? (result.isSuccess ? value : previous);
    });
    setState(() {
      _stickTopProcessing = false;
    });
  }

  Future<void> _toggleBlackList(ContactInfo contact, bool value) async {
    if (!await haveConnectivity()) {
      return;
    }
    final accountId = contact.user.accountId;
    if (accountId == null) {
      return;
    }

    if (value) {
      final result = await ContactRepo.addBlocklist(accountId);
      if (result.isSuccess) {
        setState(() {
          _isBlackList = true;
        });
      } else {
        ChatToast.toast(ErrorCode.message(
          result.code,
          locale: CommonUIDefaultLanguage.commonDefaultLanguage,
        ));
      }
    } else {
      final result = await ContactRepo.removeBlocklist(accountId);
      if (result.isSuccess) {
        setState(() {
          _isBlackList = false;
        });
      } else {
        ChatToast.toast(ErrorCode.message(
          result.code,
          locale: CommonUIDefaultLanguage.commonDefaultLanguage,
        ));
      }
    }
  }

  void _deleteFriend(ContactInfo contact) {
    showCommonDialog(
      context: context,
      content: S.of(context).contactDeleteSpecificFriend(contact.getName()),
      positiveContent: S.of(context).contactDelete,
    ).then((confirmed) async {
      if ((confirmed ?? false) && await haveConnectivity()) {
        final accountId = contact.user.accountId;
        if (accountId == null) {
          return;
        }
        final result = await ContactRepo.deleteFriend(accountId);
        if (!result.isSuccess) {
          ChatToast.toast(ErrorCode.message(
            result.code,
            locale: CommonUIDefaultLanguage.commonDefaultLanguage,
          ));
          return;
        }
        _deleteP2PConversationIfExist();
        if (!mounted) {
          return;
        }
        if (widget.fromP2PChat) {
          Navigator.of(context, rootNavigator: true)
              .popUntil((route) => route.isFirst);
        } else {
          Navigator.pop(context);
        }
      }
    });
  }

  void _deleteP2PConversationIfExist() {
    final conversationId =
        ChatKitUtils.conversationId(widget.accId, NIMConversationType.p2p);
    if (conversationId == null) {
      return;
    }
    ConversationRepo.deleteConversation(conversationId, true);
  }

  Future<void> _addFriend(ContactInfo contact, {NIMFriendAddMode? mode}) async {
    if (!await haveConnectivity()) {
      return;
    }
    final userId = contact.user.accountId;
    if (userId == null || IMKitClient.account() == userId) {
      return;
    }
    final s = S.of(context);

    if (ContactRepo.isBlockList(userId)) {
      await ContactRepo.removeBlocklist(userId);
    }

    final type = mode ?? NIMFriendAddMode.nimFriendModeTypeApply;

    final result = await ContactRepo.addFriend(
      userId,
      // NIMFriendAddMode.nimFriendModeTypeAdd,
      type,
    );
    if (result.isSuccess) {
      if (type == NIMFriendAddMode.nimFriendModeTypeApply) {
        ChatToast.toast(s.contactFriendRequestSent);
      } else {
        ChatToast.toast(s.contactAddFriendSuccess);
        MessageCreator.createTextMessage(Global.addFriendMessage())
            .then((message) async {
          if (message.isSuccess && message.data != null) {
            var conversationId = (await NimCore.instance.conversationIdUtil
                    .p2pConversationId(userId))
                .data;
            if (conversationId != null) {
              final params = NIMSendMessageParams(
                  messageConfig: NIMMessageConfig(
                readReceiptEnabled: true,
              ));
              NimCore.instance.messageService.sendMessage(
                message: message.data!,
                conversationId: conversationId,
                params: params,
              );
            }
          }
        });
      }
    } else {
      //  20001：无权限创建(非内部账号)
      String msg = ErrorCode.message(
        result.code,
        locale: CommonUIDefaultLanguage.commonDefaultLanguage,
      );
      switch (result.code) {
        case 20001:
          msg = s.contactNoPermissionAddFriend;
          break;
        case 20099:
          msg = s.contactServiceException;
          break;
      }
      ChatToast.toast(msg);
    }
  }

  Future<void> _clearChatHistory() async {
    final s = S.of(context);
    final conversationId =
        ChatKitUtils.conversationId(widget.accId, NIMConversationType.p2p);
    if (conversationId == null) {
      ChatToast.toast(s.contactNoChatHistory);
      return;
    }
    final option = NIMClearHistoryMessageOption(
        conversationId: conversationId,
        clearMode: NIMClearHistoryMode.V2NIM_CLEAR_HISTORY_MODE_LOCAL);
    final result = await NimCore.instance.messageService
        .clearHistoryMessage(option: option);
    ChatToast.toast(result.isSuccess
        ? s.contactClearHistorySuccess
        : s.contactClearHistoryFailed);
  }

  void _confirmClearChatHistory() {
    final s = S.of(context);
    showCommonDialog(
      context: context,
      title: s.contactClearHistoryTitle,
      content: s.contactClearHistoryContent,
      positiveContent: s.contactConfirm,
      navigateContent: s.contactCancel,
    ).then((confirmed) {
      if (confirmed == true) {
        _clearChatHistory();
      }
    });
  }

  void _openChatHistory() {
    final String? convId = _conversationId;
    if (convId == null) {
      return;
    }
    final arguments = {
      'conversationId': convId,
      'flattenMessages': true,
    };

    if (IMKitRouter.instance.enableGoRouter) {
      context.pushNamed(
        RouterConstants.PATH_GLOBAL_SEARCH_PAGE,
        extra: arguments,
      );
    } else {
      NavigationHelper.pushNamed(
        context,
        RouterConstants.PATH_GLOBAL_SEARCH_PAGE,
        arguments: arguments,
      );
    }
  }

  void _openMessageHistory() {
    NavigationHelper.pushPage(
      context,
      (_) => P2PMessageHistoryPage(accId: widget.accId),
    );
  }

  Widget _buildDivider() {
    return const Divider(
      height: 1,
      thickness: 1,
      indent: 20,
      endIndent: 20,
      color: _dividerColor,
    );
  }

  Widget _buildSectionSpacing() => const SizedBox(height: 12);

  Widget _buildSwitchRow({
    required String label,
    required bool value,
    required bool enabled,
    required ValueChanged<bool> onChanged,
  }) {
    final content = Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 15,
              color: CommonColors.color_333333,
            ),
          ),
          const Spacer(),
          CupertinoSwitch(
            activeColor: CommonColors.color_337eff,
            value: value,
            onChanged: enabled ? onChanged : (_) {},
          ),
        ],
      ),
    );

    return IgnorePointer(
      ignoring: !enabled,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: content,
      ),
    );
  }

  Widget _buildDangerRow(String title, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            color: Color(0xFFE6605C),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(
      ContactInfo contact, EnterpriseAccount? enterpriseAccount) {
    final s = S.of(context);
    final accountId = contact.user.accountId ?? '';
    final remark = contact.friend?.alias?.trim();
    final hasRemark = remark != null && remark.isNotEmpty;
    final nickname = contact.user.name?.trim();
    final displayNickname = nickname?.isNotEmpty == true
        ? nickname!
        : DisplayNameHelper.maskAccount(accountId);
    final isSystemAccount = contact.user.gender == CustomUserType.system;
    final isEnterpriseAccount = enterpriseAccount != null;
    final showId = contact.user.gender != CustomUserType.system &&
        getIt<IMLoginService>().userInfo?.gender != CustomUserType.normal;
    final enterpriseShort = enterpriseAccount?.enterprise;
    final primaryName = hasRemark ? remark : contact.getVisibleName();
    final primaryLabel = hasRemark ? primaryName : contact.getVisibleName();
    final secondaryLabel =
        hasRemark ? s.contactNicknameLabel(displayNickname) : null;
    final primaryTextColor =
        isSystemAccount ? const Color(0xFFE6605C) : CommonColors.color_666666;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CustomAvatar(
                height: 80,
                width: 80,
                fontSize: 28,
                avatar: contact.user.avatar,
                name: primaryName,
                bgCode: CustomAvatarColor.avatarColor(
                  content: contact.user.accountId,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: CopyMenuHelper.wrapWithCopyMenu(
                  name: primaryName,
                  id: accountId,
                  canCopyId: showId && accountId.isNotEmpty,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: MemberLevelName(
                              name: primaryLabel,
                              accountId: contact.user.accountId,
                              level: contact.user.mobile,
                              showLevelLabel: false,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              forceRedColor: isSystemAccount,
                              style: TextStyle(
                                fontSize: 20,
                                color: primaryTextColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (isSystemAccount) ...[
                            const SizedBox(width: 6),
                            CommonSvgPicture.asset(
                              'images/admin.svg',
                              package: 'nim_chatkit_ui',
                              width: 20,
                              height: 20,
                            ),
                          ]
                        ],
                      ),
                      if (isEnterpriseAccount) ...[
                        Text(
                          '@$enterpriseShort',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Color(0xFFF59A23),
                          ),
                        ),
                      ],
                      if (hasRemark) ...[
                        Text(
                          secondaryLabel ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            color: CommonColors.color_666666,
                          ),
                        ),
                      ],
                      if (showId && accountId.isNotEmpty) ...[
                        Text(
                          s.contactIdLabel(accountId),
                          style: const TextStyle(
                            fontSize: 14,
                            color: CommonColors.color_999999,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding:
              const EdgeInsets.only(left: 20, right: 20, top: 0, bottom: 16),
          child: Column(
            children: [
              if (contact.user.gender != CustomUserType.system) ...[
                const SizedBox(height: 20),
                if (!_isFriend &&
                    !_isAIUser &&
                    getIt<IMLoginService>().userInfo?.gender ==
                        CustomUserType.admin)
                  Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 44,
                              child: ElevatedButton(
                                onPressed: () {
                                  _addFriend(contact,
                                      mode: NIMFriendAddMode
                                          .nimFriendModeTypeApply);
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: CommonColors.color_337eff,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: Text(
                                  s.contactRequestAddFriend,
                                  style: const TextStyle(fontSize: 16),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 44,
                              child: ElevatedButton(
                                onPressed: () {
                                  _addFriend(contact,
                                      mode: NIMFriendAddMode
                                          .nimFriendModeTypeAdd);
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: CommonColors.color_337eff,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: Text(
                                  s.contactDirectAddFriend,
                                  style: const TextStyle(fontSize: 16),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton(
                      onPressed: () {
                        final account = contact.user.accountId;
                        if (account != null) {
                          if (_isFriend || _isAIUser) {
                            if (widget.fromP2PChat &&
                                Navigator.canPop(context)) {
                              Navigator.of(context).pop();
                            } else {
                              goToP2pChat(context, account);
                            }
                          } else {
                            _addFriend(contact);
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: CommonColors.color_337eff,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        _isFriend || _isAIUser
                            ? s.contactSendMessage
                            : s.contactAddFriend,
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                  ),
              ]
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEnterpriseInfoSection(
      ContactInfo contact, EnterpriseAccount enterpriseAccount) {
    final s = S.of(context);

    final sourceLabel = s.contactSourceWecom;
    final companyLabel = enterpriseAccount.enterprise;
    final certLabel = s.contactCertificateInfo;
    final realNameLabel = enterpriseAccount.realName;

    Widget buildItem(
      String title,
      String value, {
      VoidCallback? onTap,
      String? icon,
      Color? iconColor,
    }) {
      final row = Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            SizedBox(
              width: 80,
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  color: CommonColors.color_333333,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            SizedBox(width: 16),
            Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15,
                color: CommonColors.color_666666,
              ),
            ),
            if (icon != null) ...[
              const SizedBox(width: 6),
              CommonSvgPicture.asset(
                icon,
                width: 18,
                height: 18,
                color: iconColor,
              ),
            ],
            const Spacer(),
            if (onTap != null)
              const Icon(
                Icons.chevron_right,
                size: 20,
                color: CommonColors.color_999999,
              ),
          ],
        ),
      );

      if (onTap == null) {
        return row;
      }
      return InkWell(onTap: onTap, child: row);
    }

    return Column(
      children: [
        Container(
          width: double.infinity,
          color: const Color(0xFFF4F5F7),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
          child: Text(
            s.contactEnterpriseInfo,
            style: const TextStyle(
              fontSize: 14,
              color: CommonColors.color_666666,
            ),
          ),
        ),
        Container(
          color: Colors.white,
          child: Column(
            children: [
              buildItem(s.contactFrom, sourceLabel,
                  icon: 'assets/ic_wechat.svg'),
              _buildDivider(),
              buildItem(
                s.contactEnterprise,
                companyLabel,
                onTap: () => _openEnterprisePage(enterpriseAccount),
                icon: 'assets/ic_enterprise_check.svg',
                iconColor: const Color(0xff51ca7d),
              ),
              _buildDivider(),
              buildItem(
                s.contactCertification,
                certLabel,
                onTap: () => _openLicensePage(enterpriseAccount),
              ),
              _buildDivider(),
              buildItem(
                s.contactRealName,
                realNameLabel,
                onTap: () => _openRealNamePage(enterpriseAccount),
                icon: 'assets/ic_real_name.svg',
                iconColor: const Color(0xff0883f7),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Map<String, dynamic> _parseServerExtension(String? ext) {
    if (ext == null || ext.isEmpty) {
      return {};
    }
    try {
      final decoded = jsonDecode(ext);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      return {};
    } catch (_) {
      return {};
    }
  }

  String? _pickFirstNonEmpty(
      Map<String, dynamic> map, List<String> candidateKeys) {
    for (final key in candidateKeys) {
      final value = map[key];
      if (value == null) {
        continue;
      }
      final text = value.toString().trim();
      if (text.isNotEmpty) {
        return text;
      }
    }
    return null;
  }

  void _openLicensePage(EnterpriseAccount enterpriseAccount) {
    NavigationHelper.pushPage(context,
        (_) => LicensePreviewPage(enterpriseAccount: enterpriseAccount));
  }

  void _openEnterprisePage(EnterpriseAccount enterpriseAccount) {
    NavigationHelper.pushPage(context,
        (_) => EnterpriseInfoPage(enterpriseAccount: enterpriseAccount));
  }

  void _openRealNamePage(EnterpriseAccount enterpriseAccount) {
    NavigationHelper.pushPage(
        context, (_) => RealNameInfoPage(enterpriseAccount: enterpriseAccount));
  }

  Widget _buildProfileGroup(ContactInfo contact) {
    final s = S.of(context);
    final displayNickname = DisplayNameHelper.resolveFromContact(
      alias: null,
      nickname: contact.user.name,
      accountId: contact.user.accountId,
      useAlias: false,
    );

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.contactNickname,
            style: const TextStyle(
              fontSize: 15,
              color: CommonColors.color_666666,
            ),
          ),
          const SizedBox(height: 6),
          MemberLevelName(
            name: displayNickname,
            accountId: contact.user.accountId,
            level: contact.user.mobile,
            showLevelLabel: false,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            forceRedColor: contact.user.gender == CustomUserType.system,
            style: const TextStyle(
              fontSize: 15,
              color: CommonColors.color_333333,
            ),
          ),
          // const SizedBox(height: 18),
          // const Text(
          //   '个人简介',
          //   style: TextStyle(
          //     fontSize: 15,
          //     color: CommonColors.color_666666,
          //   ),
          // ),
          // const SizedBox(height: 6),
          // Text(
          //   intro,
          //   style: const TextStyle(
          //     fontSize: 14,
          //     color: CommonColors.color_999999,
          //   ),
          // ),
        ],
      ),
    );
  }

  Widget _buildSwitchGroup(ContactInfo contact) {
    final s = S.of(context);
    final bool notifyReady = _notifyEnabled != null && _settingsLoaded;
    final bool stickReady = _conversationId != null && _settingsLoaded;
    final bool doNotDisturb = _notifyEnabled == null ? false : !_notifyEnabled!;
    final isNormal =
        (getIt<IMLoginService>().userInfo?.gender ?? CustomUserType.normal) ==
            CustomUserType.normal;
    return Container(
      color: Colors.white,
      child: Column(
        children: [
          _buildSwitchRow(
            label: s.contactDoNotDisturb,
            value: doNotDisturb,
            enabled: notifyReady,
            onChanged: _handleDoNotDisturbChanged,
          ),
          _buildDivider(),
          _buildSwitchRow(
            label: s.contactStickConversation,
            value: _stickTop,
            enabled: stickReady,
            onChanged: _handleStickChanged,
          ),
          if (!isNormal) ...[
            _buildDivider(),
            _buildSwitchRow(
              label: s.contactBlockUser,
              value: _isBlackList,
              enabled: true,
              onChanged: (value) => _toggleBlackList(contact, value),
            ),
          ]
        ],
      ),
    );
  }

  Widget _buildNavigateGroup() {
    final s = S.of(context);
    final enabled = _conversationId != null;
    return Column(
      children: [
        if (getIt<IMLoginService>().userInfo?.gender == CustomUserType.admin)
          Container(
            color: Colors.white,
            child: InkWell(
              onTap: enabled ? _openMessageHistory : null,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                child: Row(
                  children: [
                    Text(
                      s.teamMessageHistory,
                      style: TextStyle(
                        fontSize: 15,
                        color: enabled
                            ? CommonColors.color_333333
                            : CommonColors.color_999999,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.chevron_right,
                      color: enabled
                          ? CommonColors.color_999999
                          : CommonColors.color_dbe0e8,
                    ),
                  ],
                ),
              ),
            ),
          ),
        Container(
          color: Colors.white,
          child: InkWell(
            onTap: enabled ? _openChatHistory : null,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(
                children: [
                  Text(
                    s.contactFindChatContent,
                    style: TextStyle(
                      fontSize: 15,
                      color: enabled
                          ? CommonColors.color_333333
                          : CommonColors.color_999999,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.chevron_right,
                    color: enabled
                        ? CommonColors.color_999999
                        : CommonColors.color_dbe0e8,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDangerGroup(ContactInfo contact) {
    final s = S.of(context);
    final isNormal =
        (getIt<IMLoginService>().userInfo?.gender ?? CustomUserType.normal) ==
            CustomUserType.normal;
    return Container(
      color: Colors.white,
      child: Column(
        children: [
          _buildDangerRow(s.contactClearChatHistory, _confirmClearChatHistory),
          if (!isNormal) ...[
            _buildDivider(),
            _buildDangerRow(
                s.contactDeleteFriendAction, () => _deleteFriend(contact)),
          ]
        ],
      ),
    );
  }

  Widget _buildBlacklistNotice() {
    final s = S.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.error_outline,
          color: Color(0xFFE6605C),
          size: 20,
        ),
        const SizedBox(width: 8),
        Text(
          s.contactBlacklistNotice,
          style: const TextStyle(
            fontSize: 14,
            color: CommonColors.color_333333,
          ),
        ),
      ],
    );
  }

  Widget _buildBody(AsyncSnapshot<ContactInfo?> snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(child: CircularProgressIndicator());
    }
    final contact = snapshot.data;
    if (contact == null) {
      return const SizedBox.shrink();
    }
    final enterpriseAccount =
        EnterpriseAccount.fromJson(_parseServerExtension(contact.user.email));

    final children = <Widget>[
      _buildHeader(contact, enterpriseAccount),
    ];

    if (enterpriseAccount != null) {
      children.addAll([
        _buildEnterpriseInfoSection(contact, enterpriseAccount),
        _buildSectionSpacing(),
      ]);
    }
    if (_isFriend && contact.user.gender != CustomUserType.system) {
      children.addAll([
        // _buildProfileGroup(contact),
        // _buildSectionSpacing(),
        _buildSwitchGroup(contact),
      ]);
      if (_conversationId != null) {
        children.addAll([
          _buildSectionSpacing(),
          _buildNavigateGroup(),
        ]);
      }
      children.addAll([
        _buildSectionSpacing(),
        _buildDangerGroup(contact),
      ]);
    }

    if (_isBlackList) {
      children.addAll([
        _buildSectionSpacing(),
        _buildBlacklistNotice(),
      ]);
    }

    return SafeArea(
      child: ListView(
        padding: EdgeInsets.zero,
        children: children,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ContactInfo?>(
      future: _contactFuture,
      builder: (context, snapshot) {
        final s = S.of(context);
        final contact = snapshot.data;
        return TransparentScaffold(
          backgroundColor: const Color(0xFFF4F5F7),
          title: '',
          leading: IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            splashRadius: 20,
            icon: const Icon(
              Icons.arrow_back_ios_new,
              color: CommonColors.color_337eff,
              size: 20,
            ),
          ),
          actions: _isFriend && contact != null
              ? [
                  TextButton(
                    onPressed: () => _openAliasEditor(contact),
                    child: Text(
                      s.contactProfileEdit,
                      style: const TextStyle(
                        fontSize: 16,
                        color: CommonColors.color_337eff,
                      ),
                    ),
                  ),
                ]
              : null,
          body: _buildBody(snapshot),
        );
      },
    );
  }
}
