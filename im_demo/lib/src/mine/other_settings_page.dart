import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:laicai_chat/l10n/S.dart';
import 'package:netease_common_ui/ui/background.dart';
import 'package:netease_common_ui/widgets/common_list_tile.dart';
import 'package:netease_common_ui/widgets/transparent_scaffold.dart';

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
    final s = S.of(context);

    return TransparentScaffold(
      title: s.otherSettingsTitle,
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
                              s.otherSettingsChatSection,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xff999999),
                              ),
                            ),
                          ),
                          CommonListTile(
                            title: s.otherSettingsShowMessageTime,
                            trailingType: TrailingType.onOff,
                            switchValue: _config.showEachMessageTime,
                            onSwitchChanged: (value) {
                              _persist(
                                _config.copyWith(showEachMessageTime: value),
                              );
                            },
                          ),
                          if (Global.enableTranslate)
                            CommonListTile(
                              title: s.otherSettingsAutoTranslate,
                              trailingType: TrailingType.onOff,
                              switchValue: _config.autoTranslate,
                              onSwitchChanged: (value) {
                                _persist(
                                  _config.copyWith(autoTranslate: value),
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
