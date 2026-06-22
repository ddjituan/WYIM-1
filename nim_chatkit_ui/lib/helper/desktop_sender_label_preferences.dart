import 'package:flutter/foundation.dart';

class DesktopSenderLabelPreferences {
  DesktopSenderLabelPreferences._();

  static final ValueNotifier<bool> showAccountTypeNotifier =
      ValueNotifier<bool>(false);
  static final ValueNotifier<bool> showDeviceInfoNotifier =
      ValueNotifier<bool>(false);

  static bool get showAccountType => showAccountTypeNotifier.value;
  static bool get showDeviceInfo => showDeviceInfoNotifier.value;

  static void toggleShowAccountType() {
    showAccountTypeNotifier.value = !showAccountTypeNotifier.value;
  }

  static void toggleShowDeviceInfo() {
    showDeviceInfoNotifier.value = !showDeviceInfoNotifier.value;
  }
}
