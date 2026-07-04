import 'package:flutter/material.dart';
import 'package:nim_chatkit/router/imkit_router_factory.dart';
import 'package:nim_core_v2/nim_core.dart';

import 'desktop_navigation_helper.dart';
import 'navigation_helper.dart';

Future<void> popAndNavigateToChat(
  BuildContext context, {
  required String conversationId,
  required NIMConversationType conversationType,
  required NIMMessage anchor,
  String? teamId,
  int popCount = 1,
}) async {
  final navigator = Navigator.of(context);
  final navigationContext = navigator.context;

  for (var i = 0; i < popCount; i++) {
    if (navigator.canPop()) {
      navigator.pop();
    }
  }
  await WidgetsBinding.instance.endOfFrame;

  if (NavigationHelper.isDesktop) {
    final registry = DesktopNavigatorRegistry.instance;
    if (registry.navigator != null) {
      await registry.navigateToChat(
        groupID: teamId,
        conversationId: conversationId,
        conversationType: conversationType,
        anchor: anchor,
      );
      return;
    }
  }

  goToChatAndKeepHome(
    navigationContext,
    conversationId,
    conversationType,
    message: anchor,
  );
}
