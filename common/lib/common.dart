export 'package:common/encrypt.dart';
export 'package:common/utils/string_utils.dart';
export 'package:common/utils/display_name_helper.dart';
export 'package:common/avatar.dart';
export 'package:common/string_offset.dart';
export 'package:common/utils/toast.dart';
export 'package:common/utils/log_utils.dart';
export 'package:common/enterprise_account.dart';
export 'package:common/global.dart';
export 'package:common/user_type.dart';
export 'package:common/user_profile_fields.dart';
export 'package:common/google_translate_service.dart';
export 'package:common/other_settings_settings.dart';
export 'package:common/utils/composing_safe_length_formatter.dart';
export 'package:common/chat_money_message.dart';
export 'package:common/money_api_service.dart';
export 'package:common/money_pending_store.dart';
export 'package:common/money_action_expired_store.dart';
export 'package:common/lucky_bag_models.dart';
export 'package:common/lucky_bag_api_service.dart';
export 'package:common/lucky_bag_joined_store.dart';
export 'package:common/balance_log_models.dart';
export 'package:common/balance_log_service.dart';
export 'package:common/remote_json_file.dart';
export 'package:common/system_accounts.dart';
export 'package:common/widgets/member_level_name.dart';
export 'package:common/embedded_assets.dart';

// 禁止撤回
const String kTeamExtensionForbidRecall = 'yxForbidMemberRecall';
// 禁止加好友
const String kTeamExtensionForbidAddFriend = 'yxForbidMemberAddFriend';
// 仅文本消息
const String kTeamExtensionTextOnlyMode = 'yxTextOnlyMode';
// 群公告弹窗
const String kTeamExtensionAnnouncePopupRemind = 'yxAnnouncePopupRemind';
// 群公告更新时间戳
const String kTeamExtensionAnnounceTimestamp = 'yxAnnouncePopupTimestamp';
// 发送消息间隔
const String kTeamExtensionSpeakInterval = 'yxSpeakIntervalSeconds';
// 虚拟人数
const String kTeamExtensionVirtualMemberCount = 'yxVirtualMemberCount';
// 群敏感词（每行一个）
const String kTeamExtensionSensitiveWords = 'yxSensitiveWords';
// 群敏感词输入字数上限
const int kTeamExtensionSensitiveWordsMaxLength = 500;
// 群 serverExtension 编码后字节上限（平台最大 2048，预留 2 字节）
const int kTeamServerExtensionMaxBytes = 2046;
// 群置顶消息缓存
const String kTeamTopMessageKey = 'topMessage';
const String kTeamTopMessageAltKey = 'yxTopMessage';
const String kTeamLastOptKey = 'lastOpt';

const String kCustomMessageNamecardKey = 'namecard';
const String kCustomMessageStickerKey = 'sticker';

const validKeyStart = ['http://jd.com/', 'https://jd.com/'];

const String googleAPIKey = 'AIzaSyD4BdrKc_73xfgf1DDKblzHc3OIW9qxjsM';
