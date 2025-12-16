import 'dart:convert';

import 'package:desktop_multi_window/desktop_multi_window.dart';
import 'package:flutter/material.dart';

class DesktopNotificationWindow extends StatefulWidget {
  const DesktopNotificationWindow(
      {Key? key, required this.controller, this.args})
      : super(key: key);

  final WindowController controller;
  final Map<String, dynamic>? args;

  static Widget fromLaunchArgs(List<String> args) {
    final windowId = int.parse(args[1]);
    final Map<String, dynamic> payload =
        (args.length > 2 && args[2].isNotEmpty) ? jsonDecode(args[2]) : {};
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: DesktopNotificationWindow(
        controller: WindowController.fromWindowId(windowId),
        args: payload,
      ),
    );
  }

  @override
  State<DesktopNotificationWindow> createState() =>
      _DesktopNotificationWindowState();
}

class _DesktopNotificationWindowState extends State<DesktopNotificationWindow> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 5), () async {
      if (!mounted) return;
      try {
        await widget.controller.close();
      } catch (_) {}
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.args?['title'] as String? ?? '新消息';
    final text = widget.args?['text'] as String? ?? '';
    final avatar = widget.args?['avatar'] as String?;
    final senderName = widget.args?['senderName'] as String?;
    final isGroup = widget.args?['isGroup'] as bool? ?? false;

    return Material(
      color: Colors.transparent,
      child: GestureDetector(
        onTap: () async {
          await DesktopMultiWindow.invokeMethod(0, 'openChat', {
            'userID': widget.args?['userID'],
            'groupID': widget.args?['groupID'],
          });
          try {
            await widget.controller.close();
          } catch (_) {}
        },
        child: Center(
          child: Container(
            width: 320,
            height: 120,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 18,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                _NotificationAvatar(
                  title: title,
                  avatar: avatar,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      if (isGroup &&
                          senderName != null &&
                          senderName.isNotEmpty)
                        Text(
                          senderName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      Text(
                        text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NotificationAvatar extends StatelessWidget {
  const _NotificationAvatar({required this.title, this.avatar});

  final String title;
  final String? avatar;

  @override
  Widget build(BuildContext context) {
    if (avatar != null && avatar!.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Image.network(
          avatar!,
          width: 44,
          height: 44,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildPlaceholder(),
        ),
      );
    }
    return _buildPlaceholder();
  }

  Widget _buildPlaceholder() {
    final initial = title.isNotEmpty ? title.characters.first : 'A';
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [Color(0xFF59ACF2), Color(0xFF428CD0)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
