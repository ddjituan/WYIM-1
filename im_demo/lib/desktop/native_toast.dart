import 'package:flutter/services.dart';

class NativeToast {
  static const MethodChannel _channel = MethodChannel('app.native_toast');

  static Future<void> show({
    required String title,
    required String text,
    String? userID,
    String? groupID,
    int durationMs = 5000,
    bool? isDark,
    String? avatar,
  }) async {
    final args = <String, dynamic>{
      'title': title,
      'text': text,
      'durationMs': durationMs,
    };
    if (userID != null) args['userID'] = userID;
    if (groupID != null) args['groupID'] = groupID;
    if (isDark != null) args['isDark'] = isDark;
    if (avatar != null) args['avatar'] = avatar;
    await _channel.invokeMethod('showToast', args);
  }

  static void setOnClickHandler(
    Future<void> Function(String? userID, String? groupID) handler,
  ) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onClick') {
        final map = (call.arguments as Map?)?.cast<String, dynamic>();
        await handler(map?['userID'] as String?, map?['groupID'] as String?);
      }
    });
  }
}
