// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';

import 'package:common/error_code.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:netease_common_ui/widgets/transparent_scaffold.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:common/common.dart';
import 'package:laicai_chat/l10n/S.dart';
import 'package:netease_common_ui/base/default_language.dart';

class DeviceManagementPage extends StatefulWidget {
  const DeviceManagementPage({Key? key}) : super(key: key);

  @override
  State<DeviceManagementPage> createState() => _DeviceManagementPageState();
}

class _DeviceManagementPageState extends State<DeviceManagementPage> {
  final List<NIMLoginClient> _clients = <NIMLoginClient>[];
  final Set<String> _kicking = <String>{};
  final DateFormat _dateFormat = DateFormat('yyyy-MM-dd HH:mm');

  StreamSubscription<NIMLoginClientChangeEvent>? _clientChangeSub;

  bool _isLoading = true;
  String? _errorMessage;
  String? _currentClientId;

  @override
  void initState() {
    super.initState();
    _loadClients();
    _clientChangeSub =
        NimCore.instance.loginService.onLoginClientChanged.listen((event) {
      // 端列表变更时刷新数据
      _loadClients(showLoading: false);
    });
  }

  @override
  void dispose() {
    _clientChangeSub?.cancel();
    super.dispose();
  }

  Future<void> _loadClients({bool showLoading = true}) async {
    if (showLoading) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    final result = await NimCore.instance.loginService.getLoginClients();

    final currentResult =
        await NimCore.instance.loginService.getCurrentLoginClient();
    final currentClient = currentResult.isSuccess ? currentResult.data : null;

    if (!mounted) {
      return;
    }

    setState(() {
      _currentClientId = currentClient?.clientId;
      _isLoading = false;
      _clients
        ..clear()
        ..addAll(result.isSuccess
            ? (result.data ?? const <NIMLoginClient>[])
            : const <NIMLoginClient>[]);
      if (currentClient != null) {
        final currentKey = _clientKey(currentClient);
        final exists =
            _clients.any((element) => _clientKey(element) == currentKey);
        if (!exists) {
          _clients.add(currentClient);
        }
      }
      _clients.sort((a, b) => (b.timestamp ?? 0).compareTo(a.timestamp ?? 0));
      if (_currentClientId != null) {
        final currentIndex = _clients
            .indexWhere((element) => element.clientId == _currentClientId);
        if (currentIndex > 0) {
          final current = _clients.removeAt(currentIndex);
          _clients.insert(0, current);
        }
      }
      _errorMessage = result.isSuccess
          ? null
          : ErrorCode.message(
              result.code,
              locale: CommonUIDefaultLanguage.commonDefaultLanguage,
            );
    });
  }

  Future<void> _kickClient(NIMLoginClient client) async {
    final s = S.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(s.deviceKickDialogTitle),
          content: Text(s.deviceKickDialogContent),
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
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    final key = _clientKey(client);
    setState(() {
      _kicking.add(key);
    });

    final result = await NimCore.instance.loginService.kickOffline(client);

    if (!mounted) {
      return;
    }

    setState(() {
      _kicking.remove(key);
    });

    if (result.isSuccess) {
      ChatToast.toast(s.deviceKickSuccess);
      await _loadClients(showLoading: false);
    } else {
      ChatToast.toast(ErrorCode.message(
        result.code,
        locale: CommonUIDefaultLanguage.commonDefaultLanguage,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return TransparentScaffold(
      title: s.deviceManagementTitle,
      backgroundColor: Colors.white,
      body: Container(
        color: Colors.white,
        child: RefreshIndicator(
          onRefresh: () => _loadClients(showLoading: false),
          child: _buildBody(),
        ),
      ),
    );
  }

  Widget _buildBody() {
    final s = S.of(context);
    if (_isLoading) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(
            height: 240,
            child: Center(child: CircularProgressIndicator()),
          )
        ],
      );
    }

    if (_errorMessage != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, color: Colors.black54),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => _loadClients(),
                child: Text(s.deviceReloadButton),
              )
            ],
          ),
        ],
      );
    }

    if (_clients.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 120),
        children: [
          Center(
            child: Text(
              s.deviceEmptyMessage,
              style: const TextStyle(fontSize: 14, color: Colors.black54),
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      itemCount: _clients.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final client = _clients[index];
        return _buildClientTile(client);
      },
    );
  }

  Widget _buildClientTile(NIMLoginClient client) {
    final s = S.of(context);
    final isCurrent =
        _currentClientId != null && _currentClientId == client.clientId;
    final key = _clientKey(client);
    final title = _typeLabel(client.type);
    final deviceId = _valueOrDash(client.clientId);
    final osVersion = _systemVersion(client);
    final ipAddress = _valueOrDash(client.clientIP);
    final loginTime = _formatLoginTime(client.timestamp);

    return Card(
      elevation: 0,
      color: const Color(0xFFF8F9FB),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE7EEFF),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(
                    _iconForType(client.type),
                    color: const Color(0xFF337EFF),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF333333),
                          ),
                        ),
                      ),
                      if (isCurrent)
                        Container(
                          margin: const EdgeInsets.only(left: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0x20337EFF),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            s.deviceCurrentTag,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF337EFF),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (!isCurrent)
                  _kicking.contains(key)
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : TextButton(
                          onPressed: () => _kickClient(client),
                          child: Text(s.deviceKickAction),
                        ),
              ],
            ),
            const SizedBox(height: 8),
            _infoLine(s.deviceInfoDeviceId, deviceId),
            _infoLine(s.deviceInfoOsVersion, osVersion),
            _infoLine(s.deviceInfoIpAddress, ipAddress),
            _infoLine(s.deviceInfoLoginTime, loginTime),
          ],
        ),
      ),
    );
  }

  Widget _infoLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Text(
        '$label$value',
        style: const TextStyle(
          fontSize: 13,
          color: Color(0xFF656A72),
        ),
      ),
    );
  }

  String _valueOrDash(String? text) {
    if (text == null || text.trim().isEmpty) {
      return '-';
    }
    return text;
  }

  String _systemVersion(NIMLoginClient client) {
    final osRaw = client.os?.trim();
    if (osRaw == null || osRaw.isEmpty) {
      return '-';
    }

    if (client.type == NIMLoginClientType.loginClientTypeIOS) {
      final iosPair = RegExp(r'\(iOS\)\s*\(([^)]+)\)').firstMatch(osRaw);
      final version = iosPair != null ? iosPair.group(1)?.trim() : null;
      if (version != null && version.isNotEmpty) {
        return 'iOS $version';
      }
      final fallbackMatch =
          RegExp(r'iOS\s*([0-9A-Za-z\._-]+)').firstMatch(osRaw);
      final fallbackVersion =
          fallbackMatch != null ? fallbackMatch.group(1)?.trim() : null;
      if (fallbackVersion != null && fallbackVersion.isNotEmpty) {
        return 'iOS $fallbackVersion';
      }
      return _valueOrDash(osRaw);
    }

    if (client.type == NIMLoginClientType.loginClientTypeAndroid) {
      if (osRaw.toLowerCase().startsWith('android')) {
        return _valueOrDash(osRaw);
      }
      return 'Android ${_valueOrDash(osRaw)}';
    }

    return _valueOrDash(osRaw);
  }

  String _clientKey(NIMLoginClient client) {
    return '${client.type}_${client.clientId ?? ''}_${client.timestamp ?? 0}_${client.customClientType ?? 0}';
  }

  String _typeLabel(NIMLoginClientType? type) {
    final s = S.of(context);
    switch (type) {
      case NIMLoginClientType.loginClientTypeAndroid:
        return s.deviceTypeAndroid;
      case NIMLoginClientType.loginClientTypeIOS:
        return s.deviceTypeIOS;
      case NIMLoginClientType.loginClientTypePC:
        return s.deviceTypePC;
      case NIMLoginClientType.loginClientTypeMac:
        return s.deviceTypeMac;
      case NIMLoginClientType.loginClientTypeWeb:
        return s.deviceTypeWeb;
      case NIMLoginClientType.loginClientTypeRestful:
        return s.deviceTypeRest;
      case NIMLoginClientType.loginClientTypeHarmony:
        return s.deviceTypeHarmony;
      case NIMLoginClientType.loginClientTypeWinPhone:
        return s.deviceTypeWinPhone;
      case NIMLoginClientType.loginClientTypeUnknown:
      default:
        return s.deviceTypeUnknown;
    }
  }

  IconData _iconForType(NIMLoginClientType? type) {
    switch (type) {
      case NIMLoginClientType.loginClientTypeAndroid:
        return Icons.android;
      case NIMLoginClientType.loginClientTypeIOS:
        return Icons.phone_iphone;
      case NIMLoginClientType.loginClientTypePC:
        return Icons.computer;
      case NIMLoginClientType.loginClientTypeMac:
        return Icons.laptop_mac;
      case NIMLoginClientType.loginClientTypeWeb:
        return Icons.language;
      case NIMLoginClientType.loginClientTypeRestful:
        return Icons.cloud;
      case NIMLoginClientType.loginClientTypeHarmony:
        return Icons.devices_other;
      case NIMLoginClientType.loginClientTypeWinPhone:
        return Icons.phone_android;
      case NIMLoginClientType.loginClientTypeUnknown:
      default:
        return Icons.device_unknown;
    }
  }

  String _formatLoginTime(int? timestamp) {
    if (timestamp == null || timestamp <= 0) {
      return '-';
    }
    if (timestamp.toString().length == 10) {
      return _dateFormat.format(
          DateTime.fromMillisecondsSinceEpoch(timestamp * 1000).toLocal());
    }
    return _dateFormat
        .format(DateTime.fromMillisecondsSinceEpoch(timestamp).toLocal());
  }
}
