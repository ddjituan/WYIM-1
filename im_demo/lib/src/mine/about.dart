// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:common/common.dart';
import 'package:common/global.dart';
import 'package:desktop_updater/desktop_updater.dart';
import 'package:desktop_updater/updater_controller.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:nim_core_v2/nim_core.dart';

import '../../l10n/S.dart';

class AboutPage extends StatefulWidget {
  const AboutPage({Key? key}) : super(key: key);

  static const String _appArchiveUrl =
      'https://update.wyim.laicai.chat/update/app-archive.json';
  static const String _copyrightText = 'COPYRIGHT © 2025';

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  late final Future<String> _versionFuture;
  late final DesktopUpdaterController _updaterController;
  bool _checkingUpdate = false;

  @override
  void initState() {
    super.initState();
    _versionFuture = _loadVersion();
    _updaterController = DesktopUpdaterController(
      appArchiveUrl: Uri.tryParse(AboutPage._appArchiveUrl),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updaterController.localization = DesktopUpdateLocalization(
      updateAvailableText: S.of(context).desktopUpdaterTitle,
      newVersionAvailableText: S.of(context).desktopUpdaterSubtitle('{}', '{}'),
      newVersionLongText: S.of(context).desktopUpdaterDescription('{}'),
      restartText: S.of(context).desktopUpdaterRestart,
      warningTitleText: S.of(context).desktopUpdaterRestartTitle,
      restartWarningText: S.of(context).desktopUpdaterRestartDesc,
      warningCancelText: S.of(context).desktopUpdaterRestartLater,
      warningConfirmText: S.of(context).desktopUpdaterRestartOk,
      skipThisVersionText: S.of(context).desktopUpdaterSkip,
      downloadText: S.of(context).desktopUpdaterDownload,
    );
  }

  @override
  void dispose() {
    _updaterController.dispose();
    super.dispose();
  }

  Future<String> _loadVersion() async {
    final info = await PackageInfo.fromPlatform();
    final buildNumber =
        info.buildNumber.isNotEmpty ? '+${info.buildNumber}' : '';
    return '${info.version}$buildNumber';
  }

  Future<void> _handleCheckUpdate() async {
    setState(() => _checkingUpdate = true);
    String? message;
    try {
      await _updaterController.checkVersion();
      final needUpdate =
          _updaterController.needUpdate && !_updaterController.skipUpdate;
      final newVersion = _updaterController.appVersion;
      if (needUpdate && newVersion != null) {
        message = S.of(context).mineCheckUpdateFound(newVersion);
      } else {
        message = S.of(context).mineCheckUpdateLatest;
      }
    } catch (e) {
      message = S.of(context).mineCheckUpdateFailed;
    } finally {
      if (!mounted) return;
      setState(() => _checkingUpdate = false);
      if (message != null) {
        ChatToast.toast(message);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final titleStyle = theme.textTheme.bodyLarge?.copyWith(
          fontSize: 16,
          color: CommonColors.color_333333,
        ) ??
        const TextStyle(fontSize: 16, color: CommonColors.color_333333);
    final subtitleStyle = theme.textTheme.bodyMedium?.copyWith(
          fontSize: 13,
          color: CommonColors.color_999999,
        ) ??
        const TextStyle(fontSize: 13, color: CommonColors.color_999999);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: const BackButton(color: CommonColors.color_333333),
        title: Text(
          S.of(context).mineAbout,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: CommonColors.color_333333,
          ),
        ),
      ),
      body: Column(
        children: [
          const SizedBox(height: 32),
          Center(
            child: Column(
              children: [
                Center(
                  child: CommonImage.asset(
                    'assets/app_logo.png',
                    width: 72,
                    height: 72,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  Global.appName,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w600,
                    color: CommonColors.color_333333,
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
          const SizedBox(height: 32),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildInfoTile(
                  context,
                  title: S.of(context).mineVersion,
                  trailing: FutureBuilder<String>(
                    future: _versionFuture,
                    builder: (context, snapshot) {
                      if (snapshot.hasData) {
                        return Text(
                          snapshot.data ?? '',
                          style: titleStyle,
                        );
                      }
                      return const SizedBox(
                        height: 16,
                        width: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      );
                    },
                  ),
                  onTap: () {},
                ),
                const Divider(height: 1, color: CommonColors.color_f5f8fc),
                _buildInfoTile(
                  context,
                  title: S.of(context).mineCheckUpdate,
                  trailing: _checkingUpdate
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(
                          Icons.chevron_right,
                          color: CommonColors.color_999999,
                        ),
                  onTap: _checkingUpdate ? null : _handleCheckUpdate,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: DesktopUpdateDirectCard(
              controller: _updaterController,
              child: const SizedBox.shrink(),
            ),
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.only(bottom: 24),
            child: Text(
              AboutPage._copyrightText,
              style: const TextStyle(
                fontSize: 12,
                color: CommonColors.color_999999,
                letterSpacing: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoTile(
    BuildContext context, {
    required String title,
    required Widget trailing,
    VoidCallback? onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      dense: true,
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          color: CommonColors.color_333333,
        ),
      ),
      trailing: trailing,
      onTap: onTap,
    );
  }
}
