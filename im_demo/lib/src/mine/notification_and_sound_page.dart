// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:laicai_chat/l10n/S.dart';
import 'package:laicai_chat/src/notifications/notification_and_sound_settings.dart';
import 'package:netease_common_ui/ui/background.dart';
import 'package:netease_common_ui/widgets/common_list_tile.dart';
import 'package:netease_common_ui/widgets/transparent_scaffold.dart';

class NotificationAndSoundPage extends StatefulWidget {
  const NotificationAndSoundPage({Key? key}) : super(key: key);

  @override
  State<NotificationAndSoundPage> createState() =>
      _NotificationAndSoundPageState();
}

class _NotificationAndSoundPageState extends State<NotificationAndSoundPage> {
  NotificationAndSoundConfig _config = const NotificationAndSoundConfig();
  bool _loading = true;

  bool get _shouldShowVibrateToggle {
    if (kIsWeb) {
      return false;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
      case TargetPlatform.iOS:
        return true;
      default:
        return false;
    }
  }

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final config = await NotificationAndSoundSettingsStore.load();
    if (!mounted) {
      return;
    }
    setState(() {
      _config = config;
      _loading = false;
    });
  }

  Future<void> _persist(NotificationAndSoundConfig config) async {
    setState(() {
      _config = config;
    });
    await NotificationAndSoundSettingsStore.save(config);
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: Text(
        title,
        style: const TextStyle(fontSize: 12, color: Color(0xff999999)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return TransparentScaffold(
      title: s.notificationSoundTitle,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    CardBackground(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildSectionTitle(s.notificationSectionAppClosed),
                          Column(
                            children: ListTile.divideTiles(
                              context: context,
                              tiles: [
                                CommonListTile(
                                  title: s.notificationBackgroundC2C,
                                  trailingType: TrailingType.onOff,
                                  switchValue: _config.backgroundC2C,
                                  onSwitchChanged: (value) {
                                    _persist(
                                      _config.copyWith(backgroundC2C: value),
                                    );
                                  },
                                ),
                                CommonListTile(
                                  title: s.notificationBackgroundGroup,
                                  trailingType: TrailingType.onOff,
                                  switchValue: _config.backgroundGroup,
                                  onSwitchChanged: (value) {
                                    _persist(
                                      _config.copyWith(backgroundGroup: value),
                                    );
                                  },
                                ),
                                CommonListTile(
                                  title: s.notificationBackgroundGeneral,
                                  trailingType: TrailingType.onOff,
                                  switchValue: _config.backgroundNotification,
                                  onSwitchChanged: (value) {
                                    _persist(
                                      _config.copyWith(
                                        backgroundNotification: value,
                                      ),
                                    );
                                  },
                                ),
                                CommonListTile(
                                  title: s.notificationBackgroundSound,
                                  trailingType: TrailingType.onOff,
                                  switchValue: _config.backgroundSound,
                                  onSwitchChanged: (value) {
                                    _persist(
                                      _config.copyWith(backgroundSound: value),
                                    );
                                  },
                                ),
                              ],
                            ).toList(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    CardBackground(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildSectionTitle(s.notificationSectionAppOpen),
                          Column(
                            children: ListTile.divideTiles(
                              context: context,
                              tiles: [
                                CommonListTile(
                                  title: s.notificationForegroundC2C,
                                  trailingType: TrailingType.onOff,
                                  switchValue: _config.foregroundC2C,
                                  onSwitchChanged: (value) {
                                    _persist(
                                      _config.copyWith(foregroundC2C: value),
                                    );
                                  },
                                ),
                                CommonListTile(
                                  title: s.notificationForegroundGroup,
                                  trailingType: TrailingType.onOff,
                                  switchValue: _config.foregroundGroup,
                                  onSwitchChanged: (value) {
                                    _persist(
                                      _config.copyWith(foregroundGroup: value),
                                    );
                                  },
                                ),
                                CommonListTile(
                                  title: s.notificationForegroundGeneral,
                                  trailingType: TrailingType.onOff,
                                  switchValue: _config.foregroundNotification,
                                  onSwitchChanged: (value) {
                                    _persist(
                                      _config.copyWith(
                                        foregroundNotification: value,
                                      ),
                                    );
                                  },
                                ),
                                CommonListTile(
                                  title: s.notificationForegroundSound,
                                  trailingType: TrailingType.onOff,
                                  switchValue: _config.foregroundSound,
                                  onSwitchChanged: (value) {
                                    _persist(
                                      _config.copyWith(foregroundSound: value),
                                    );
                                  },
                                ),
                                if (_shouldShowVibrateToggle)
                                  CommonListTile(
                                    title: s.notificationForegroundVibrate,
                                    trailingType: TrailingType.onOff,
                                    switchValue: _config.foregroundVibrate,
                                    onSwitchChanged: (value) {
                                      _persist(
                                        _config.copyWith(
                                          foregroundVibrate: value,
                                        ),
                                      );
                                    },
                                  ),
                              ],
                            ).toList(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
