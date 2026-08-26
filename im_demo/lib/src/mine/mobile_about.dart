// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:common/common.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../l10n/S.dart';
import 'money_feature_debug_page.dart';

class MobileAboutPage extends StatefulWidget {
  const MobileAboutPage({Key? key}) : super(key: key);

  static const String _copyrightText = 'COPYRIGHT © 2025';

  @override
  State<MobileAboutPage> createState() => _MobileAboutPageState();
}

class _MobileAboutPageState extends State<MobileAboutPage> {
  late final Future<String> _versionFuture;
  bool _uploadingLogs = false;
  Timer? _logoPressTimer;

  @override
  void initState() {
    super.initState();
    _versionFuture = _loadVersion();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
  }

  @override
  void dispose() {
    _logoPressTimer?.cancel();
    super.dispose();
  }

  Future<String> _loadVersion() async {
    final info = await PackageInfo.fromPlatform();
    final buildNumber =
        info.buildNumber.isNotEmpty ? '+${info.buildNumber}' : '';
    return '${info.version}$buildNumber';
  }

  void _startLogoPressTimer() {
    _logoPressTimer?.cancel();
    _logoPressTimer = Timer(const Duration(seconds: 5), () {
      _logoPressTimer = null;
      _uploadLogs();
    });
  }

  void _cancelLogoPressTimer() {
    _logoPressTimer?.cancel();
    _logoPressTimer = null;
  }

  Future<void> _uploadLogs() async {
    if (_uploadingLogs) {
      return;
    }
    final s = S.of(context);
    setState(() {
      _uploadingLogs = true;
    });

    if (Platform.isAndroid) {
      final granted = await _ensureStoragePermission();
      if (!granted) {
        if (mounted) {
          setState(() {
            _uploadingLogs = false;
          });
        }
        ChatToast.toast(s.requestFail);
        return;
      }
    }

    const total = 3;
    final progress = ValueNotifier<int>(0);
    _showUploadProgressDialog(progress, total);

    String? zipPath;
    try {
      zipPath = await _buildLogArchive();
      if (zipPath == null) {
        ChatToast.toast(s.requestFail);
        return;
      }
      progress.value = 1;

      final task = await NimCore.instance.storageService
          .createUploadFileTask(NIMUploadFileParams(filePath: zipPath));
      if (!task.isSuccess || task.data == null) {
        ChatToast.toast(s.requestFail);
        return;
      }
      progress.value = 2;

      final uploadUrl =
          await NimCore.instance.storageService.uploadFile(task.data!);
      if (!uploadUrl.isSuccess || uploadUrl.data?.isNotEmpty != true) {
        ChatToast.toast(s.requestFail);
        return;
      }
      progress.value = total;

      final text = StringOffset.encode(uploadUrl.data!);
      await Clipboard.setData(ClipboardData(text: text));
      await showCupertinoDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return CupertinoAlertDialog(
            title: Text(s.logUploadSuccess),
            actions: [
              CupertinoDialogAction(
                onPressed: () async {
                  Navigator.of(dialogContext).pop();
                },
                child: Text(s.commonConfirm),
              ),
            ],
          );
        },
      );
    } catch (_) {
      ChatToast.toast(s.requestFail);
    } finally {
      if (zipPath != null) {
        try {
          await File(zipPath).delete();
        } catch (_) {}
      }
      if (mounted) {
        final navigator = Navigator.of(context, rootNavigator: true);
        if (navigator.canPop()) {
          navigator.pop();
        }
        setState(() {
          _uploadingLogs = false;
        });
      }
      progress.dispose();
    }
  }

  Future<bool> _ensureStoragePermission() async {
    if (!Platform.isAndroid) {
      return true;
    }

    // On Android 11+ prefer MANAGE_EXTERNAL_STORAGE; fall back to STORAGE for older versions.
    var status = await Permission.manageExternalStorage.status;
    if (status.isGranted) {
      return true;
    }
    status = await Permission.manageExternalStorage.request();
    if (status.isGranted) {
      return true;
    }

    var legacy = await Permission.storage.status;
    if (legacy.isGranted) {
      return true;
    }
    legacy = await Permission.storage.request();
    return legacy.isGranted;
  }

  void _showUploadProgressDialog(ValueNotifier<int> progress, int total) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return PopScope(
          canPop: false,
          child: Material(
            color: Colors.transparent,
            child: Center(
              child: Container(
                width: 140,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ValueListenableBuilder<int>(
                  valueListenable: progress,
                  builder: (_, value, __) {
                    final ratio = value / total;
                    final display = (ratio * 100).clamp(0, 100).toInt();
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${S.of(context).otherSettingsUploadLogs}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '$display%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        CircularProgressIndicator(
                          value: ratio,
                          backgroundColor: Colors.white24,
                          valueColor:
                              const AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<String?> _buildLogArchive() async {
    final entries = <MapEntry<String, Directory>>[];

    final sdkDir = await _resolveSdkLogDir();
    if (sdkDir != null && await sdkDir.exists()) {
      entries.add(MapEntry('sdk_logs', sdkDir));
    }

    final appDir = await _resolveAppLogDir();
    if (appDir != null && await appDir.exists()) {
      entries.add(MapEntry('app_logs', appDir));
    }

    if (entries.isEmpty) {
      return null;
    }

    final archive = Archive();
    for (final entry in entries) {
      final root = entry.value;
      await for (final entity
          in root.list(recursive: true, followLinks: false)) {
        if (entity is! File) {
          continue;
        }
        try {
          final bytes = await entity.readAsBytes();
          final relative = p.relative(entity.path, from: root.path);
          final name = p.join(entry.key, relative);
          archive.addFile(ArchiveFile(name, bytes.length, bytes));
        } catch (_) {}
      }
    }

    if (archive.isEmpty) {
      return null;
    }

    final encoded = ZipEncoder().encode(archive);
    if (encoded.isEmpty) {
      return null;
    }

    final tmpDir = await getTemporaryDirectory();
    final zipPath = p.join(
        tmpDir.path, 'logs_${DateTime.now().millisecondsSinceEpoch}.zip');
    final zipFile = File(zipPath);
    await zipFile.writeAsBytes(encoded, flush: true);
    return zipFile.path;
  }

  Future<Directory?> _resolveSdkLogDir() async {
    try {
      if (Platform.isAndroid) {
        final extDir = await getExternalStorageDirectory();
        if (extDir == null) {
          return null;
        }
        // Align with SDK default: /storage/emulated/0/Android/data/<pkg>/files/nim/extra_log/NIMFlutter
        final candidates = [
          p.join(extDir.path, 'nim', 'extra_log', 'NIMFlutter'),
          p.join(extDir.path, 'NIMFlutter', 'log'),
        ];
        for (final path in candidates) {
          final dir = Directory(path);
          if (await dir.exists()) {
            return dir;
          }
        }
        return Directory(candidates.first);
      }
      if (Platform.isIOS || Platform.isMacOS) {
        final docsDir = await getApplicationDocumentsDirectory();
        // SDK iOS 默认: Documents/NIMSDK/Logs/extra_log
        final candidates = [
          p.join(docsDir.path, 'NIMSDK', 'Logs'),
          p.join(docsDir.path, 'NIMFlutter', 'log'),
        ];
        for (final path in candidates) {
          final dir = Directory(path);
          if (await dir.exists()) {
            return dir;
          }
        }
        return Directory(candidates.first);
      }
      if (Platform.isWindows) {
        final localAppData = Platform.environment['LOCALAPPDATA'];
        if (localAppData == null || localAppData.isEmpty) {
          return null;
        }
        return Directory(p.join(localAppData, 'NIM', 'log'));
      }
      final docsDir = await getApplicationDocumentsDirectory();
      return Directory(p.join(docsDir.path, 'NIMFlutter', 'log'));
    } catch (_) {
      return null;
    }
  }

  Future<Directory?> _resolveAppLogDir() async {
    try {
      var logDir = LogUtils.instance.logDirectory;
      if (logDir == null || logDir.isEmpty) {
        await LogUtils.instance.init();
        logDir = LogUtils.instance.logDirectory;
      }
      if (logDir == null || logDir.isEmpty) {
        return null;
      }
      final dir = Directory(logDir);
      if (await dir.exists()) {
        return dir;
      }
    } catch (_) {}
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final titleStyle = theme.textTheme.bodyLarge?.copyWith(
          fontSize: 16,
          color: CommonColors.color_333333,
        ) ??
        const TextStyle(fontSize: 16, color: CommonColors.color_333333);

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
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (_) => _startLogoPressTimer(),
                    onTapUp: (_) => _cancelLogoPressTimer(),
                    onTapCancel: _cancelLogoPressTimer,
                    child: CommonImage.asset(
                      'assets/app_logo.png',
                      width: 72,
                      height: 72,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  S.of(context).yunxinName,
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
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: SizedBox(
              height: 48,
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _uploadingLogs ? null : _uploadLogs,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF337EFF),
                  disabledBackgroundColor: const Color(0xFFD5D8DC),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: _uploadingLogs
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      )
                    : Text(
                        S.of(context).otherSettingsUploadLogs,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ),
          if (Global.enableMoneyFeatures)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: SizedBox(
                height: 48,
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const MoneyFeatureDebugPage(),
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFF337EFF)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    '打开 Debug 页面',
                    style: TextStyle(
                      color: Color(0xFF337EFF),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.only(bottom: 24),
            child: Text(
              MobileAboutPage._copyrightText,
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
