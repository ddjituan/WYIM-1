// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:convert';

import 'package:common/common.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/contact/contact_provider.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_chatkit/services/message/nim_chat_cache.dart';
import 'package:nim_core_v2/nim_core.dart';

const _teamMemberFetchTtlMs = 5000;

class _TeamMemberFetchCacheEntry {
  _TeamMemberFetchCacheEntry(this.future, this.expireAtMillis);

  final Future<NIMResult<List<NIMTeamMember>>> future;
  final int expireAtMillis;
}

final Map<String, _TeamMemberFetchCacheEntry> _teamMemberFetchCache = {};

bool isPrivilegedTeamMemberRole(NIMTeamMemberRole? role) {
  return role == NIMTeamMemberRole.memberRoleOwner ||
      role == NIMTeamMemberRole.memberRoleManager;
}

bool canOpenRestrictedTeamMemberProfileByRole({
  required bool restrictForNormalMembers,
  required NIMTeamMemberRole? currentRole,
  required NIMTeamMemberRole? targetRole,
  required String? targetAccountId,
  String? currentAccountId,
}) {
  if (!restrictForNormalMembers) {
    return true;
  }

  final resolvedCurrentAccountId =
      currentAccountId ?? getIt<IMLoginService>().userInfo?.accountId;
  if (targetAccountId?.isNotEmpty == true &&
      targetAccountId == resolvedCurrentAccountId) {
    return true;
  }

  if (currentRole != NIMTeamMemberRole.memberRoleNormal) {
    return true;
  }

  return isPrivilegedTeamMemberRole(targetRole);
}

Future<bool> canOpenTeamMemberProfile({
  required String teamId,
  required NIMTeamType teamType,
  required String? targetAccountId,
  required bool restrictForNormalMembers,
  NIMTeamMemberRole? currentRole,
  String? currentAccountId,
}) async {
  if (targetAccountId?.isNotEmpty != true) {
    return false;
  }

  if (!restrictForNormalMembers) {
    return true;
  }

  final resolvedCurrentAccountId =
      currentAccountId ?? getIt<IMLoginService>().userInfo?.accountId;
  if (targetAccountId == resolvedCurrentAccountId) {
    return true;
  }

  if (currentRole != NIMTeamMemberRole.memberRoleNormal) {
    return true;
  }

  final cached = NIMChatCache.instance.getTeamMember(targetAccountId!, teamId);
  NIMTeamMemberRole? targetRole = cached?.teamInfo.memberRole;
  if (targetRole == null) {
    final result =
        await getTeamMemberListByIdsDedup(teamId, teamType, [targetAccountId]);
    if (result.isSuccess && result.data?.isNotEmpty == true) {
      targetRole = result.data!.first.memberRole;
    }
  }

  return canOpenRestrictedTeamMemberProfileByRole(
    restrictForNormalMembers: restrictForNormalMembers,
    currentRole: currentRole,
    targetRole: targetRole,
    targetAccountId: targetAccountId,
    currentAccountId: resolvedCurrentAccountId,
  );
}

Future<NIMResult<List<NIMTeamMember>>> getTeamMemberListByIdsDedup(
    String teamId, NIMTeamType teamType, List<String> accIds) {
  final now = DateTime.now().millisecondsSinceEpoch;
  final normalized = accIds.toSet().toList()..sort();
  final key = '$teamId-${teamType.index}-${normalized.join(',')}';
  final cached = _teamMemberFetchCache[key];
  if (cached != null && cached.expireAtMillis > now) {
    LogUtils.instance.w('TeamMemberDedup',
        'hit teamId=$teamId type=${teamType.index} count=${normalized.length}');
    return cached.future;
  }

  final future = NimCore.instance.teamService
      .getTeamMemberListByIds(teamId, teamType, normalized);
  LogUtils.instance.w('TeamMemberDedup',
      'miss teamId=$teamId type=${teamType.index} count=${normalized.length}');
  _teamMemberFetchCache[key] =
      _TeamMemberFetchCacheEntry(future, now + _teamMemberFetchTtlMs);

  future.whenComplete(() {
    final entry = _teamMemberFetchCache[key];
    if (entry != null && entry.future == future) {
      _teamMemberFetchCache.remove(key);
    }
  });

  return future;
}

extension MessageUserHelper on String {
  Future<String> getUserName({bool needAlias = true}) async {
    return getIt<ContactProvider>().getContact(this).then((value) {
      if (value != null) {
        return DisplayNameHelper.resolve(
          displayName: value.getName(needAlias: needAlias),
          accountId: value.user.accountId ?? this,
        );
      }
      return DisplayNameHelper.resolve(
        displayName: this,
        accountId: this,
      );
    });
  }

  Future<String?> getAvatar() async {
    return getIt<ContactProvider>()
        .getContact(this, needFriend: false)
        .then((value) {
      if (value != null) {
        return value.user.avatar;
      } else {
        return null;
      }
    });
  }

  Future<EnterpriseAccount?> getEnterpriseAccount() async {
    return getIt<ContactProvider>()
        .getContact(this, needFriend: false)
        .then((value) {
      if (value != null && value.user.email != null) {
        try {
          return EnterpriseAccount.fromJson(jsonDecode(value.user.email!));
        } catch (e) {
          return null;
        }
      } else {
        return null;
      }
    });
  }

  Future<UserAvatarInfo> getUserInfo() async {
    String name = await getUserName();
    String? avatar = await getAvatar();
    return UserAvatarInfo(name, avatar: avatar);
  }

  UserAvatarInfo getCacheAvatar(String nick) {
    var contact = getIt<ContactProvider>().getContactInCache(this);
    if (contact != null) {
      final visibleName = DisplayNameHelper.resolve(
        displayName: contact.getName(),
        accountId: contact.user.accountId ?? this,
      );
      return UserAvatarInfo(
        visibleName,
        avatar: contact.user.avatar,
        avatarName: contact.getName(needAlias: false),
      );
    }
    return UserAvatarInfo(
      DisplayNameHelper.resolve(displayName: nick, accountId: this),
      avatarName: nick,
    );
  }
}

Future<String> getUserNickInTeam(String tId, String accId,
    {bool showAlias = true}) async {
  try {
    var teamUserInfo = NIMChatCache.instance.getTeamMember(accId, tId);
    if (teamUserInfo != null) {
      return DisplayNameHelper.resolve(
        displayName: teamUserInfo.getName(needAlias: showAlias),
        accountId: accId,
      );
    } else {
      var teamMember = await getTeamMemberListByIdsDedup(
          tId, NIMTeamType.typeNormal, [accId]);
      var userInfo = await getIt<ContactProvider>().getContact(accId);
      if (showAlias && userInfo?.friend?.alias?.isNotEmpty == true) {
        return DisplayNameHelper.resolve(
          displayName: userInfo!.friend!.alias!,
          accountId: accId,
        );
      } else if (teamMember.data?.isNotEmpty == true &&
          teamMember.data?[0].teamNick?.isNotEmpty == true) {
        return DisplayNameHelper.resolve(
          displayName: teamMember.data![0].teamNick!,
          accountId: accId,
        );
      } else {
        final rawName = userInfo?.user.name?.isNotEmpty == true
            ? userInfo!.user.name!
            : accId;
        return DisplayNameHelper.resolve(
          displayName: rawName,
          accountId: accId,
        );
      }
    }
  } catch (e, st) {
    LogUtils.instance.e('teamService', "${e.toString()} $st");
    return '';
  }
}

Future<String> getEditedMessageDisplayName(
  String teamId,
  String accId, {
  NIMTeamType teamType = NIMTeamType.typeNormal,
}) async {
  if (accId.isEmpty) {
    return accId;
  }
  final currentUser = getIt<IMLoginService>().userInfo;
  if (currentUser?.accountId == accId) {
    return '你';
  }
  try {
    final contact =
        await getIt<ContactProvider>().getContact(accId, needFriend: false);
    if (contact?.friend?.alias?.isNotEmpty == true) {
      return DisplayNameHelper.resolve(
        displayName: contact!.friend!.alias!,
        accountId: accId,
      );
    }
    final cachedMember = NIMChatCache.instance.getTeamMember(accId, teamId);
    final cachedTeamNick = cachedMember?.getName(needAlias: false);
    if (cachedTeamNick?.isNotEmpty == true) {
      return DisplayNameHelper.resolve(
        displayName: cachedTeamNick!,
        accountId: accId,
      );
    }
    final teamMemberResult = await getTeamMemberListByIdsDedup(
      teamId,
      teamType,
      [accId],
    );
    for (final member in teamMemberResult.data ?? const <NIMTeamMember>[]) {
      if (member.accountId == accId && member.teamNick?.isNotEmpty == true) {
        return DisplayNameHelper.resolve(
          displayName: member.teamNick!,
          accountId: accId,
        );
      }
    }
    if (contact?.user.name?.isNotEmpty == true) {
      return DisplayNameHelper.resolve(
        displayName: contact!.user.name!,
        accountId: accId,
      );
    }
  } catch (_) {}
  return DisplayNameHelper.resolve(displayName: accId, accountId: accId);
}

class UserAvatarInfo {
  String name;

  String? avatar;

  String? avatarName;

  UserAvatarInfo(this.name, {this.avatar, this.avatarName});
}
