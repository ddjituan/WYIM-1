// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:convert';

import 'package:common/common.dart';
import 'package:nim_chatkit_ui/helper/display_name_extensions.dart';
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
        return value.getVisibleName(needAlias: needAlias);
      }
      return DisplayNameHelper.resolve(
        displayName: '',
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
      final visibleName = contact.getVisibleName();
      return UserAvatarInfo(
        visibleName,
        avatar: contact.user.avatar,
        avatarName: contact.getName(needAlias: false),
      );
    }
    return UserAvatarInfo(
      DisplayNameHelper.resolve(displayName: '', accountId: this),
      avatarName: nick,
    );
  }
}

Future<String> getUserNickInTeam(String tId, String accId,
    {bool showAlias = true}) async {
  try {
    var teamUserInfo = NIMChatCache.instance.getTeamMember(accId, tId);
    if (teamUserInfo != null) {
      return teamUserInfo.getVisibleName(needAlias: showAlias);
    } else {
      var teamMember = await getTeamMemberListByIdsDedup(
          tId, NIMTeamType.typeNormal, [accId]);
      var userInfo = await getIt<ContactProvider>().getContact(accId);
      final member = teamMember.data?.isNotEmpty == true
          ? teamMember.data!.first
          : null;
      return DisplayNameHelper.resolveFromTeamMember(
        alias: showAlias ? userInfo?.friend?.alias : null,
        teamNick: member?.teamNick,
        nickname: userInfo?.user.name,
        accountId: accId,
        useAlias: showAlias,
      );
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
    final cachedMember = NIMChatCache.instance.getTeamMember(accId, teamId);
    if (cachedMember != null) {
      return cachedMember.getVisibleName(needAlias: true, needTeamNick: true);
    }
    final teamMemberResult = await getTeamMemberListByIdsDedup(
      teamId,
      teamType,
      [accId],
    );
    NIMTeamMember? member;
    for (final item in teamMemberResult.data ?? const <NIMTeamMember>[]) {
      if (item.accountId == accId) {
        member = item;
        break;
      }
    }
    return DisplayNameHelper.resolveFromTeamMember(
      alias: contact?.friend?.alias,
      teamNick: member?.teamNick,
      nickname: contact?.user.name,
      accountId: accId,
    );
  } catch (_) {}
  return DisplayNameHelper.resolve(displayName: '', accountId: accId);
}

class UserAvatarInfo {
  String name;

  String? avatar;

  String? avatarName;

  UserAvatarInfo(this.name, {this.avatar, this.avatarName});
}
