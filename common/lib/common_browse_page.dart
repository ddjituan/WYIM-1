// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_windows/webview_windows.dart' as windows_webview;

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

  late final bool _isWindows =
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;
  WebViewController? _controller;
  windows_webview.WebviewController? _windowsController;
  StreamSubscription<windows_webview.LoadingState>? _windowsLoadingSubscription;
  StreamSubscription<windows_webview.WebErrorStatus>?
  _windowsLoadErrorSubscription;
  bool _windowsInitialized = false;
  bool _isLoading = false;
  String? _lastWebError;

  @override
  void initState() {
    super.initState();
    if (_isWindows) {
      unawaited(_setupWindowsController());
    } else {
      _setupMobileController();
    }
  }

  @override
  void dispose() {
    _windowsLoadingSubscription?.cancel();
    _windowsLoadErrorSubscription?.cancel();
    _windowsController?.dispose();
    super.dispose();
  }

  void _setupMobileController() {
    final controller = WebViewController()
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
    _controller = controller;
  }

  Future<void> _setupWindowsController() async {
    final controller = await _ensureWindowsController();
    if (!mounted || controller == null) {
      return;
    }
    setState(() {
      _isLoading = true;
      _lastWebError = null;
    });
    try {
      await controller.loadUrl(widget.url);
    } on PlatformException catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoading = false;
        _lastWebError = e.message ?? 'Failed to load page.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: widget.backgroundColor ?? Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(child: _buildWebView()),
            if (_isLoading)
              const Positioned.fill(
                child: IgnorePointer(
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
            if (_lastWebError != null)
              Positioned.fill(
                child: Container(
                  color: (widget.backgroundColor ?? Colors.white).withOpacity(
                    0.9,
                  ),
                  child: Center(child: Text(_lastWebError!)),
                ),
              ),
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

  Widget _buildWebView() {
    if (_isWindows) {
      final controller = _windowsController;
      if (controller == null || !controller.value.isInitialized) {
        return const Center(child: CircularProgressIndicator());
      }
      return windows_webview.Webview(
        controller,
        permissionRequested: _handleWindowsPermissionRequested,
      );
    }
    final controller = _controller;
    if (controller == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return WebViewWidget(controller: controller);
  }

  Future<windows_webview.WebviewController?> _ensureWindowsController() async {
    if (!_isWindows) {
      return null;
    }
    _windowsController ??= windows_webview.WebviewController();
    final controller = _windowsController!;
    _windowsLoadErrorSubscription ??= controller.onLoadError.listen((
      windows_webview.WebErrorStatus error,
    ) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoading = false;
        _lastWebError = error.toString();
      });
      widget.onWebResourceError?.call(
        const WebResourceError(
          errorCode: -1,
          description: 'Windows webview load error',
          errorType: WebResourceErrorType.unknown,
          isForMainFrame: true,
        ),
      );
    });
    _windowsLoadingSubscription ??= controller.loadingState.listen((
      windows_webview.LoadingState state,
    ) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoading = state == windows_webview.LoadingState.loading;
      });
    });
    if (_windowsInitialized) {
      return controller;
    }
    try {
      await controller.initialize();
      await controller.setBackgroundColor(
        widget.backgroundColor ?? Colors.white,
      );
      await controller.setPopupWindowPolicy(
        windows_webview.WebviewPopupWindowPolicy.deny,
      );
      if (!mounted) {
        return controller;
      }
      setState(() {
        _windowsInitialized = true;
      });
    } on PlatformException catch (e) {
      if (!mounted) {
        return controller;
      }
      setState(() {
        _windowsInitialized = false;
        _isLoading = false;
        _lastWebError = e.message ?? 'Failed to initialize webview.';
      });
    }
    return controller;
  }

  Future<windows_webview.WebviewPermissionDecision>
  _handleWindowsPermissionRequested(
    String url,
    windows_webview.WebviewPermissionKind kind,
    bool isUserInitiated,
  ) async {
    return windows_webview.WebviewPermissionDecision.allow;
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
