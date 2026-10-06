import 'dart:io';

import 'package:common/common.dart';
import 'package:common/utils/toast.dart';
import 'package:desktop_updater/desktop_updater.dart';
import 'package:desktop_updater/updater_controller.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:laicai_chat/src/auth/auto_login_storage.dart';
import 'package:laicai_chat/src/config.dart';
import 'package:netease_common_ui/ui/background.dart';
import 'package:netease_common_ui/widgets/transparent_scaffold.dart';
import 'package:laicai_chat/l10n/S.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class DesktopSettingsPage extends StatefulWidget {
  const DesktopSettingsPage({Key? key}) : super(key: key);

  static const String _appArchiveUrl =
      'https://update.wyim.laicai.chat/update/app-archive.json';

  @override
  State<DesktopSettingsPage> createState() => _DesktopSettingsPageState();
}

class _DesktopSettingsPageState extends State<DesktopSettingsPage> {
  late final Future<String> _versionFuture;
  late final DesktopUpdaterController _updaterController;
  bool _checkingUpdate = false;

  String get _sdkDir {
    final windowsLocalAppData = Platform.environment['LOCALAPPDATA'];
    final macHome = Platform.environment['HOME'];
    final sdkRootDir = Platform.isWindows
        ? (windowsLocalAppData != null && windowsLocalAppData.isNotEmpty
            ? '$windowsLocalAppData${Platform.pathSeparator}${Global.dirName}${Platform.pathSeparator}${Global.dirName}-${IMDemoConfig.AppKey}'
            : null)
        : (macHome != null && macHome.isNotEmpty
            ? '$macHome/Library/Application Support/${Global.dirName}-${IMDemoConfig.AppKey}'
            : null);

    return sdkRootDir ?? '';
  }

  @override
  void initState() {
    super.initState();
    _versionFuture = _loadVersion();
    _updaterController = DesktopUpdaterController(
      appArchiveUrl: Uri.tryParse(DesktopSettingsPage._appArchiveUrl),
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

  Future<void> cleanAccountsData() async {
    final s = S.of(context);
    try {
      final supportDir = await getApplicationSupportDirectory();
      final dirs = <Directory>[Directory(p.join(supportDir.path, 'config'))];
      if (Platform.isWindows) {
        dirs.add(Directory('C:/${Global.appName}'));
      }

      var deletedAny = false;
      for (final dir in dirs) {
        if (!await dir.exists()) {
          continue;
        }
        final files = dir
            .listSync()
            .whereType<File>()
            .where((f) => p.basename(f.path) != 'service.json')
            .toList();
        for (final file in files) {
          try {
            await file.delete();
            deletedAny = true;
          } catch (_) {}
        }
      }
      if (!deletedAny) {
        ChatToast.toast(s.desktopSettingsCleanAccountsDataSuccess);
        return;
      }
      await AutoLoginStorage.clear();
      ChatToast.toast(s.desktopSettingsCleanAccountsDataSuccess);
    } catch (_) {
      ChatToast.toast(s.desktopSettingsCleanAccountsDataFailed);
    }
  }

  Future<void> showCleanAccountsDataDialog() async {
    final s = S.of(context);
    final confirmed = await _showConfirmDialog(
      title: s.desktopSettingsCleanAccountsData,
      content: s.desktopSettingsCleanAccountsDataConfirm,
    );
    if (confirmed) {
      await cleanAccountsData();
      await Future.delayed(const Duration(milliseconds: 500));
      await _restartAppProcess();
    }
  }

  Future<void> cleanMediaMessage() async {
    final s = S.of(context);
    try {
      final nimDir = Directory(_sdkDir);
      if (!await nimDir.exists()) {
        ChatToast.toast(s.desktopSettingsCleanMediaMessageSuccess);
        return;
      }
      final folders = nimDir.listSync().whereType<Directory>().toList();
      for (final folder in folders) {
        final videoDir = Directory(p.join(folder.path, 'video'));
        if (await videoDir.exists()) {
          try {
            await videoDir.delete(recursive: true);
          } catch (_) {}
        }
      }
      final cachedImageDir =
          Directory(p.join(_sdkDir, 'Temp', 'libCachedImageData'));
      if (await cachedImageDir.exists()) {
        try {
          await cachedImageDir.delete(recursive: true);
        } catch (_) {}
      }
      final supportDir = await getApplicationSupportDirectory();
      final cachedImageJson =
          File(p.join(supportDir.path, 'libCachedImageData.json'));
      if (await cachedImageJson.exists()) {
        try {
          await cachedImageJson.delete();
        } catch (_) {}
      }
      ChatToast.toast(s.desktopSettingsCleanMediaMessageSuccess);
    } catch (_) {
      ChatToast.toast(s.desktopSettingsCleanMediaMessageFailed);
    }
  }

  Future<void> showCleanMediaMessageDialog() async {
    final s = S.of(context);
    final confirmed = await _showConfirmDialog(
      title: s.desktopSettingsCleanMediaMessage,
      content: s.desktopSettingsCleanMediaMessageConfirm,
    );
    if (confirmed) {
      await cleanMediaMessage();
      await Future.delayed(const Duration(milliseconds: 500));
      await _restartAppProcess();
    }
  }

  Future<void> cleanAllData() async {
    final s = S.of(context);
    try {
      if (_sdkDir.isNotEmpty) {
        final nimDir = Directory(_sdkDir);
        await _deleteDirSafe(nimDir);
      }

      final supportDir = await getApplicationSupportDirectory();
      if (await supportDir.exists()) {
        await _deleteDirSafe(supportDir);
      }

      final appConfigDir = Directory(p.join(Directory.current.path, 'config'));
      if (await appConfigDir.exists()) {
        await _deleteDirSafe(appConfigDir);
      }

      if (Platform.isWindows) {
        final windowsConfigDir = Directory(p.join('C:/${Global.appName}'));
        if (await windowsConfigDir.exists()) {
          await _deleteDirSafe(windowsConfigDir);
        }
      }

      final configDir = Directory(p.join(supportDir.path, 'config'));
      if (await configDir.exists()) {
        for (final entity in configDir.listSync()) {
          if (entity is Directory) {
            await _deleteDirSafe(entity);
          } else {
            try {
              await entity.delete(recursive: true);
            } catch (_) {}
          }
        }
      }
      await AutoLoginStorage.clear();
      ChatToast.toast(s.desktopSettingsCleanAllDataSuccess);
    } catch (_) {
      ChatToast.toast(s.desktopSettingsCleanAllDataFailed);
    }
  }

  Future<void> showCleanAllDataDialog() async {
    final s = S.of(context);
    final confirmed = await _showConfirmDialog(
      title: s.desktopSettingsCleanAllData,
      content: s.desktopSettingsCleanAllDataConfirm,
    );
    if (confirmed) {
      await cleanAllData();
      await Future.delayed(const Duration(milliseconds: 500));
      await _restartAppProcess();
    }
  }

  Future<bool> _showConfirmDialog(
      {required String title, required String content}) async {
    final result = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) {
        return CupertinoAlertDialog(
          title: Text(title),
          content: Text(content),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(S.of(context).cancel),
            ),
            CupertinoDialogAction(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(S.of(context).ok),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }

  Future<void> _deleteDirSafe(Directory dir) async {
    if (!await dir.exists()) {
      return;
    }
    try {
      await dir.delete(recursive: true);
      return;
    } catch (_) {
      try {
        final entities = dir
            .listSync(recursive: true, followLinks: false)
            .toList()
          ..sort((a, b) => b.path.length.compareTo(a.path.length));
        for (final entity in entities) {
          try {
            await entity.delete(recursive: true);
          } catch (_) {}
        }
        await dir.delete(recursive: true);
      } catch (_) {}
    }
  }

  Future<void> _restartAppProcess() async {
    try {
      await Process.start(
        Platform.resolvedExecutable,
        Platform.executableArguments,
        workingDirectory: Directory.current.path,
        mode: ProcessStartMode.detached,
      );
    } catch (_) {
      // Best-effort restart; ignore failures and still exit.
    }
    exit(0);
  }

  Future<void> _openLogDirectory() async {
    try {
      final logDir = Directory(p.join(_sdkDir, 'log'));
      if (!await logDir.exists()) {
        await logDir.create(recursive: true);
      }
      await Process.run('explorer', [logDir.path]);
    } catch (_) {
      // Silently fail
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return TransparentScaffold(
      title: s.mineSetting,
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 12),
              CardBackground(
                child: Column(
                  children: ListTile.divideTiles(
                    context: context,
                    tiles: [
                      _DangerListTile(
                        title: s.desktopSettingsCleanAccountsData,
                        onTap: showCleanAccountsDataDialog,
                      ),
                      _DangerListTile(
                        title: s.desktopSettingsCleanMediaMessage,
                        onTap: showCleanMediaMessageDialog,
                      ),
                      _DangerListTile(
                        title: s.desktopSettingsCleanAllData,
                        onTap: showCleanAllDataDialog,
                      ),
                      _buildInfoTile(
                        context,
                        title: S.of(context).desktopSettingOpenLogDirectory,
                        trailing: const Icon(
                          Icons.chevron_right,
                          color: CommonColors.color_999999,
                        ),
                        onTap: _openLogDirectory,
                      ),
                    ],
                  ).toList(),
                ),
              ),
              const SizedBox(height: 12),
              CardBackground(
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
                              style: const TextStyle(
                                  fontSize: 16,
                                  color: CommonColors.color_333333),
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
              CardBackground(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: DesktopUpdateDirectCard(
                    controller: _updaterController,
                    child: const SizedBox.shrink(),
                  ),
                ),
              ),
            ],
          ),
        ),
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
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      hoverColor: Colors.transparent,
      selectedColor: Colors.transparent,
      focusColor: Colors.transparent,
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

class _DangerListTile extends StatelessWidget {
  const _DangerListTile({required this.title, required this.onTap});

  final String title;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(
        title,
        style: const TextStyle(color: Color(0xffe6605c), fontSize: 16),
      ),
      trailing: const Icon(Icons.keyboard_arrow_right_outlined),
      onTap: onTap,
    );
  }
}
