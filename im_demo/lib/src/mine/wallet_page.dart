// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';

import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:laicai_chat/l10n/S.dart';
import 'package:laicai_chat/src/mine/wallet_balance_details_page.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_chatkit_ui/view/money/wechat_money_theme.dart';
import 'package:nim_core_v2/nim_core.dart';

class WalletPage extends StatefulWidget {
  const WalletPage({Key? key}) : super(key: key);

  @override
  State<WalletPage> createState() => _WalletPageState();
}

class _WalletPageState extends State<WalletPage> {
  static const Color _pageBg = Colors.white;
  static const Color _textPrimary = Color(0xFF191919);
  static const Color _textSecondary = Color(0xFF888888);
  static const Color _withdrawButtonBg = Color(0xFFF2F2F2);

  final IMLoginService _loginService = getIt<IMLoginService>();
  final List<StreamSubscription> _subs = [];

  NIMUserInfo? _userInfo;
  bool _loading = true;
  bool _refreshingBalance = false;

  @override
  void initState() {
    super.initState();
    _refreshUserInfo();
    _subs.add(
      NimCore.instance.userService.onUserProfileChanged.listen((event) {
        for (final user in event) {
          if (user.accountId == _userInfo?.accountId) {
            setState(() {
              _userInfo = user;
            });
          }
        }
      }),
    );
  }

  @override
  void dispose() {
    for (final sub in _subs) {
      sub.cancel();
    }
    _subs.clear();
    super.dispose();
  }

  Future<void> _refreshUserInfo() async {
    setState(() {
      _loading = true;
    });
    final value = await _loginService.getUserInfo();
    if (!mounted) {
      return;
    }
    setState(() {
      _userInfo = value;
      _loading = false;
    });
  }

  Future<void> _refreshBalance() async {
    if (_refreshingBalance) {
      return;
    }
    setState(() => _refreshingBalance = true);
    try {
      final code = await MoneyApiService.refreshBalance();
      if (!mounted) {
        return;
      }
      if (code != MoneyApiService.success) {
        ChatToast.toast(MoneyApiService.refreshBalanceMessageForCode(code));
        return;
      }
      final value = await _loginService.getUserInfo();
      if (!mounted) {
        return;
      }
      setState(() => _userInfo = value);
      ChatToast.toast(MoneyApiService.refreshBalanceMessageForCode(code));
    } catch (_) {
      if (mounted) {
        ChatToast.toast('刷新失败，请稍后重试');
      }
    } finally {
      if (mounted) {
        setState(() => _refreshingBalance = false);
      }
    }
  }

  String _formatBalance(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return '0.00';
    }
    final parsed = double.tryParse(raw.trim());
    if (parsed != null) {
      return parsed.toStringAsFixed(2);
    }
    return raw.trim();
  }

  void _showContactCustomerServiceToast() {
    ChatToast.toast(S.of(context).walletContactCustomerService);
  }

  void _openBalanceDetails() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const WalletBalanceDetailsPage(),
      ),
    );
  }

  Widget _buildActionButton({
    required String label,
    required Color backgroundColor,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          backgroundColor: backgroundColor,
          foregroundColor: textColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final user = _userInfo ?? _loginService.userInfo;
    final balance = user == null ? null : UserProfileFields.balanceOf(user);

    return Scaffold(
      backgroundColor: _pageBg,
      appBar: AppBar(
        backgroundColor: _pageBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          color: _textPrimary,
          onPressed: () => Navigator.maybePop(context),
        ),
        actions: [
          TextButton(
            onPressed: _openBalanceDetails,
            child: Text(
              s.walletBalanceDetails,
              style: const TextStyle(
                fontSize: 16,
                color: _textPrimary,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    children: [
                        const SizedBox(height: 36),
                        Center(
                          child: Container(
                            width: 56,
                            height: 56,
                            decoration: const BoxDecoration(
                              color: WeChatMoneyTheme.redPacketPrimary,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              '¥',
                              style: TextStyle(
                                fontSize: 28,
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          s.walletMyBalance,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 16,
                            color: _textSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Text(
                                '¥ ${_formatBalance(balance)}',
                                style: const TextStyle(
                                  fontSize: 44,
                                  fontWeight: FontWeight.w600,
                                  color: _textPrimary,
                                  height: 1.1,
                                ),
                              ),
                              const SizedBox(width: 10),
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap:
                                    _refreshingBalance ? null : _refreshBalance,
                                child: Padding(
                                  padding: const EdgeInsets.all(6),
                                  child: _refreshingBalance
                                      ? const SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: _textSecondary,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.refresh,
                                          size: 22,
                                          color: _textSecondary,
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    children: [
                      _buildActionButton(
                        label: s.walletTopUp,
                        backgroundColor: WeChatMoneyTheme.transferGreen,
                        textColor: Colors.white,
                        onTap: _showContactCustomerServiceToast,
                      ),
                      const SizedBox(height: 16),
                      _buildActionButton(
                        label: s.walletWithdraw,
                        backgroundColor: _withdrawButtonBg,
                        textColor: _textPrimary,
                        onTap: _showContactCustomerServiceToast,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  s.walletServiceProvider,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFB2B2B2),
                  ),
                ),
                SizedBox(
                  height: MediaQuery.paddingOf(context).bottom + 24,
                ),
              ],
            ),
    );
  }
}
