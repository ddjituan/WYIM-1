import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:nim_chatkit_ui/l10n/S.dart';

import 'quick_reply_models.dart' as models;
import 'quick_reply_store.dart';

class DesktopQuickReplyPanel extends StatelessWidget {
  const DesktopQuickReplyPanel({
    Key? key,
    required this.entries,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
    required this.onApply,
    required this.onSend,
    required this.onToggleVisibility,
    required this.onManage,
  }) : super(key: key);

  final List<QuickReplyEntry> entries;
  final VoidCallback onAdd;
  final ValueChanged<QuickReplyEntry> onEdit;
  final ValueChanged<QuickReplyEntry> onDelete;
  final ValueChanged<QuickReplyEntry> onApply;
  final ValueChanged<QuickReplyEntry> onSend;
  final VoidCallback onToggleVisibility;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          left: BorderSide(color: const Color(0xffe5e6eb), width: 1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(context),
          const Divider(height: 1, color: Color(0xffe5e6eb)),
          Expanded(
            child: entries.isEmpty
                ? Container()
                : Scrollbar(
                    thumbVisibility: true,
                    child: ListView.separated(
                      itemCount: entries.length,
                      separatorBuilder: (_, __) =>
                          const Divider(height: 1, color: Color(0xfff0f2f5)),
                      itemBuilder: (context, index) {
                        final entry = entries[index];
                        return _QuickReplyTile(
                          entry: entry,
                          onApply: () => onApply(entry),
                          onSend: () => onSend(entry),
                          onEdit: () => onEdit(entry),
                          onDelete: () => onDelete(entry),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      alignment: Alignment.centerLeft,
      child: Row(
        children: [
          Expanded(
            child: Text(
              S.of(context).quickReplyManageTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF333333),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add, size: 18, color: Color(0xFF656A72)),
            tooltip: S.of(context).quickReplyAddTitle,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            padding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            onPressed: onAdd,
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined,
                size: 18, color: Color(0xFF656A72)),
            tooltip: S.of(context).quickReplyManageTitle,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            padding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            onPressed: onManage,
          ),
        ],
      ),
    );
  }
}

class _QuickReplyTile extends StatelessWidget {
  const _QuickReplyTile({
    Key? key,
    required this.entry,
    required this.onApply,
    required this.onSend,
    required this.onEdit,
    required this.onDelete,
  }) : super(key: key);

  final QuickReplyEntry entry;
  final VoidCallback onApply;
  final VoidCallback onSend;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onApply,
      onDoubleTap: onSend,
      onSecondaryTapDown: (details) {
        _showContextMenu(context, details);
      },
      child: _QuickReplyHoverPreview(
        contents: entry.contents,
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.centerLeft,
          child: Text(
            entry.title,
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFF333333),
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }

  void _showContextMenu(BuildContext context, TapDownDetails details) async {
    final overlayState = Overlay.maybeOf(context);
    if (overlayState == null) {
      return;
    }
    final overlay = overlayState.context.findRenderObject();
    if (overlay is! RenderBox) {
      return;
    }
    final position = RelativeRect.fromRect(
      Rect.fromLTWH(
        details.globalPosition.dx,
        details.globalPosition.dy,
        1,
        1,
      ),
      Offset.zero & overlay.size,
    );
    final selected = await showMenu<String>(
      context: context,
      position: position,
      items: [
        PopupMenuItem<String>(
            value: 'edit', child: Text(S.of(context).quickReplyEditTitle)),
        PopupMenuItem<String>(
            value: 'delete', child: Text(S.of(context).quickReplyDeleteTitle)),
      ],
    );
    switch (selected) {
      case 'edit':
        onEdit();
        break;
      case 'delete':
        onDelete();
        break;
      default:
        break;
    }
  }
}

class _QuickReplyHoverPreview extends StatefulWidget {
  const _QuickReplyHoverPreview({
    Key? key,
    required this.contents,
    required this.child,
  }) : super(key: key);

  final List<String> contents;
  final Widget child;

  @override
  State<_QuickReplyHoverPreview> createState() =>
      _QuickReplyHoverPreviewState();
}

class _QuickReplyHoverPreviewState extends State<_QuickReplyHoverPreview>
    with SingleTickerProviderStateMixin {
  OverlayEntry? _entry;
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 150),
    reverseDuration: const Duration(milliseconds: 100),
  );
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOut,
  );

  final LayerLink _layerLink = LayerLink();
  Timer? _showTimer;
  Timer? _hideTimer;
  bool _hovered = false;
  bool _visible = false;

  @override
  void dispose() {
    _cancelTimers();
    _controller.dispose();
    _removeEntry();
    super.dispose();
  }

  void _cancelTimers() {
    _showTimer?.cancel();
    _hideTimer?.cancel();
  }

  void _removeEntry() {
    _entry?.remove();
    _entry = null;
    _visible = false;
  }

  void _scheduleShow() {
    if (widget.contents.isEmpty) {
      return;
    }
    _cancelTimers();
    _showTimer = Timer(const Duration(milliseconds: 400), () {
      if (!_hovered) return;
      _showOverlay();
    });
  }

  void _scheduleHide() {
    _cancelTimers();
    _hideTimer = Timer(const Duration(milliseconds: 120), () {
      _hideOverlay();
    });
  }

  void _showOverlay() {
    if (_visible) {
      return;
    }
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) {
      return;
    }
    final renderObject = context.findRenderObject();
    if (renderObject is! RenderBox) {
      return;
    }
    final target = renderObject.localToGlobal(Offset.zero) & renderObject.size;
    final media = MediaQuery.of(context);
    final margin = const EdgeInsets.all(12);

    _entry = OverlayEntry(
      builder: (ctx) {
        return Positioned.fill(
          child: IgnorePointer(
            ignoring: true,
            child: CustomSingleChildLayout(
              delegate: _TooltipPositionDelegate(
                target: target,
                screenSize: media.size,
                margin: margin,
              ),
              child: FadeTransition(
                opacity: _opacity,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth:
                        math.min(280, media.size.width - margin.horizontal),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF4C4F57),
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x33000000),
                            blurRadius: 12,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: _QuickReplyTooltipBody(contents: widget.contents),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
    overlay.insert(_entry!);
    _visible = true;
    _controller.forward(from: 0);
  }

  Future<void> _hideOverlay() async {
    if (!_visible) {
      return;
    }
    try {
      await _controller.reverse();
    } catch (_) {}
    _removeEntry();
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _layerLink,
      child: MouseRegion(
        onEnter: (_) {
          _hovered = true;
          _scheduleShow();
        },
        onExit: (_) {
          _hovered = false;
          _scheduleHide();
        },
        child: widget.child,
      ),
    );
  }
}

class _TooltipPositionDelegate extends SingleChildLayoutDelegate {
  const _TooltipPositionDelegate({
    required this.target,
    required this.screenSize,
    required this.margin,
  });

  final Rect target;
  final Size screenSize;
  final EdgeInsets margin;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    return BoxConstraints.loose(
      Size(screenSize.width - margin.horizontal,
          screenSize.height - margin.vertical),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    double x = target.center.dx - childSize.width / 2;
    x = x.clamp(margin.left, size.width - margin.right - childSize.width);

    final below = target.bottom + 16;
    final above = target.top - 16 - childSize.height;
    double y;
    if (below + childSize.height <= size.height - margin.bottom) {
      y = below;
    } else {
      y = math.max(margin.top, above);
    }
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(covariant _TooltipPositionDelegate oldDelegate) {
    return target != oldDelegate.target ||
        screenSize != oldDelegate.screenSize ||
        margin != oldDelegate.margin;
  }
}

class _QuickReplyTooltipBody extends StatelessWidget {
  const _QuickReplyTooltipBody({required this.contents});

  final List<String> contents;

  @override
  Widget build(BuildContext context) {
    if (contents.isEmpty) {
      return Text(
        S.of(context).quickReplyPreviewNoContent,
        style: const TextStyle(color: Colors.white, fontSize: 14),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < contents.length; i++) ...[
          _buildItem(contents[i], context),
          if (i != contents.length - 1) const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _buildItem(String value, BuildContext context) {
    if (value.startsWith(kQuickReplyImagePrefix)) {
      final path = value.substring(kQuickReplyImagePrefix.length);
      if (path.isEmpty) {
        return Text(S.of(context).quickReplyImageInvalid,
            style: const TextStyle(color: Colors.white70, fontSize: 14));
      }
      final file = File(path);
      if (!file.existsSync()) {
        return Text(S.of(context).quickReplyImageNotFound,
            style: const TextStyle(color: Colors.white70, fontSize: 14));
      }
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.file(
          file,
          width: 160,
          height: 160,
          fit: BoxFit.cover,
        ),
      );
    }
    return models.QuickReplyContentsViewer(
      contents: [value],
      textColor: Colors.white,
      fontSize: 14,
    );
  }
}
