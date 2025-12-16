import 'package:nim_chatkit/model/hit_type.dart';
import 'package:nim_chatkit/model/search_info.dart';
import 'package:nim_chatkit/repo/text_search.dart';
import 'package:nim_core_v2/nim_core.dart';

class CustomSearchInfo {
  late RecordHitInfo? hitInfo;
  late HitType hitType;
  late CustomSearchType type;
  late SearchInfo? oldInfo;
  late NIMMessageSearchItem? messageItem;
  late NIMConversation? conversation;
  NIMMessage? singleMessage;
  String? conversationDisplayName;
  bool isMessageAggregate = false;
  int aggregateCount = 0;
  bool scopedMessageSearch = false;
  String? senderDisplayName;

  CustomSearchInfo();

  CustomSearchInfo.fromOldSearchInfo(SearchInfo old) {
    hitInfo = old.hitInfo;
    hitType = old.hitType;
    oldInfo = old;
    switch (old.getType()) {
      case SearchType.contact:
        type = CustomSearchType.contact;
        break;
      case SearchType.normalTeam:
        type = CustomSearchType.normalTeam;
        break;
      case SearchType.advancedTeam:
        type = CustomSearchType.advancedTeam;
        break;
    }
  }

  CustomSearchInfo.fromMessageSearch(NIMMessageSearchItem item, String keyword,
      {NIMConversation? conv,
      NIMMessage? message,
      String? displayName,
      bool scoped = false,
      String? senderName}) {
    messageItem = item;
    conversation = conv;
    type = CustomSearchType.message;
    hitType = HitType.none;
    hitInfo = RecordHitInfo(0, keyword.length);
    singleMessage = message;
    conversationDisplayName = displayName;
    aggregateCount = item.count;
    scopedMessageSearch = scoped;
    isMessageAggregate = message == null;
    senderDisplayName = senderName;
  }
}

enum CustomSearchType {
  contact,
  normalTeam,
  advancedTeam,
  message,
}

extension SearchInfoExtension on List<SearchInfo> {
  List<CustomSearchInfo> toCustomSearchInfoList() {
    return this.map((e) => CustomSearchInfo.fromOldSearchInfo(e)).toList();
  }
}
