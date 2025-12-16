// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:netease_common_ui/widgets/common_browse_page.dart';

import '../../l10n/S.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({Key? key}) : super(key: key);

  static const String _versionNumber = 'V1.0.0';
  static const String _buildNumber = '';
  static const String _copyrightText = 'COPYRIGHT © 2025';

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
                  trailing: Text(
                    '$_versionNumber',
                    style: titleStyle,
                  ),
                  onTap: () {},
                ),
                const Divider(height: 1, color: CommonColors.color_f5f8fc),
                // _buildInfoTile(
                //   context,
                //   title: S.of(context).mineProduct,
                //   trailing: Row(
                //     mainAxisSize: MainAxisSize.min,
                //     children: [
                //       Text(
                //         S.of(context).mineAbout,
                //         style: titleStyle,
                //       ),
                //       const SizedBox(width: 6),
                //       SvgPicture.asset(
                //         'assets/ic_right_arrow.svg',
                //         width: 16,
                //         height: 16,
                //       ),
                //     ],
                //   ),
                //   onTap: () {
                //     Navigator.push(
                //       context,
                //       MaterialPageRoute(
                //         builder: (context) => CommonBrowser(
                //           title: S.of(context).mineAbout,
                //           url: 'https://netease.im/m/',
                //         ),
                //       ),
                //     );
                //   },
                // ),
              ],
            ),
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.only(bottom: 24),
            child: Text(
              _copyrightText,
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
