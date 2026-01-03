// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:common/utils/toast.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../l10n/S.dart';

Future<bool> haveConnectivity({bool showToast = true}) async {
  var connection = await Connectivity().checkConnectivity();
  if (connection.isEmpty) {
    return false;
  }
  if (connection.first == ConnectivityResult.none && showToast) {
    ChatToast.toast(S.of().networkErrorTip);
  }
  return connection.first != ConnectivityResult.none;
}
