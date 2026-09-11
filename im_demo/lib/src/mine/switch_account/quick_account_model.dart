import 'package:common/utils/display_name_helper.dart';

class QuickAccount {
  QuickAccount({
    required this.account,
    required this.password,
    this.rememberPassword = true,
    this.nickname,
    this.avatar,
    this.groupId,
    this.remark,
  });

  final String account;
  final String password;
  final bool rememberPassword;
  final String? nickname;
  final String? avatar;
  final String? groupId;
  final String? remark;

  QuickAccount copyWith({
    String? account,
    String? password,
    bool? rememberPassword,
    String? nickname,
    String? avatar,
    String? groupId,
    bool clearGroupId = false,
    String? remark,
    bool clearRemark = false,
  }) {
    return QuickAccount(
      account: account ?? this.account,
      password: password ?? this.password,
      rememberPassword: rememberPassword ?? this.rememberPassword,
      nickname: nickname ?? this.nickname,
      avatar: avatar ?? this.avatar,
      groupId: clearGroupId ? null : (groupId ?? this.groupId),
      remark: clearRemark ? null : (remark ?? this.remark),
    );
  }

  String get displayName {
    final String raw;
    if (remark != null && remark!.trim().isNotEmpty) {
      raw = remark!.trim();
    } else if (nickname != null && nickname!.trim().isNotEmpty) {
      raw = nickname!.trim();
    } else {
      raw = account;
    }
    return DisplayNameHelper.resolve(
      displayName: raw,
      accountId: account,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'account': account,
      'password': password,
      'rememberPassword': rememberPassword,
      'nickname': nickname,
      'avatar': avatar,
      'groupId': groupId,
      'remark': remark,
    };
  }

  factory QuickAccount.fromJson(Map<String, dynamic> json) {
    return QuickAccount(
      account: json['account'] as String,
      password: (json['password'] as String?) ?? '',
      rememberPassword: json['rememberPassword'] as bool? ??
          ((json['password'] as String?)?.isNotEmpty ?? false),
      nickname: json['nickname'] as String?,
      avatar: json['avatar'] as String?,
      groupId: json['groupId'] as String?,
      remark: json['remark'] as String?,
    );
  }
}

class QuickAccountGroup {
  QuickAccountGroup({
    required this.id,
    required this.name,
    required this.sortOrder,
  });

  final String id;
  final String name;
  final int sortOrder;

  QuickAccountGroup copyWith({String? name, int? sortOrder}) {
    return QuickAccountGroup(
      id: id,
      name: name ?? this.name,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'sortOrder': sortOrder,
    };
  }

  factory QuickAccountGroup.fromJson(Map<String, dynamic> json) {
    return QuickAccountGroup(
      id: json['id'] as String,
      name: (json['name'] as String?) ?? '',
      sortOrder: json['sortOrder'] is int
          ? json['sortOrder'] as int
          : int.tryParse('${json['sortOrder']}') ?? 0,
    );
  }
}

class QuickAccountSnapshot {
  QuickAccountSnapshot({
    required this.accounts,
    required this.groups,
  });

  final List<QuickAccount> accounts;
  final List<QuickAccountGroup> groups;
}
