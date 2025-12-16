import 'package:flutter/material.dart';

class InAppMessageNotification extends StatelessWidget {
  const InAppMessageNotification({
    Key? key,
    required this.title,
    required this.body,
    this.subtitle,
    required this.onTap,
    required this.onClose,
  }) : super(key: key);

  final String title;
  final String body;
  final String? subtitle;
  final VoidCallback onTap;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final screenWidth = MediaQuery.of(context).size.width;
    final availableWidth = screenWidth > 32 ? screenWidth - 32 : screenWidth;
    final cardWidth = availableWidth.clamp(0.0, 420.0);
    final surfaceColor = colorScheme.surface;
    final outlineColor = colorScheme.outline.withAlpha((0.12 * 255).round());
    final titleStyle = textTheme.bodyLarge?.copyWith(
      color: colorScheme.onSurface,
      fontWeight: FontWeight.w600,
    );
    final subtitleStyle = textTheme.bodySmall?.copyWith(
      color: colorScheme.onSurfaceVariant,
    );
    final bodyStyle = textTheme.bodyMedium?.copyWith(
      color: colorScheme.onSurface.withAlpha((0.8 * 255).round()),
    );

    return SafeArea(
      child: Align(
        alignment: const Alignment(0, -0.9),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Material(
            color: Colors.transparent,
            child: GestureDetector(
              onTap: onTap,
              child: Container(
                width: cardWidth,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: outlineColor),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.max,
                  children: [
                    _NotificationAvatar(
                      title: title,
                      background: colorScheme.primary,
                      foreground: colorScheme.onPrimary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title,
                            style: titleStyle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          // if (subtitle?.trim().isNotEmpty == true)
                          //   Padding(
                          //     padding: const EdgeInsets.only(top: 2),
                          //     child: Text(
                          //       subtitle!.trim(),
                          //       style: subtitleStyle,
                          //       maxLines: 1,
                          //       overflow: TextOverflow.ellipsis,
                          //     ),
                          //   ),
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              body,
                              style: bodyStyle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      splashRadius: 18,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      onPressed: onClose,
                      icon: Icon(
                        Icons.close,
                        color: colorScheme.onSurface
                            .withAlpha((0.6 * 255).round()),
                        size: 18,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NotificationAvatar extends StatelessWidget {
  const _NotificationAvatar({
    required this.title,
    required this.background,
    required this.foreground,
  });

  final String title;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final trimmed = title.trim();
    final initial =
        trimmed.isNotEmpty ? trimmed.substring(0, 1).toUpperCase() : '?';
    return CircleAvatar(
      radius: 22,
      backgroundColor: background,
      child: Text(
        initial,
        style: Theme.of(context)
            .textTheme
            .titleMedium
            ?.copyWith(color: foreground, fontWeight: FontWeight.bold),
      ),
    );
  }
}
