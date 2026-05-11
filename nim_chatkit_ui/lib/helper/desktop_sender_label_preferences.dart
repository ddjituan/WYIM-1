import 'package:flutter/foundation.dart';

class DesktopSenderLabelPreferences {
  DesktopSenderLabelPreferences._();

  static final ValueNotifier<bool> showAccountTypeNotifier =
      ValueNotifier<bool>(false);

  static bool get showAccountType => showAccountTypeNotifier.value;

  static void toggleShowAccountType() {
    showAccountTypeNotifier.value = !showAccountTypeNotifier.value;
  }
}
