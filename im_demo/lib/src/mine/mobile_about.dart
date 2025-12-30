// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:netease_common_ui/utils/color_utils.dart';

import '../../l10n/S.dart';

class MobileAboutPage extends StatefulWidget {
  const MobileAboutPage({Key? key}) : super(key: key);

  static const String _copyrightText = 'COPYRIGHT © 2025';

  @override
  State<MobileAboutPage> createState() => _MobileAboutPageState();
}

class _MobileAboutPageState extends State<MobileAboutPage> {
  late final Future<String> _versionFuture;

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
    super.dispose();
  }

  Future<String> _loadVersion() async {
    final info = await PackageInfo.fromPlatform();
    final buildNumber =
        info.buildNumber.isNotEmpty ? '+${info.buildNumber}' : '';
    return '${info.version}$buildNumber';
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
                  child: Image.asset(
                    'assets/app_logo.png',
                    width: 72,
                    height: 72,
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
                const Divider(height: 1, color: CommonColors.color_f5f8fc),
              ],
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
