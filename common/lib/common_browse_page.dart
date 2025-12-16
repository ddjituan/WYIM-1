// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class CustomCommonBrowser extends StatefulWidget {
  const CustomCommonBrowser({
    super.key,
    this.title,
    required this.url,
    this.backgroundColor,
    this.onWebResourceError,
    this.onHttpError,
  });

  final String? title;
  final String url;
  final Color? backgroundColor;

  final void Function(WebResourceError error)? onWebResourceError;
  final void Function(HttpResponseError error)? onHttpError;

  @override
  State<StatefulWidget> createState() => _CustomCommonBrowserState();
}

class _CustomCommonBrowserState extends State<CustomCommonBrowser> {
  static const double _floatingSize = 44;
  static const double _floatingMargin = 16;
  static const BorderRadius _floatingRadius = BorderRadius.all(
    Radius.circular(_floatingSize / 2),
  );

  late WebViewController controller;

  @override
  void initState() {
    super.initState();
    // Enable virtual display.
    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            // Update loading bar.
          },
          onPageStarted: (String url) {},
          onPageFinished: (String url) {},
          onHttpError: (HttpResponseError error) {
            widget.onHttpError?.call(error);
          },
          onWebResourceError: (WebResourceError error) {
            widget.onWebResourceError?.call(error);
          },
          onNavigationRequest: (NavigationRequest request) {
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: widget.backgroundColor ?? Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(child: WebViewWidget(controller: controller)),
            Positioned(
              top: _floatingMargin,
              left: _floatingMargin,
              child: _buildBackButton(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBackButton(BuildContext context) {
    return Material(
      elevation: 6,
      shadowColor: Colors.black26,
      color: Colors.white,
      borderRadius: _floatingRadius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.of(context).maybePop();
        },
        child: SizedBox(
          width: _floatingSize,
          height: _floatingSize,
          child: const Center(
            child: Icon(Icons.chevron_left, size: 24, color: Colors.black87),
          ),
        ),
      ),
    );
  }
}
