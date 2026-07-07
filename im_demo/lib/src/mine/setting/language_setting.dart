// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:flutter/material.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:netease_common_ui/widgets/transparent_scaffold.dart';
import 'package:netease_common_ui/base/default_language.dart';
import 'package:nim_chatkit/repo/config_repo.dart';

import '../../../l10n/S.dart';
import '../../home/home_page.dart';

class LanguageSettingPage extends StatefulWidget {
  final Widget? backWidget;
  final WidgetBuilder? backPageBuilder;

  const LanguageSettingPage({Key? key, this.backWidget, this.backPageBuilder})
      : super(key: key);

  @override
  State<LanguageSettingPage> createState() => _LanguageSettingPageState();
}

class _LanguageSettingPageState extends State<LanguageSettingPage> {
  String selectedLanguage = languageEn;

  String _resolveCurrentLanguage() {
    final current = CommonUIDefaultLanguage.commonDefaultLanguage;
    if (current == languageZh || current == languageEn || current == 'vi') {
      return current!;
    }
    final localeCode =
        Localizations.localeOf(context).languageCode.toLowerCase();
    if (localeCode == languageZh || localeCode == 'vi') {
      return localeCode;
    }
    return languageEn;
  }

  void initLanguage() async {
    final saveLanguage = await ConfigRepo.getLanguage();
    if (!mounted) {
      return;
    }
    if (saveLanguage == languageZh ||
        saveLanguage == languageEn ||
        saveLanguage == 'vi') {
      selectedLanguage = saveLanguage!;
    } else {
      selectedLanguage = _resolveCurrentLanguage();
    }
    setState(() {});
  }

  @override
  void initState() {
    initLanguage();
    super.initState();
  }

  void saveLanguage() {
    CommonUIDefaultLanguage.commonDefaultLanguage = selectedLanguage;
    ConfigRepo.updateLanguage(selectedLanguage);

    // Recreate the target page to avoid reusing a disposed widget instance.
    final Widget target = widget.backPageBuilder != null
        ? widget.backPageBuilder!(context)
        : (widget.backWidget ?? HomePage());

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (context) => target,
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return TransparentScaffold(
      title: S.of(context).language,
      actions: [
        TextButton(
          onPressed: () {
            saveLanguage();
          },
          child: Text(S.of(context).save),
        )
      ],
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              title: Text(
                S.of(context).languageChinese,
                style: const TextStyle(
                    color: CommonColors.color_333333, fontSize: 16),
              ),
              trailing: Radio<String>(
                value: languageZh,
                groupValue: selectedLanguage,
                onChanged: (value) {
                  setState(() {
                    selectedLanguage = value!;
                  });
                },
              ),
            ),
            ListTile(
              title: Text(S.of(context).languageEnglish,
                  style: const TextStyle(
                      color: CommonColors.color_333333, fontSize: 16)),
              trailing: Radio<String>(
                value: languageEn,
                groupValue: selectedLanguage,
                onChanged: (value) {
                  setState(() {
                    selectedLanguage = value!;
                  });
                },
              ),
            ),
            ListTile(
              title: Text(S.of(context).languageVietnamese,
                  style: const TextStyle(
                      color: CommonColors.color_333333, fontSize: 16)),
              trailing: Radio<String>(
                value: 'vi',
                groupValue: selectedLanguage,
                onChanged: (value) {
                  setState(() {
                    selectedLanguage = value!;
                  });
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
