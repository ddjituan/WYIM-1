// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:async';

import 'package:common/utils/toast.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/cupertino.dart';
import 'package:yunxin_alog/yunxin_alog.dart';

import '../l10n/S.dart';

abstract class BaseState<T extends StatefulWidget> extends State<T>
    with WidgetsBindingObserver {
  bool hasNetWork = true;

  StreamSubscription? _netSub;

  Duration retryTime = Duration(seconds: 3);

  Timer? _netTimer;

  String tag = '';

  void _updateConnectivity() {
    if (!mounted) {
      return;
    }
    Connectivity().checkConnectivity().then((value) {
      if (!mounted) {
        return;
      }
      setState(() {
        hasNetWork = _isNetWorkAvailable(value);
        _retryNetworkIfNeed();
      });
    });
  }

  bool _isNetWorkAvailable(List<ConnectivityResult> connects) {
    return connects.contains(ConnectivityResult.mobile) ||
        connects.contains(ConnectivityResult.wifi) ||
        connects.contains(ConnectivityResult.ethernet) ||
        connects.contains(ConnectivityResult.bluetooth) ||
        connects.contains(ConnectivityResult.vpn);
  }

  void _retryNetworkIfNeed() {
    if (!mounted) {
      return;
    }
    _netTimer?.cancel();
    if (hasNetWork == false) {
      _netTimer = Timer(retryTime, () {
        if (!mounted) {
          return;
        }
        _updateConnectivity();
      });
    } else {
      _netTimer = null;
    }
  }

  @override
  @mustCallSuper
  void initState() {
    tag = "$runtimeType@$hashCode";
    Alog.i(tag: tag, content: "$tag init state");
    WidgetsBinding.instance.addObserver(this);
    _netSub = Connectivity().onConnectivityChanged.listen((event) {
      if (!mounted) {
        return;
      }
      setState(() {
        hasNetWork = _isNetWorkAvailable(event);
      });
    });
    _updateConnectivity();
    super.initState();
  }

  @override
  @mustCallSuper
  void dispose() {
    Alog.i(tag: tag, content: "$tag dispose");
    WidgetsBinding.instance.removeObserver(this);
    _netSub?.cancel();
    _netTimer?.cancel();
    super.dispose();
  }

  @override
  @mustCallSuper
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _updateConnectivity();
    }
    super.didChangeAppLifecycleState(state);
    Alog.i(tag: tag, content: "$tag ${state.toString()}");
    onAppLifecycleState(state);
  }

  void onAppLifecycleState(AppLifecycleState state) {}

  bool checkNetwork({bool showToast = true}) {
    if (hasNetWork == false && showToast) {
      ChatToast.toast(S.of().networkErrorTip);
      return false;
    }
    return true;
  }
}
