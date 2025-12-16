import 'package:flutter/material.dart';
import 'package:netease_common_ui/ui/background.dart';
import 'package:netease_common_ui/widgets/common_list_tile.dart';
import 'package:netease_common_ui/widgets/transparent_scaffold.dart';

import 'other_settings_settings.dart';

class OtherSettingsPage extends StatefulWidget {
  const OtherSettingsPage({Key? key}) : super(key: key);

  @override
  State<OtherSettingsPage> createState() => _OtherSettingsPageState();
}

class _OtherSettingsPageState extends State<OtherSettingsPage> {
  bool _loading = true;
  OtherSettingsConfig _config = const OtherSettingsConfig();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final config = await OtherSettingsStore.load();
    if (!mounted) {
      return;
    }
    setState(() {
      _config = config;
      _loading = false;
    });
  }

  Future<void> _persist(OtherSettingsConfig config) async {
    setState(() {
      _config = config;
    });
    await OtherSettingsStore.save(config);
  }

  @override
  Widget build(BuildContext context) {
    return TransparentScaffold(
      title: '其他设置',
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
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                            child: Text(
                              '聊天',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xff999999),
                              ),
                            ),
                          ),
                          CommonListTile(
                            title: '显示每条消息时间',
                            trailingType: TrailingType.onOff,
                            switchValue: _config.showEachMessageTime,
                            onSwitchChanged: (value) {
                              _persist(
                                _config.copyWith(showEachMessageTime: value),
                              );
                            },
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
