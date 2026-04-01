import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:common/common.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart' as inapp;
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/login/im_login_service.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_windows/webview_windows.dart' as windows_webview;
import 'package:nim_chatkit/router/imkit_router.dart';
import 'package:im_demo/l10n/S.dart';

const _discoverUrlKey = 'discover_page_url';
// W7QkT7mlS/aLWo9eShw+KV==京东多快好省

class DiscoverProxyConfig {
  final String host;
  final int port;
  final String type;
  final String? username;
  final String? password;

  const DiscoverProxyConfig({
    required this.host,
    required this.port,
    this.type = 'https',
    this.username,
    this.password,
  });
}

class DiscoverProxyBridge {
  static const MethodChannel _channel = MethodChannel('proxy');

  // Android-only local forward proxy to inject Proxy-Authorization for upstream auth proxies.
  static final _LocalProxyServer _localProxyServer = _LocalProxyServer();

  static DiscoverProxyConfig _defaultConfig = const DiscoverProxyConfig(
    host: '202.95.8.12',
    port: 7890,
    type: 'http',
    username: 'laicai',
    password: '12312312',
  );

  static DiscoverProxyConfig get defaultConfig => _defaultConfig;

  static void setDefaultConfig(DiscoverProxyConfig config) {
    _defaultConfig = config;
  }

  static bool get _isIOS =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void> enable({
    required String host,
    required int port,
    String type = 'https',
    String? username,
    String? password,
  }) async {
    if (_isIOS) {
      try {
        await _channel.invokeMethod('setProxy', {
          'host': host,
          'port': port,
          'type': type,
          if (username?.isNotEmpty == true) 'username': username,
          if (password?.isNotEmpty == true) 'password': password,
        });
      } catch (e) {
        debugPrint('Discover proxy enable failed (iOS): $e');
      }
      return;
    }

    if (_isAndroid) {
      try {
        final scheme = type.toLowerCase();
        final useLocalForward =
            (username?.isNotEmpty == true) && (password?.isNotEmpty == true);
        String hostToUse = host;
        int portToUse = port;
        String proxyScheme = scheme;
        if (useLocalForward) {
          await _localProxyServer.start(
            upstreamHost: host,
            upstreamPort: port,
            scheme: scheme,
            username: username!,
            password: password!,
          );
          hostToUse = InternetAddress.loopbackIPv4.address;
          portToUse = _localProxyServer.port;
          proxyScheme = 'http'; // local forward is plain HTTP
        } else {
          await _localProxyServer.stop();
        }

        // Android ProxyController rejects URLs with credentials; only host:port is allowed.
        final proxyUrl = '$proxyScheme://$hostToUse:$portToUse';
        await inapp.ProxyController.instance().setProxyOverride(
          settings: inapp.ProxySettings(
            proxyRules: [inapp.ProxyRule(url: proxyUrl)],
          ),
        );
      } catch (e) {
        debugPrint('Discover proxy enable failed (Android): $e');
      }
    }
  }

  static Future<void> disable() async {
    if (_isIOS) {
      try {
        await _channel.invokeMethod('clearProxy');
      } catch (e) {
        debugPrint('Discover proxy disable failed (iOS): $e');
      }
      return;
    }

    if (_isAndroid) {
      try {
        await inapp.ProxyController.instance().clearProxyOverride();
      } catch (e) {
        debugPrint('Discover proxy disable failed (Android): $e');
      }
      await _localProxyServer.stop();
    }
  }
}

class _LocalProxyServer {
  ServerSocket? _server;
  int _port = 0;
  String? _upstreamHost;
  int? _upstreamPort;
  String? _scheme;
  String? _basicAuth;

  int get port => _port;

  Future<void> start({
    required String upstreamHost,
    required int upstreamPort,
    required String scheme,
    required String username,
    required String password,
  }) async {
    _upstreamHost = upstreamHost;
    _upstreamPort = upstreamPort;
    _scheme = scheme;
    _basicAuth = base64.encode(utf8.encode('$username:$password'));

    if (_server != null) {
      return;
    }

    _server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    _port = _server!.port;
    _server!.listen(_handleClient, onError: (e, _) => debugPrint('$e'));
  }

  Future<void> stop() async {
    final srv = _server;
    _server = null;
    _port = 0;
    _basicAuth = null;
    if (srv != null) {
      await srv.close();
    }
  }

  Future<void> _handleClient(Socket client) async {
    Socket? upstream;
    StreamSubscription<List<int>>? clientSub;
    StreamSubscription<List<int>>? upstreamSub;
    bool handshaked = false;

    Future<void> closeAll() async {
      await clientSub?.cancel();
      await upstreamSub?.cancel();
      upstream?.destroy();
      client.destroy();
    }

    try {
      final clientBuffer = <int>[];
      clientSub = client.listen((data) async {
        if (handshaked) {
          upstream?.add(data);
          return;
        }

        clientBuffer.addAll(data);
        final idx = _indexOfCrlfCrlf(clientBuffer);
        if (idx == -1) {
          return;
        }

        final headerBytes = clientBuffer.sublist(0, idx);
        final headerText =
            const Latin1Codec().decode(headerBytes, allowInvalid: true);
        final lines = headerText.split('\r\n');
        if (lines.isEmpty) {
          await closeAll();
          return;
        }
        final parts = lines.first.split(' ');
        if (parts.length < 2 || parts.first.toUpperCase() != 'CONNECT') {
          client.add(utf8.encode('HTTP/1.1 501 Not Implemented\r\n\r\n'));
          await closeAll();
          return;
        }
        final target = parts[1];
        String? targetHost;
        int? targetPort;
        if (target.contains(':')) {
          final hp = target.split(':');
          targetHost = hp[0];
          targetPort = int.tryParse(hp[1]);
        }
        if (targetHost == null || targetPort == null) {
          client.add(utf8.encode('HTTP/1.1 400 Bad Request\r\n\r\n'));
          await closeAll();
          return;
        }

        try {
          upstream = await Socket.connect(_upstreamHost!, _upstreamPort!);
        } catch (e) {
          client.add(utf8.encode('HTTP/1.1 502 Bad Gateway\r\n\r\n'));
          await closeAll();
          return;
        }

        final connectReq = StringBuffer()
          ..write('CONNECT $targetHost:$targetPort HTTP/1.1\r\n')
          ..write('Host: $targetHost:$targetPort\r\n')
          ..write('Proxy-Authorization: Basic $_basicAuth\r\n')
          ..write('Proxy-Connection: keep-alive\r\n')
          ..write('Connection: keep-alive\r\n')
          ..write('\r\n');
        upstream!.add(utf8.encode(connectReq.toString()));

        final upstreamBuffer = <int>[];
        upstreamSub = upstream!.listen((uData) {
          if (!handshaked) {
            upstreamBuffer.addAll(uData);
            final uidx = _indexOfCrlfCrlf(upstreamBuffer);
            if (uidx == -1) {
              return;
            }
            final headerText = const Latin1Codec()
                .decode(upstreamBuffer.sublist(0, uidx), allowInvalid: true);
            if (!headerText.startsWith('HTTP/1.1 200') &&
                !headerText.startsWith('HTTP/1.0 200')) {
              client.add(utf8.encode('HTTP/1.1 502 Bad Gateway\r\n\r\n'));
              unawaited(closeAll());
              return;
            }
            final remain = upstreamBuffer.sublist(uidx + 4);
            client.add(
                utf8.encode('HTTP/1.1 200 Connection Established\r\n\r\n'));
            if (remain.isNotEmpty) {
              client.add(remain);
            }
            final remainingFromClient = clientBuffer.sublist(idx + 4);
            if (remainingFromClient.isNotEmpty) {
              upstream!.add(remainingFromClient);
            }
            handshaked = true;
            return;
          }
          client.add(uData);
        }, onError: (e, _) async {
          debugPrint('Local proxy upstream error: $e');
          await closeAll();
        }, onDone: () async {
          await closeAll();
        }, cancelOnError: true);

        // after setting upstream listener, resume client stream to forward to upstream
        final remainingFromClient = clientBuffer.sublist(idx + 4);
        if (remainingFromClient.isNotEmpty) {
          upstream!.add(remainingFromClient);
        }
      }, onError: (e, _) async {
        debugPrint('Local proxy client error: $e');
        await closeAll();
      }, onDone: () async {
        await closeAll();
      }, cancelOnError: true);
    } catch (e) {
      debugPrint('Local proxy client error: $e');
      await closeAll();
    }
  }

  Future<_ProxyRequest?> _readHeaders(Socket client) async {
    final completer = Completer<_ProxyRequest?>();
    final bytes = <int>[];
    late StreamSubscription<List<int>> sub;
    sub = client.listen((data) {
      bytes.addAll(data);
      final idx = _indexOfCrlfCrlf(bytes);
      if (idx != -1) {
        sub.cancel();
        final headerBytes = bytes.sublist(0, idx);
        final headerText =
            const Latin1Codec().decode(headerBytes, allowInvalid: true);
        final lines = headerText.split('\r\n');
        if (lines.isEmpty) {
          completer.complete(null);
          return;
        }
        final parts = lines.first.split(' ');
        if (parts.length < 2) {
          completer.complete(null);
          return;
        }
        final method = parts[0];
        final target = parts[1];
        String? host;
        int? port;
        if (target.contains(':')) {
          final hp = target.split(':');
          host = hp[0];
          port = int.tryParse(hp[1]);
        }
        completer.complete(_ProxyRequest(method, host, port));
      }
    }, onError: (e, _) {
      completer.complete(null);
    }, onDone: () {
      if (!completer.isCompleted) {
        completer.complete(null);
      }
    }, cancelOnError: true);
    return completer.future;
  }

  Future<String?> _readUntilBlankLine(Socket socket) async {
    final completer = Completer<String?>();
    final bytes = <int>[];
    late StreamSubscription<List<int>> sub;
    sub = socket.listen((data) {
      bytes.addAll(data);
      final idx = _indexOfCrlfCrlf(bytes);
      if (idx != -1) {
        sub.cancel();
        final headerBytes = bytes.sublist(0, idx);
        completer.complete(
            const Latin1Codec().decode(headerBytes, allowInvalid: true));
      }
    }, onError: (e, _) {
      completer.complete(null);
    }, onDone: () {
      if (!completer.isCompleted) {
        completer.complete(null);
      }
    }, cancelOnError: true);
    return completer.future;
  }

  int _indexOfCrlfCrlf(List<int> data) {
    for (int i = 0; i + 3 < data.length; i++) {
      if (data[i] == 13 &&
          data[i + 1] == 10 &&
          data[i + 2] == 13 &&
          data[i + 3] == 10) {
        return i;
      }
    }
    return -1;
  }
}

class _ProxyRequest {
  final String method;
  final String? targetHost;
  final int? targetPort;
  _ProxyRequest(this.method, this.targetHost, this.targetPort);
}

class DiscoverPage extends StatefulWidget {
  const DiscoverPage({Key? key, this.onBindingCanceled}) : super(key: key);

  final VoidCallback? onBindingCanceled;

  @override
  DiscoverPageState createState() => DiscoverPageState();
}

class DiscoverPageState extends State<DiscoverPage> with RouteAware {
  static const double _floatingWidth = 108;
  static const double _floatingHeight = 30;
  static const double _floatingMargin = 16;
  static const Radius _segmentRadius = Radius.circular(_floatingHeight / 2);
  static const BorderRadius _leftSegmentRadius = BorderRadius.only(
    topLeft: _segmentRadius,
    bottomLeft: _segmentRadius,
  );
  static const BorderRadius _rightSegmentRadius = BorderRadius.only(
    topRight: _segmentRadius,
    bottomRight: _segmentRadius,
  );

  // Test hook: set true to skip binding dialog and load a fixed URL to verify proxy.
  static const bool _proxyTestMode = kDebugMode && false;
  static const String _proxyTestUrl = 'https://whatismyipaddress.com/';

  late final bool _isIOS =
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
  late final bool _isAndroid =
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  late final bool _isWindows =
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;
  WebViewController? _webViewController;
  inapp.InAppWebViewController? _androidWebViewController;
  windows_webview.WebviewController? _windowsWebViewController;
  StreamSubscription<windows_webview.LoadingState>? _windowsLoadingSubscription;
  StreamSubscription<windows_webview.WebErrorStatus>?
      _windowsLoadErrorSubscription;
  bool _windowsInitialized = false;
  String? _currentUrl;
  String? _currentCode;
  bool _isLoading = false;
  bool _isPrompting = false;
  String? _lastWebError;
  late final TextEditingController _urlController;
  Offset? _floatingOffset;
  Offset? _dragStartOffset;
  Size _layoutSize = Size.zero;
  Offset _lastEffectiveOffset = Offset.zero;
  bool _isDragging = false;
  Future<void>? _restoreFuture;

  String get _invalidActivationMessage =>
      S.of(context).discoverInvalidActivationMessage;

  StreamSubscription? _onUserProfileChangedSubscription;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController();
    _initUserProfileListen();
    if (_proxyTestMode && (_isAndroid || _isIOS)) {
      _retryWithProxy();
    }
    _restoreFuture = _proxyTestMode ? _applyTestUrl() : _restoreCachedUrl();
    Future.microtask(() {
      final route = ModalRoute.of(context);
      if (route != null) {
        IMKitRouter.instance.routeObserver.subscribe(this, route);
      }
    });
  }

  @override
  void dispose() {
    IMKitRouter.instance.routeObserver.unsubscribe(this);
    _windowsLoadingSubscription?.cancel();
    _windowsLoadErrorSubscription?.cancel();
    _windowsWebViewController?.dispose();
    _onUserProfileChangedSubscription?.cancel();
    unawaited(_androidWebViewController?.clearCache());
    _urlController.dispose();
    _webViewController?.clearCache();
    unawaited(DiscoverProxyBridge.disable());
    super.dispose();
  }

  void _initUserProfileListen() {
    if (!Platform.isAndroid && !Platform.isIOS) {
      return;
    }
    _onUserProfileChangedSubscription =
        NimCore.instance.userService.onUserProfileChanged.listen((event) {
      final accountId = getIt<IMLoginService>().userInfo?.accountId;

      if (accountId == null) {
        return;
      }
      for (final user in event) {
        if (user.accountId == accountId) {
          print("ddd==UserProfile changed ${user.serverExtension}");
          final serverExtension = json.decode(user.serverExtension ?? '{}');
          final pStr = serverExtension['proxy'];
          if (pStr != null) {
            final parts = pStr.split('|');
            if (parts.length == 3) {
              final hostPort = parts[0].split(':');
              if (hostPort.length == 2) {
                final host = hostPort[0];
                final port = int.tryParse(hostPort[1]);
                if (port != null) {
                  print(
                      "ddd==Enabling proxy with host=$host port=$port username=${parts[1]}");
                  DiscoverProxyBridge.enable(
                    host: host,
                    port: port,
                    username: parts[1],
                    password: parts[2],
                  );
                }
              }
            }
          }
        }
      }
    });
  }

  Future<void> _restoreCachedUrl() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) {
      return;
    }
    String? cachedUrl = prefs.getString(_discoverUrlKey);
    if (cachedUrl?.isNotEmpty == true) {
      String? encodedToUse;

      for (final prefix in validKeyStart) {
        if (cachedUrl!.startsWith(prefix)) {
          cachedUrl = cachedUrl.replaceAll(prefix, "");
          break;
        }
      }
      final decoded = _decodeActivationCode(cachedUrl!);
      if (decoded != null && _isValidActivationUrl(decoded)) {
        encodedToUse = cachedUrl;
      } else if (_isValidActivationUrl(cachedUrl)) {
        final normalized = _normalizeUrl(cachedUrl);
        final upgradedCode = StringOffset.encode(normalized);
        await prefs.setString(_discoverUrlKey, upgradedCode);
        if (!mounted) {
          return;
        }
        encodedToUse = upgradedCode;
      }
      if (encodedToUse != null) {
        setState(() {
          _currentCode = encodedToUse;
        });
      }
    }
  }

  WebViewController _createConfiguredController() {
    return WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (mounted) {
              setState(() {
                _isLoading = true;
              });
            }
          },
          onPageFinished: (_) {
            if (mounted) {
              setState(() {
                _isLoading = false;
              });
            }
          },
          onWebResourceError: _handleWebError,
          onHttpError: _handleHttpError,
        ),
      );
  }

  Future<bool> _promptForUrl({bool force = false, String? initialValue}) async {
    if (!mounted || _isPrompting) {
      return false;
    }
    _isPrompting = true;
    final s = S.of(context);

    var candidate = initialValue ?? _currentCode ?? '';
    var success = false;

    try {
      while (mounted) {
        _urlController
          ..text = candidate
          ..selection = TextSelection.fromPosition(
            TextPosition(offset: candidate.length),
          );

        final newUrl = await _showUrlDialog(force: force);

        String trimmed = newUrl?.trim() ?? '';
        if (trimmed.isEmpty) {
          if (force && (_currentUrl?.isEmpty ?? true)) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                widget.onBindingCanceled?.call();
              }
            });
          }
          success = false;
          break;
        }

        String origin = trimmed;

        for (final prefix in validKeyStart) {
          if (trimmed.startsWith(prefix)) {
            origin = trimmed.replaceAll(prefix, "");
            break;
          }
        }

        final decoded = _decodeActivationCode(origin);
        if (decoded == null || !_isValidActivationUrl(decoded)) {
          if (mounted) {
            ChatToast.toast(s.discoverActivationErrorToast);
          }
          candidate = trimmed;
          continue;
        }

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_discoverUrlKey, trimmed);
        if (mounted) {
          _applyBinding(encodedCode: trimmed, decodedUrl: decoded);
        }
        success = true;
        break;
      }
    } finally {
      _isPrompting = false;
    }

    return success;
  }

  Future<String?> _showUrlDialog({required bool force}) {
    final s = S.of(context);
    return showDialog<String>(
      context: context,
      barrierDismissible: !force,
      builder: (context) {
        return AlertDialog(
          title: Text(s.discoverBindDialogTitle),
          content: TextField(
            controller: _urlController,
            decoration: InputDecoration(hintText: s.discoverBindHint),
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.done,
            onSubmitted: (value) => Navigator.of(context).pop(value.trim()),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(s.discoverDialogCancel),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.of(context).pop(_urlController.text.trim()),
              child: Text(s.discoverDialogConfirm),
            ),
          ],
        );
      },
    );
  }

  Future<bool> ensureUrlBinding() async {
    if (_proxyTestMode) {
      await (_restoreFuture ?? Future.value());
      return true;
    }
    await (_restoreFuture ?? Future.value());
    if (_currentUrl?.isNotEmpty == true && _hasActiveWebView) {
      return true;
    }
    if (_loadBoundUrlIfNeeded()) {
      return true;
    }
    return await _promptForUrl(force: true);
  }

  bool _loadBoundUrlIfNeeded({bool forceReload = false}) {
    final encoded = _currentCode;
    if (encoded?.isNotEmpty != true) {
      return false;
    }
    final decoded = _decodeActivationCode(encoded!);
    if (decoded == null || !_isValidActivationUrl(decoded)) {
      return false;
    }
    final normalized = _normalizeUrl(decoded);
    if (!forceReload &&
        _currentUrl == normalized &&
        _webViewController != null) {
      return true;
    }
    _applyBinding(
      encodedCode: encoded,
      decodedUrl: normalized,
      removeErr: !forceReload,
    );
    return true;
  }

  String _normalizeUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    return 'https://$trimmed';
  }

  void _refresh() {
    if (_isAndroid) {
      _androidWebViewController?.reload();
    } else {
      _loadBoundUrlIfNeeded(forceReload: true);
    }
  }

  Future<void> _applyTestUrl() async {
    _applyBinding(
      encodedCode: _proxyTestUrl,
      decodedUrl: _proxyTestUrl,
    );
  }

  Future<void> _retryWithProxy() async {
    final serverExtension = getIt<IMLoginService>().userInfo?.serverExtension;
    final mapExtension = serverExtension != null
        ? (json.decode(serverExtension) as Map<String, dynamic>)
        : {};
    mapExtension['action'] = 'get_proxy';

    final params =
        NIMUserUpdateParam(serverExtension: json.encode(mapExtension));
    print("ddd==updateSelfUserProfile params: ${params.serverExtension}");
    final res =
        await NimCore.instance.userService.updateSelfUserProfile(params);
    print("ddd==updateSelfUserProfile result: $res");

    // final config = DiscoverProxyBridge.defaultConfig;
    // await DiscoverProxyBridge.enable(
    //   host: config.host,
    //   port: config.port,
    //   type: config.type,
    //   username: config.username,
    //   password: config.password,
    // );
    // _refresh();
  }

  Future<void> _changeUrl() async {
    await _promptForUrl(force: true, initialValue: _currentCode);
  }

  Future<void> _deleteUrl() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_discoverUrlKey);
    if (!mounted) {
      return;
    }
    setState(() {
      _currentUrl = null;
      _currentCode = null;
      _webViewController = null;
      _androidWebViewController = null;
      _windowsLoadingSubscription?.cancel();
      _windowsLoadErrorSubscription?.cancel();
      _windowsLoadingSubscription = null;
      _windowsLoadErrorSubscription = null;
      _windowsWebViewController?.dispose();
      _windowsWebViewController = null;
      _windowsInitialized = false;
      _isLoading = false;
      _lastWebError = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _promptForUrl(force: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final hasUrl = _currentUrl?.isNotEmpty == true;
    final webViewReady = hasUrl && _hasActiveWebView;
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            _layoutSize = Size(constraints.maxWidth, constraints.maxHeight);

            final defaultLeft =
                constraints.maxWidth - _floatingWidth - _floatingMargin;
            final effectiveDefaultLeft = defaultLeft >= 0 ? defaultLeft : 0.0;
            final defaultOffset = Offset(effectiveDefaultLeft, _floatingMargin);

            final candidateOffset = _floatingOffset ?? defaultOffset;
            final effectiveOffset = _clampOffset(candidateOffset);
            _lastEffectiveOffset = effectiveOffset;

            return Stack(
              children: [
                if (hasUrl)
                  Positioned.fill(
                    child: _buildWebViewContent(),
                  )
                else
                  Center(
                    child: ElevatedButton(
                      onPressed: () => _promptForUrl(force: true),
                      child: Text(s.discoverBindDialogTitle),
                    ),
                  ),
                if (hasUrl && _lastWebError != null)
                  Positioned.fill(
                    child: _buildErrorOverlay(),
                  ),
                if (hasUrl && _isLoading)
                  const Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    child: LinearProgressIndicator(
                      minHeight: 2,
                    ),
                  ),
                Positioned(
                  left: effectiveOffset.dx,
                  top: effectiveOffset.dy,
                  child: _buildFloatingControls(webViewReady),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildFloatingControls(bool hasUrl) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onLongPressStart: _handleLongPressStart,
      onLongPressMoveUpdate: _handleLongPressMoveUpdate,
      onLongPressEnd: _handleLongPressEnd,
      onPanUpdate: _handlePanUpdate,
      onPanEnd: _handlePanEnd,
      onPanCancel: _handlePanCancel,
      child: Material(
        elevation: 6,
        shadowColor: Colors.black26,
        color: Colors.white,
        borderRadius: BorderRadius.circular(_floatingHeight / 2),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: _floatingWidth,
          height: _floatingHeight,
          child: Row(
            children: [
              Expanded(
                child: _buildSegment(
                  icon: Icons.refresh,
                  borderRadius: _leftSegmentRadius,
                  onTap: hasUrl ? _refresh : null,
                ),
              ),
              Container(
                width: 1,
                // margin: const EdgeInsets.symmetric(vertical: 10),
                color: Colors.black12,
              ),
              Expanded(
                child: Builder(
                  builder: (buttonContext) => _buildSegment(
                    icon: Icons.more_horiz,
                    borderRadius: _rightSegmentRadius,
                    onTap: () => _showMoreMenu(buttonContext),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSegment({
    required IconData icon,
    required BorderRadius borderRadius,
    VoidCallback? onTap,
  }) {
    final isEnabled = onTap != null;
    return InkWell(
      onTap: onTap,
      borderRadius: borderRadius,
      child: SizedBox(
        height: _floatingHeight,
        child: Center(
          child: Icon(
            icon,
            size: 20,
            color: isEnabled ? Colors.black87 : Colors.black26,
          ),
        ),
      ),
    );
  }

  bool get _hasActiveWebView {
    if (_isWindows) {
      final controller = _windowsWebViewController;
      if (controller == null) {
        return false;
      }
      return controller.value.isInitialized;
    }
    if (_isAndroid) {
      return _androidWebViewController != null;
    }
    return _webViewController != null;
  }

  Widget _buildWebViewContent() {
    if (_isWindows) {
      final controller = _windowsWebViewController;
      if (controller == null || !controller.value.isInitialized) {
        return const Center(child: CircularProgressIndicator());
      }
      return windows_webview.Webview(
        controller,
        permissionRequested: _handleWindowsPermissionRequested,
      );
    }
    if (_isAndroid) {
      return inapp.InAppWebView(
        initialUrlRequest: _currentUrl != null
            ? inapp.URLRequest(url: inapp.WebUri(_currentUrl!))
            : null,
        initialSettings: inapp.InAppWebViewSettings(
          javaScriptEnabled: true,
        ),
        onWebViewCreated: (controller) {
          _androidWebViewController = controller;
        },
        onLoadStart: (_, __) {
          if (mounted) {
            setState(() {
              _isLoading = true;
              _lastWebError = null;
            });
          }
        },
        onLoadStop: (_, __) {
          if (mounted) {
            setState(() {
              _isLoading = false;
            });
          }
        },
        onReceivedError: (_, request, ___) {
          // Ignore subframe/resource errors; only surface main-frame failures.
          if (request.isForMainFrame == true && mounted) {
            setState(() {
              _isLoading = false;
              _lastWebError = _invalidActivationMessage;
            });
          }
        },
        onReceivedHttpError: (_, request, ___) {
          if (request.isForMainFrame == true && mounted) {
            setState(() {
              _isLoading = false;
              _lastWebError = _invalidActivationMessage;
            });
          }
        },
      );
    }
    final controller = _webViewController;
    if (controller == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return WebViewWidget(controller: controller);
  }

  Future<void> _loadWindowsUrl(String url) async {
    final controller = await _ensureWindowsWebViewController();
    if (controller == null || !mounted) {
      return;
    }
    try {
      await controller.loadUrl(url);
    } on PlatformException catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoading = false;
        _lastWebError = e.message ?? _invalidActivationMessage;
      });
    }
  }

  Future<windows_webview.WebviewController?>
      _ensureWindowsWebViewController() async {
    if (!_isWindows) {
      return null;
    }
    _windowsWebViewController ??= windows_webview.WebviewController();
    final controller = _windowsWebViewController!;
    _windowsLoadErrorSubscription ??= controller.onLoadError.listen((error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoading = false;
        _lastWebError = _invalidActivationMessage;
      });
    });
    _windowsLoadingSubscription ??=
        controller.loadingState.listen(_handleWindowsLoadingState);
    if (_windowsInitialized) {
      return controller;
    }
    try {
      await controller.initialize();
      await controller.setBackgroundColor(Colors.transparent);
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
        _lastWebError = e.message ?? _invalidActivationMessage;
      });
    }
    return controller;
  }

  void _handleWindowsLoadingState(windows_webview.LoadingState state) {
    if (!mounted) {
      return;
    }
    setState(() {
      _isLoading = state == windows_webview.LoadingState.loading;
    });
  }

  Future<windows_webview.WebviewPermissionDecision>
      _handleWindowsPermissionRequested(
    String url,
    windows_webview.WebviewPermissionKind kind,
    bool isUserInitiated,
  ) async {
    return windows_webview.WebviewPermissionDecision.allow;
  }

  void _handleLongPressStart(LongPressStartDetails details) {
    _floatingOffset ??= _lastEffectiveOffset;
    _dragStartOffset = _lastEffectiveOffset;
    _isDragging = true;
  }

  void _handleLongPressMoveUpdate(LongPressMoveUpdateDetails details) {
    if (_dragStartOffset == null) {
      return;
    }
    final updatedOffset = _dragStartOffset! + details.offsetFromOrigin;
    setState(() {
      _floatingOffset = _clampOffset(updatedOffset);
    });
  }

  void _handleLongPressEnd(LongPressEndDetails details) {
    _dragStartOffset = null;
    _isDragging = false;
  }

  void _handlePanUpdate(DragUpdateDetails details) {
    if (!_isDragging) {
      return;
    }
    final start = _floatingOffset ?? _dragStartOffset ?? _lastEffectiveOffset;
    setState(() {
      _floatingOffset = _clampOffset(start + details.delta);
      _dragStartOffset = _floatingOffset;
    });
  }

  void _handlePanEnd(DragEndDetails details) {
    _isDragging = false;
  }

  void _handlePanCancel() {
    _isDragging = false;
  }

  void resetFloatingPosition() {
    if (!mounted) {
      return;
    }
    final shouldReset =
        _floatingOffset != null || _dragStartOffset != null || _isDragging;
    if (!shouldReset) {
      return;
    }
    setState(() {
      _floatingOffset = null;
      _dragStartOffset = null;
      _isDragging = false;
      _lastEffectiveOffset = Offset.zero;
    });
  }

  @override
  void didPush() {
    resetFloatingPosition();
    super.didPush();
  }

  @override
  void didPopNext() {
    resetFloatingPosition();
    super.didPopNext();
  }

  Offset _clampOffset(Offset offset) {
    if (_layoutSize == Size.zero) {
      return offset;
    }
    final maxDx = (_layoutSize.width - _floatingWidth)
        .clamp(0.0, double.infinity)
        .toDouble();
    final maxDy = (_layoutSize.height - _floatingHeight)
        .clamp(0.0, double.infinity)
        .toDouble();
    final dx = offset.dx.clamp(0.0, maxDx).toDouble();
    final dy = offset.dy.clamp(0.0, maxDy).toDouble() - 15;
    return Offset(dx, dy);
  }

  void _applyBinding({
    required String encodedCode,
    required String decodedUrl,
    removeErr = true,
  }) {
    final normalizedUrl = _normalizeUrl(decodedUrl);
    if (_isWindows) {
      setState(() {
        _currentCode = encodedCode;
        _currentUrl = normalizedUrl;
        _isLoading = true;
        if (removeErr) {
          _lastWebError = null;
        }
      });
      unawaited(_loadWindowsUrl(normalizedUrl));
      return;
    }
    if (_isAndroid) {
      setState(() {
        _currentCode = encodedCode;
        _currentUrl = normalizedUrl;
        _isLoading = true;
        if (removeErr) {
          _lastWebError = null;
        }
      });
      final controller = _androidWebViewController;
      if (controller != null) {
        controller.loadUrl(
          urlRequest: inapp.URLRequest(url: inapp.WebUri(normalizedUrl)),
        );
      }
      return;
    }
    final controller = _webViewController ?? _createConfiguredController();
    setState(() {
      _currentCode = encodedCode;
      _currentUrl = normalizedUrl;
      _isLoading = true;
      _webViewController = controller;
      if (removeErr) {
        _lastWebError = null;
      }
    });
    controller.loadRequest(Uri.parse(normalizedUrl));
  }

  String? _decodeActivationCode(String code) {
    try {
      if (!_hasRequiredChineseMarkers(code)) {
        return null;
      }
      final decoded = StringOffset.decode(code);
      if (decoded.isEmpty) {
        return null;
      }
      return decoded.trim();
    } catch (_) {
      return null;
    }
  }

  bool _hasRequiredChineseMarkers(String input) {
    return true;
  }

  bool _isValidActivationUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) {
      return false;
    }
    final lower = trimmed.toLowerCase();
    if (!lower.startsWith('http://') && !lower.startsWith('https://')) {
      return false;
    }
    final parsed = Uri.tryParse(trimmed);
    if (parsed == null) {
      return false;
    }
    final scheme = parsed.scheme.toLowerCase();
    if (scheme != 'http' && scheme != 'https') {
      return false;
    }
    final host = parsed.host.toLowerCase();
    if (host.isEmpty) {
      return false;
    }
    return true;
  }

  Future<void> _showMoreMenu(BuildContext buttonContext) async {
    final s = S.of(context);
    final renderBox = buttonContext.findRenderObject() as RenderBox?;
    final overlayState = Overlay.maybeOf(context);
    final overlay = overlayState?.context.findRenderObject() as RenderBox?;
    if (renderBox == null || overlay == null) {
      await _changeUrl();
      return;
    }
    final position = RelativeRect.fromRect(
      Rect.fromPoints(
        renderBox.localToGlobal(Offset.zero, ancestor: overlay),
        renderBox.localToGlobal(
          renderBox.size.bottomRight(Offset.zero),
          ancestor: overlay,
        ),
      ),
      Offset.zero & overlay.size,
    );

    final action = await showMenu<_DiscoverMenuAction>(
      context: context,
      position: position,
      items: [
        PopupMenuItem<_DiscoverMenuAction>(
          value: _DiscoverMenuAction.change,
          child: Text(s.discoverChangeCode),
        ),
        PopupMenuItem<_DiscoverMenuAction>(
          value: _DiscoverMenuAction.delete,
          child: Text(s.discoverUnbindCode),
        ),
      ],
    );

    switch (action) {
      case _DiscoverMenuAction.change:
        await _changeUrl();
        break;
      case _DiscoverMenuAction.delete:
        await _deleteUrl();
        break;
      default:
        break;
    }
  }

  void _handleWebError(WebResourceError error) {
    if (!mounted) {
      return;
    }
    setState(() {
      _isLoading = false;
      _lastWebError = _invalidActivationMessage;
    });
  }

  void _handleHttpError(HttpResponseError error) {
    if (!mounted) {
      return;
    }
    setState(() {
      _isLoading = false;
      _lastWebError = _invalidActivationMessage;
    });
  }

  Widget _buildErrorOverlay() {
    final s = S.of(context);
    final message = _lastWebError ?? s.discoverInvalidActivationMessage;
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              size: 48,
              color: Color(0xFFE6605C),
            ),
            const SizedBox(height: 16),
            Text(
              s.discoverUnableToOpenTitle,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Color(0xFF333333),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF6B7280),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ElevatedButton(
                  onPressed: _refresh,
                  child: Text(s.quickAccountRefresh),
                ),
                const SizedBox(width: 12),
                OutlinedButton(
                  onPressed: _retryWithProxy,
                  child: Text(s.discoverRetryButton),
                ),
                const SizedBox(width: 12),
                OutlinedButton(
                  onPressed: _changeUrl,
                  child: Text(s.discoverChangeCode),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

enum _DiscoverMenuAction { change, delete }
