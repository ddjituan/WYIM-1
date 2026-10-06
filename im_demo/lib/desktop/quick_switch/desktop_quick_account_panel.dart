import 'dart:async';

import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nim_chatkit/im_kit_client.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:laicai_chat/l10n/S.dart';

import 'package:laicai_chat/src/mine/switch_account/quick_account_model.dart';
import 'package:laicai_chat/src/mine/switch_account/switch_account_login_page.dart';
import 'package:laicai_chat/src/mine/switch_account/switch_account_manager.dart';
import 'package:laicai_chat/src/mine/switch_account/switch_account_page.dart';
import 'package:laicai_chat/src/auth/auto_login_storage.dart';

import 'quick_account_store.dart';

class DesktopQuickAccountPanel extends StatefulWidget {
  const DesktopQuickAccountPanel({Key? key}) : super(key: key);

  @override
  State<DesktopQuickAccountPanel> createState() =>
      _DesktopQuickAccountPanelState();
}

class _DesktopQuickAccountPanelState extends State<DesktopQuickAccountPanel> {
  late final QuickAccountStore _store;
  late final SwitchAccountManager _manager;
  final IMLoginService _loginService = getIt<IMLoginService>();
  final ScrollController _scrollController = ScrollController();
  String? _switchingAccount;
  final Map<String, String> _accountErrors = <String, String>{};
  final Set<String> _collapsedGroups = <String>{};
  bool _isRefreshing = false;
  static const double _panelWidth = 260;
  static const Color _panelBackground = Color(0xFFF5F6FA);
  static const Color _panelBorderColor = Color(0xFFE4E6EB);
  static const Color _primaryTextColor = Color(0xFF111927);
  static const Color _secondaryTextColor = Color(0xFF6B7280);
  static const Color _cardBorderColor = Color(0xFFD5DAE1);
  static const Color _accentColor = Color(0xFF3B82F6);

  @override
  void initState() {
    super.initState();
    _store = QuickAccountStore();
    _manager = SwitchAccountManager(context);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _store,
      builder: (context, _) {
        if (!_store.isReady) {
          return _buildShell(
            child: const Center(
              child: CircularProgressIndicator(strokeWidth: 2.4),
            ),
          );
        }
        return _buildShell(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context),
              const Divider(color: Color(0x331E2A40), height: 1),
              Expanded(
                child: Scrollbar(
                  controller: _scrollController,
                  thumbVisibility: true,
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(6, 12, 6, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildUngroupedList(
                          _store.accounts
                              .where((element) => element.groupId == null)
                              .toList(),
                        ),
                        for (final group in _store.groups)
                          _buildGroupSection(
                            group,
                            _store.accounts
                                .where((element) => element.groupId == group.id)
                                .toList(),
                          ),
                        const SizedBox(height: 24),
                        if (_store.accounts.isEmpty)
                          _emptyHint(
                            title: S.of(context).quickAccountEmptyTitle,
                            subtitle: S.of(context).quickAccountEmptySubtitle,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildShell({required Widget child}) {
    return Container(
      width: _panelWidth,
      decoration: BoxDecoration(
        color: _panelBackground,
        border: Border(right: BorderSide(color: _panelBorderColor, width: 1)),
      ),
      child: child,
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 16),
      child: Row(
        children: [
          Flexible(
            flex: 5,
            child: Text(
              S.of(context).homeQuickAccountPanelLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: _primaryTextColor,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const Spacer(),
          IconButton(
            splashRadius: 18,
            padding: EdgeInsets.zero,
            icon: _isRefreshing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(_primaryTextColor),
                    ),
                  )
                : const Icon(
                    Icons.refresh,
                    color: _primaryTextColor,
                    size: 18,
                  ),
            tooltip: S.of(context).quickAccountRefresh,
            onPressed: _isRefreshing ? null : _handleRefresh,
          ),
          IconButton(
            splashRadius: 18,
            padding: EdgeInsets.zero,
            icon: const Icon(
              Icons.add,
              color: _primaryTextColor,
              size: 18,
            ),
            tooltip: S.of(context).quickAccountAddGroup,
            onPressed: _showGroupDialog,
          ),
          IconButton(
            splashRadius: 18,
            padding: EdgeInsets.zero,
            icon: const Icon(
              Icons.person_add,
              color: _primaryTextColor,
              size: 18,
            ),
            tooltip: S.of(context).quickAccountAddAccount,
            onPressed: () => _handleAddAccount(),
          ),
        ],
      ),
    );
  }

  Widget _buildUngroupedList(List<QuickAccount> accounts) {
    if (accounts.isEmpty) {
      return const SizedBox.shrink();
    }
    return _accountColumn(groupId: null, accounts: accounts);
  }

  Widget _buildGroupSection(
    QuickAccountGroup group,
    List<QuickAccount> accounts,
  ) {
    return _buildGroupBlock(
      title: group.name.isEmpty
          ? S.of(context).quickAccountUnnamedGroup
          : group.name,
      groupKey: group.id,
      groupId: group.id,
      accounts: accounts,
      group: group,
    );
  }

  Widget _buildGroupBlock({
    required String title,
    required String groupKey,
    required String? groupId,
    required List<QuickAccount> accounts,
    QuickAccountGroup? group,
  }) {
    final collapsed = _collapsedGroups.contains(groupKey);
    final countLabel = accounts.isEmpty ? '' : '${accounts.length}';
    const EdgeInsets padding = EdgeInsets.only(top: 1);
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DragTarget<_QuickAccountDragPayload>(
            onWillAccept: (data) => data != null,
            onAccept: (payload) {
              unawaited(
                _store.moveAccount(
                  account: payload.account.account,
                  targetGroupId: groupId,
                ),
              );
            },
            builder: (context, candidate, rejected) {
              final isActive = candidate.isNotEmpty;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _toggleGroup(groupKey),
                onSecondaryTapDown: group == null
                    ? null
                    : (details) => _showGroupContextMenu(
                          group,
                          details.globalPosition,
                        ),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  margin: const EdgeInsets.symmetric(vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isActive ? _accentColor : _panelBorderColor,
                    ),
                    boxShadow: isActive
                        ? [
                            BoxShadow(
                              color: _accentColor.withOpacity(0.12),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    children: [
                      AnimatedRotation(
                        turns: collapsed ? -0.25 : 0,
                        duration: const Duration(milliseconds: 180),
                        child: const Icon(
                          Icons.arrow_drop_down,
                          size: 20,
                          color: _secondaryTextColor,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            color: _primaryTextColor,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (countLabel.isNotEmpty)
                        Text(
                          countLabel,
                          style: const TextStyle(
                            color: _secondaryTextColor,
                            fontSize: 11,
                          ),
                        ),
                      if (group != null) ...[
                        _groupActionButton(
                          icon: Icons.edit_outlined,
                          tooltip: S.of(context).quickAccountEditGroup,
                          onTap: () => _showGroupDialog(group: group),
                        ),
                        _groupActionButton(
                          icon: Icons.person_add_alt_1,
                          tooltip: S.of(context).quickAccountAddAccount,
                          onTap: () =>
                              _handleAddAccount(targetGroupId: group.id),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
          if (!collapsed) ...[
            _accountColumn(groupId: groupId, accounts: accounts),
          ],
        ],
      ),
    );
  }

  Widget _accountColumn({
    required String? groupId,
    required List<QuickAccount> accounts,
  }) {
    final children = <Widget>[];
    for (final account in accounts) {
      children.add(_dropGap(groupId: groupId, beforeAccount: account));
      children.add(_buildAccountCard(account));
    }
    children.add(
      _dropGap(groupId: groupId, beforeAccount: null),
    );
    return Column(children: children);
  }

  Widget _buildAccountCard(QuickAccount account) {
    final isCurrent = _loginService.userInfo?.accountId == account.account;
    final isSwitching = _switchingAccount == account.account;
    final errorText = _accountErrors[account.account];

    if (isCurrent && errorText != null) {
      _clearAccountErrorAfterBuild(account.account);
    }
    final avatar = CustomAvatar(
      width: 32,
      height: 32,
      avatar: account.avatar,
      name: account.nickname,
      bgCode: CustomAvatarColor.avatarColor(content: account.account),
    );
    final hasRemark = (account.remark?.trim().isNotEmpty ?? false);
    final primaryText =
        hasRemark ? account.remark!.trim() : account.displayName;
    final secondaryText =
        hasRemark ? account.nickname ?? account.account : null;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _handleSwitch(account, isCurrent),
      onSecondaryTapDown: (details) =>
          _showAccountContextMenu(account, details.globalPosition),
      child: Draggable<_QuickAccountDragPayload>(
        feedback: _draggingAvatar(account),
        data: _QuickAccountDragPayload(account),
        childWhenDragging: Opacity(opacity: 0.3, child: avatar),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isCurrent ? _accentColor : _cardBorderColor,
            ),
          ),
          child: Row(
            children: [
              avatar,
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      primaryText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _primaryTextColor,
                        fontSize: hasRemark ? 13 : 14,
                        fontWeight:
                            hasRemark ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                    if (secondaryText != null)
                      Text(
                        secondaryText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _secondaryTextColor,
                          fontSize: 11,
                        ),
                      ),
                  ],
                ),
              ),
              if (isCurrent)
                _tagChip(S.of(context).quickAccountCurrentTag,
                    const Color(0xFF22D3EE))
              else if (errorText != null)
                Tooltip(
                  message: errorText,
                  waitDuration: const Duration(milliseconds: 300),
                  child: const Icon(
                    Icons.error_outline,
                    color: Colors.red,
                    size: 16,
                  ),
                )
              else if (isSwitching)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 1.6),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _draggingAvatar(QuickAccount account) {
    return Material(
      color: Colors.transparent,
      child: Opacity(
        opacity: 0.9,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _accentColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CustomAvatar(
                width: 32,
                height: 32,
                avatar: account.avatar,
                name: account.displayName,
                bgCode: CustomAvatarColor.avatarColor(
                  content: account.account,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                account.displayName,
                style: const TextStyle(
                  color: _primaryTextColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tagChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _dropGap({
    required String? groupId,
    required QuickAccount? beforeAccount,
  }) {
    return DragTarget<_QuickAccountDragPayload>(
      onWillAccept: (data) => data != null,
      onAccept: (payload) {
        unawaited(
          _store.moveAccount(
            account: payload.account.account,
            targetGroupId: groupId,
            beforeAccount: beforeAccount?.account,
          ),
        );
      },
      builder: (context, candidateData, rejected) {
        final isActive = candidateData.isNotEmpty;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: isActive ? 18 : 2,
          margin: const EdgeInsets.symmetric(vertical: 1),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color:
                isActive ? _accentColor.withOpacity(0.15) : Colors.transparent,
          ),
        );
      },
    );
  }

  Widget _emptyHint({required String title, required String subtitle}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _cardBorderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(color: _primaryTextColor, fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(color: _secondaryTextColor, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Future<void> _handleRefresh() async {
    if (_isRefreshing) {
      return;
    }
    setState(() {
      _isRefreshing = true;
    });
    try {
      await _store.refresh();
    } catch (_) {
      ChatToast.toast(S.of(context).quickAccountRefreshFailed);
    } finally {
      if (!mounted) {
        return;
      }
      setState(() {
        _isRefreshing = false;
      });
    }
  }

  Future<void> _handleAddAccount({String? targetGroupId}) async {
    final previousCredentials = await AutoLoginStorage.load();
    QuickAccount? addedAccount;
    final shouldRestore = previousCredentials != null;
    if (shouldRestore) {
      try {
        await IMKitClient.logoutIM();
      } catch (_) {
        // ignore logout failure and continue
      }
    }
    try {
      addedAccount = await Navigator.of(context).push<QuickAccount?>(
        MaterialPageRoute(builder: (_) => const SwitchAccountLoginPage()),
      );
    } finally {
      if (shouldRestore && addedAccount == null) {
        final creds = previousCredentials;
        await _manager.loginAndCache(
          creds.account,
          creds.password,
        );
      }
    }
    if (addedAccount != null && targetGroupId != null) {
      final accountId = addedAccount.account;
      if (!_store.accounts.any((a) => a.account == accountId)) {
        await _store.waitForAccount(accountId);
      }
      if (_store.accounts.any((a) => a.account == accountId)) {
        await _store.moveAccount(
          account: accountId,
          targetGroupId: targetGroupId,
        );
      }
    }
  }

  Widget _groupActionButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return InkWell(
      child: Tooltip(
        message: tooltip,
        child: Container(
          color: Colors.transparent,
          width: 24,
          height: 24,
          child: Icon(icon, size: 16, color: _secondaryTextColor),
        ),
      ),
      onTap: onTap,
    );
  }

  // ignore: unused_element
  Future<void> _openManagePage() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SwitchAccountPage()),
    );
  }

  Future<void> _handleSwitch(QuickAccount account, bool isCurrent) async {
    if (isCurrent || _switchingAccount != null) {
      return;
    }
    setState(() {
      _switchingAccount = account.account;
      _accountErrors.remove(account.account);
    });
    final result = await _manager.switchToAccount(account);
    if (!mounted) {
      return;
    }
    setState(() {
      _switchingAccount = null;
    });
    if (result.needsPassword) {
      await Navigator.of(context).push<QuickAccount?>(
        MaterialPageRoute(
          builder: (_) => SwitchAccountLoginPage(
            initialAccount: account.account,
            initialPassword: '',
          ),
        ),
      );
      return;
    }

    final msg = result.errorMessage;
    if (!result.isSuccess) {
      final text = msg ?? S.of(context).quickAccountSwitchFailed;
      setState(() {
        _accountErrors[account.account] = text;
      });
      await Navigator.of(context).push<QuickAccount?>(
        MaterialPageRoute(
          builder: (_) => SwitchAccountLoginPage(
            initialAccount: account.account,
            initialPassword: account.rememberPassword ? account.password : '',
          ),
        ),
      );
      if (mounted) {
        ChatToast.toast(text);
      }
    } else {
      setState(() {
        _accountErrors.remove(account.account);
        if (msg != null && msg.isNotEmpty) {
          // 即便回滚成功，也把目标账号的错误展示出来。
          _accountErrors[account.account] = msg;
        }
      });
      if (msg != null && msg.isNotEmpty) {
        ChatToast.toast(msg);
      }
    }
  }

  void _clearAccountErrorAfterBuild(String accountId) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!_accountErrors.containsKey(accountId)) return;
      setState(() {
        _accountErrors.remove(accountId);
      });
    });
  }

  Future<void> _showRemarkDialog(QuickAccount account) async {
    final controller = TextEditingController(text: account.remark ?? '');
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(S.of(context).quickAccountRemarkTitle),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 20,
            maxLengthEnforcement: MaxLengthEnforcement.none,
            inputFormatters: const [ComposingSafeLengthFormatter(20)],
            decoration: InputDecoration(
              hintText: S.of(context).quickAccountRemarkHint,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(S.of(context).commonCancel),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(controller.text.trim()),
              child: Text(S.of(context).save),
            ),
          ],
        );
      },
    );
    if (result == null) {
      return;
    }
    await _store.setRemark(account.account, result.isEmpty ? null : result);
  }

  Future<void> _confirmDeleteAccount(QuickAccount account) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.of(context).switchAccountRemoveTitle),
        content: Text(
          S
              .of(context)
              .quickAccountRemoveAccountConfirm(account.displayName ?? ''),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(S.of(context).commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(S.of(context).switchAccountRemoveTitle),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _store.deleteAccount(account.account);
    }
  }

  Future<void> _showGroupDialog({QuickAccountGroup? group}) async {
    final controller = TextEditingController(text: group?.name ?? '');
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(group == null
            ? S.of(context).quickAccountNewGroupTitle
            : S.of(context).quickAccountRenameGroupTitle),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 12,
          maxLengthEnforcement: MaxLengthEnforcement.none,
          inputFormatters: const [ComposingSafeLengthFormatter(12)],
          decoration: InputDecoration(
            hintText: S.of(context).quickAccountGroupNameHint,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(S.of(context).commonCancel),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: Text(S.of(context).save),
          ),
        ],
      ),
    );
    if (result == null || result.isEmpty) {
      return;
    }
    if (group == null) {
      await _store.addGroup(result);
    } else {
      await _store.renameGroup(group.id, result);
    }
  }

  Future<void> _confirmDeleteGroup(QuickAccountGroup group) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.of(context).quickAccountDeleteGroupTitle),
        content: Text(S.of(context).quickAccountDeleteGroupConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(S.of(context).commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(S.of(context).commonConfirm),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _store.removeGroup(group.id);
    }
  }

  Future<void> _showGroupContextMenu(
    QuickAccountGroup group,
    Offset position,
  ) async {
    final action = await showMenu<_GroupContextAction>(
      context: context,
      position: RelativeRect.fromLTRB(
        position.dx,
        position.dy,
        position.dx,
        position.dy,
      ),
      items: [
        PopupMenuItem<_GroupContextAction>(
          value: _GroupContextAction.rename,
          child: Text(S.of(context).quickAccountMenuRenameGroup),
        ),
        PopupMenuItem<_GroupContextAction>(
          value: _GroupContextAction.delete,
          child: Text(S.of(context).quickAccountMenuDeleteGroup),
        ),
      ],
    );
    if (action == null) {
      return;
    }
    switch (action) {
      case _GroupContextAction.rename:
        await _showGroupDialog(group: group);
        break;
      case _GroupContextAction.delete:
        await _confirmDeleteGroup(group);
        break;
    }
  }

  void _toggleGroup(String groupKey) {
    setState(() {
      if (_collapsedGroups.contains(groupKey)) {
        _collapsedGroups.remove(groupKey);
      } else {
        _collapsedGroups.add(groupKey);
      }
    });
  }

  Future<void> _showAccountContextMenu(
    QuickAccount account,
    Offset position,
  ) async {
    final selection = await showMenu<_AccountMenuSelection>(
      context: context,
      position: RelativeRect.fromLTRB(
        position.dx,
        position.dy,
        position.dx,
        position.dy,
      ),
      items: [
        PopupMenuItem<_AccountMenuSelection>(
          value: const _AccountMenuSelection(_AccountMenuAction.rename),
          child: Text(S.of(context).quickAccountRemarkTitle),
        ),
        const PopupMenuDivider(),
        PopupMenuItem<_AccountMenuSelection>(
          value: const _AccountMenuSelection(_AccountMenuAction.delete),
          child: Text(S.of(context).switchAccountRemoveTitle),
        ),
        const PopupMenuDivider(),
        PopupMenuItem<_AccountMenuSelection>(
          value: const _AccountMenuSelection(
            _AccountMenuAction.moveTo,
            groupId: null,
          ),
          child: Text(S.of(context).quickAccountMenuRemoveFromGroup),
        ),
        ..._store.groups.map(
          (group) => PopupMenuItem<_AccountMenuSelection>(
            value: _AccountMenuSelection(
              _AccountMenuAction.moveTo,
              groupId: group.id,
            ),
            child: Text(
              S.of(context).quickAccountMenuMoveTo(
                    group.name.isEmpty
                        ? S.of(context).quickAccountUnnamed
                        : group.name,
                  ),
            ),
          ),
        ),
      ],
    );

    if (selection == null) {
      return;
    }
    switch (selection.type) {
      case _AccountMenuAction.rename:
        await _showRemarkDialog(account);
        break;
      case _AccountMenuAction.delete:
        await _confirmDeleteAccount(account);
        break;
      case _AccountMenuAction.moveTo:
        await _store.moveAccount(
          account: account.account,
          targetGroupId: selection.groupId,
        );
        break;
    }
  }
}

class _QuickAccountDragPayload {
  _QuickAccountDragPayload(this.account);

  final QuickAccount account;
}

enum _AccountMenuAction { rename, delete, moveTo }

class _AccountMenuSelection {
  const _AccountMenuSelection(this.type, {this.groupId});

  final _AccountMenuAction type;
  final String? groupId;
}

enum _GroupContextAction { rename, delete }
