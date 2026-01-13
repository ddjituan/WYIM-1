// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'common_kit_client_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class CommonKitClientLocalizationsVi extends CommonKitClientLocalizations {
  CommonKitClientLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get networkErrorTip =>
      'Mạng hiện tại không khả dụng. Vui lòng kiểm tra cài đặt mạng của bạn.';

  @override
  String get sure => 'Xác nhận';

  @override
  String get cancel => 'Hủy';

  @override
  String get takePhoto => 'Chụp ảnh';

  @override
  String get choosePhoto => 'Chọn ảnh';

  @override
  String get permissionRequestTip => 'Vui lòng thêm quyền trong trang cài đặt';

  @override
  String get webConnectError => 'Lỗi tải trang web';

  @override
  String get imagePickerRecent => 'Gần đây';

  @override
  String get imagePickerCamera => 'Máy ảnh';

  @override
  String get imagePickerScreenshots => 'Ảnh chụp màn hình';

  @override
  String get permissionCameraTitle =>
      'Hướng dẫn sử dụng quyền truy cập máy ảnh';

  @override
  String get permissionCameraContent =>
      'Các trường hợp người dùng chụp ảnh, quay video và thực hiện cuộc gọi video';

  @override
  String get permissionStorageTitle =>
      'Hướng dẫn sử dụng quyền truy cập bộ nhớ';

  @override
  String get permissionStorageContent =>
      'Các trường hợp người dùng truy cập tệp, hình ảnh và video';

  @override
  String get permissionSystemCheck =>
      'Không thể lấy được quyền. Vui lòng vào trang cài đặt hệ thống để thiết lập.';
}
