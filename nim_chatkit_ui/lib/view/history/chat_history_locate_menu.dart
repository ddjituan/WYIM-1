// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'package:flutter/material.dart';

import '../../l10n/S.dart';

class ChatHistoryLocateMenu {
  final BuildContext context;
  final Offset globalPosition;
  final VoidCallback onLocate;

  const ChatHistoryLocateMenu({
    required this.context,
    required this.globalPosition,
    required this.onLocate,
  });

  Future<void> show() async {
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final selected = await showMenu<int>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromLTWH(globalPosition.dx, globalPosition.dy, 0, 0),
        Offset.zero & overlay.size,
      ),
      items: [
        PopupMenuItem<int>(
          value: 1,
          child: Text(S.of(context).chatSearchLocateMessage),
        ),
      ],
    );
    if (selected == 1) {
      onLocate();
    }
  }
}
