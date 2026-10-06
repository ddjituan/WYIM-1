import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';

import 'package:laicai_chat/l10n/S.dart';

import 'quick_account_model.dart';
import 'quick_account_storage.dart';
import 'switch_account_login_page.dart';
import 'switch_account_manager.dart';

const _pageBackgroundColor = Color(0xFFF2F3F8);
const _titleColor = Color(0xFF4F5661);
const _subtitleColor = Color(0xFF8F96A3);

class SwitchAccountPage extends StatefulWidget {
  const SwitchAccountPage({Key? key}) : super(key: key);

  @override
  State<SwitchAccountPage> createState() => _SwitchAccountPageState();
}

class _SwitchAccountPageState extends State<SwitchAccountPage> {
  final QuickAccountEditingController _editingController =
      QuickAccountEditingController();
  late final SwitchAccountManager _manager;
  final IMLoginService _loginService = getIt<IMLoginService>();

  List<QuickAccount> _accounts = [];
  bool _loading = true;
  String? _switchingAccount;

  @override
  void initState() {
    super.initState();
    _manager = SwitchAccountManager(context);
    _loadAccounts();
  }

  Future<void> _loadAccounts() async {
    final accounts = await QuickAccountStorage.loadAccounts();
    if (!mounted) {
      return;
    }
    setState(() {
      _accounts = accounts;
      _loading = false;
    });
  }

  Future<void> _handleAddAccount() async {
    final QuickAccount? account = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const SwitchAccountLoginPage(),
      ),
    );
    if (account != null) {
      await _loadAccounts();
    }
  }

  Future<void> _handleDelete(QuickAccount account) async {
    final s = S.of(context);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(S.of(context).switchAccountRemoveTitle),
        content: Text(S.of(context).switchAccountRemoveConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(s.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(s.commonConfirm),
          ),
        ],
      ),
    );
    if (confirm != true) {
      return;
    }
    final accounts = await QuickAccountStorage.removeAccount(account.account);
    if (!mounted) {
      return;
    }
    setState(() {
      _accounts = accounts;
    });
  }

  bool _isCurrent(QuickAccount account) {
    final current = _loginService.userInfo?.accountId;
    return current != null && current == account.account;
  }

  Future<void> _handleSwitchAccount(QuickAccount account) async {
    if (_switchingAccount != null || _editingController.editing.value) {
      return;
    }
    if (_isCurrent(account)) {
      return;
    }
    setState(() {
      _switchingAccount = account.account;
      _editingController.loading = true;
    });

    final SwitchAccountResult result = await _manager.switchToAccount(account);

    if (!mounted) {
      return;
    }

    setState(() {
      _switchingAccount = null;
      _editingController.loading = false;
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
    } else if (result.isSuccess) {
      final updated = result.account;
      await _loadAccounts();
      if (!mounted) {
        return;
      }
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else if (result.errorMessage != null) {
      final message = result.errorMessage!;
      await Navigator.of(context).push<QuickAccount?>(
        MaterialPageRoute(
          builder: (_) => SwitchAccountLoginPage(
            initialAccount: account.account,
            initialPassword: account.rememberPassword ? account.password : '',
          ),
        ),
      );
      if (mounted) {
        ChatToast.toast(message);
      }
    }
  }

  Widget _buildAction() {
    if (_accounts.length < 2) {
      return const SizedBox.shrink();
    }
    return ValueListenableBuilder<bool>(
      valueListenable: _editingController.editing,
      builder: (context, editing, _) {
        return TextButton(
          onPressed: () {
            if (editing) {
              _editingController.stopEditing();
            } else {
              _editingController.startEditing();
            }
          },
          child: Text(
            editing
                ? S.of(context).userInfoComplete
                : S.of(context).teamSettingEditButton,
            style: const TextStyle(
              fontSize: 16,
              color: Color(0xFF4F5B6C),
              fontWeight: FontWeight.w500,
            ),
          ),
        );
      },
    );
  }

  Widget _buildAddCard() {
    return GestureDetector(
      onTap: _handleAddAccount,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE0E5EE), width: 1.2),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFCED3DD)),
              ),
              child: const Icon(
                Icons.add,
                color: Color(0xFF4F5B6C),
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Text(
              S.of(context).switchAccountAdd,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: _titleColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_accounts.isEmpty) {
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 48),
            child: Text(
              S.of(context).switchAccountEmpty,
              style: TextStyle(color: Theme.of(context).hintColor),
            ),
          ),
          _buildAddCard(),
        ],
      );
    }

    return Column(
      children: [
        ListView.builder(
          itemCount: _accounts.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemBuilder: (context, index) {
            final account = _accounts[index];
            return QuickAccountItem(
              account: account,
              controller: _editingController,
              isCurrent: _isCurrent(account),
              isLoading: _switchingAccount == account.account,
              onTap: () => _handleSwitchAccount(account),
              onDelete: () => _handleDelete(account),
            );
          },
        ),
        _buildAddCard(),
      ],
    );
  }

  Widget _buildBody() {
    final content = SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 12),
            Text(
              S.of(context).switchAccountTapAvatar,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: _titleColor,
              ),
            ),
            const SizedBox(height: 36),
            _buildList(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );

    if (NavigationHelper.isDesktop) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: content,
        ),
      );
    }
    return content;
  }

  @override
  void dispose() {
    _editingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        elevation: 0,
        backgroundColor: _pageBackgroundColor,
        foregroundColor: const Color(0xFF1C1E21),
        title: const SizedBox.shrink(),
        actions: [_buildAction()],
      ),
      backgroundColor: NavigationHelper.isDesktop
          ? const Color(0xFFF5F6FA)
          : _pageBackgroundColor,
      body: _buildBody(),
    );
  }
}

class QuickAccountItem extends StatelessWidget {
  final QuickAccount account;
  final QuickAccountEditingController controller;
  final bool isCurrent;
  final bool isLoading;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const QuickAccountItem({
    Key? key,
    required this.account,
    required this.controller,
    required this.isCurrent,
    required this.isLoading,
    required this.onTap,
    required this.onDelete,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        if (controller.editing.value || isCurrent || controller.loading) {
          return;
        }
        onTap();
      },
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            CustomAvatar(
              height: 48,
              width: 48,
              name: account.displayName,
              avatar: account.avatar,
              bgCode: CustomAvatarColor.avatarColor(
                content: account.account,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          account.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: _titleColor,
                          ),
                        ),
                      ),
                      if (isCurrent)
                        Text(
                          S.of(context).switchAccountCurrent,
                          style: const TextStyle(
                            color: Color(0xFF2F7BFF),
                            fontSize: 14,
                          ),
                        )
                      else if (isLoading)
                        Text(
                          S.of(context).switchAccountSwitching,
                          style: const TextStyle(
                            color: Color(0xFF2F7BFF),
                            fontSize: 14,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    account.account,
                    style: TextStyle(
                      color: _subtitleColor,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            ValueListenableBuilder<bool>(
              valueListenable: controller.editing,
              builder: (context, editing, child) {
                if (!editing || isCurrent) {
                  return const SizedBox.shrink();
                }
                return TextButton(
                  onPressed: onDelete,
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFFE6605C),
                    foregroundColor: Colors.white,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    minimumSize: const Size(0, 0),
                  ),
                  child: Text(S.of(context).switchAccountClear),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class QuickAccountEditingController {
  final ValueNotifier<bool> editing = ValueNotifier<bool>(false);
  bool _loading = false;

  bool get loading => _loading;

  set loading(bool value) {
    _loading = value;
    if (value) {
      editing.value = false;
    }
  }

  void startEditing() {
    if (_loading) {
      return;
    }
    editing.value = true;
  }

  void stopEditing() {
    editing.value = false;
  }

  void dispose() {
    editing.dispose();
  }
}
