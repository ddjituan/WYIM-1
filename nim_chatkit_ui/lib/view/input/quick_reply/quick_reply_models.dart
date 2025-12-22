import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../ne_special_text_span_builder.dart';
import '../../../l10n/S.dart';

const String kQuickReplyImagePrefix = '[image]';

class QuickReplyEntry {
  QuickReplyEntry(
      {required this.id, required this.title, required this.contents});

  factory QuickReplyEntry.create(
      {required String title, required List<String> contents}) {
    return QuickReplyEntry(
      id: DateTime.now().microsecondsSinceEpoch,
      title: title,
      contents: List<String>.from(contents),
    );
  }

  factory QuickReplyEntry.fromJson(Map<String, dynamic> json) {
    final dynamic rawContents = json['contents'];
    List<String> contents = <String>[];
    if (rawContents is List) {
      contents = rawContents.map((e) => (e ?? '').toString()).toList();
    }
    return QuickReplyEntry(
      id: json['id'] is int
          ? json['id'] as int
          : DateTime.now().microsecondsSinceEpoch,
      title: (json['title'] ?? '').toString(),
      contents: contents,
    );
  }

  final int id;
  final String title;
  final List<String> contents;

  QuickReplyEntry copyWith({String? title, List<String>? contents}) {
    return QuickReplyEntry(
      id: id,
      title: title ?? this.title,
      contents: contents != null ? List<String>.from(contents) : this.contents,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'contents': contents,
    };
  }
}

class QuickReplyImagePreview extends StatelessWidget {
  const QuickReplyImagePreview(
      {Key? key, required this.path, this.size = const Size(180, 180)})
      : super(key: key);

  final String path;
  final Size size;

  @override
  Widget build(BuildContext context) {
    final l10n = S.of(context);
    final double maxWidth = size.width;
    final double maxHeight = size.height;
    final File file = File(path);
    Widget fallback(String message) {
      return Container(
        width: maxWidth,
        height: maxHeight,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.black12,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.black12),
        ),
        child: Text(message,
            style: const TextStyle(fontSize: 12, color: Color(0xFF999999))),
      );
    }

    if (!file.existsSync()) {
      return fallback(l10n.quickReplyImageNotFound);
    }

    return FutureBuilder<ui.Image>(
      future: _decodeImage(file),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done ||
            !snapshot.hasData) {
          return fallback(l10n.quickReplyImageLoading);
        }
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.file(
            file,
            width: maxWidth,
            height: maxHeight,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) =>
                fallback(l10n.quickReplyImageLoadFailed),
          ),
        );
      },
    );
  }

  Future<ui.Image> _decodeImage(File file) async {
    final bytes = await file.readAsBytes();
    final Completer<ui.Image> completer = Completer<ui.Image>();
    ui.decodeImageFromList(bytes, (image) {
      completer.complete(image);
    });
    return completer.future;
  }
}

class QuickReplyContentsViewer extends StatelessWidget {
  const QuickReplyContentsViewer({
    Key? key,
    required this.contents,
    this.textColor = const Color(0xFF333333),
    this.fontSize = 16,
  }) : super(key: key);

  final List<String> contents;
  final Color textColor;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    if (contents.isEmpty) {
      return const SizedBox.shrink();
    }
    if (contents.length == 1) {
      return _renderContent(context, contents.first);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < contents.length; i++) ...[
          _renderContent(context, contents[i]),
          if (i != contents.length - 1) const SizedBox(height: 6),
        ],
      ],
    );
  }

  Widget _renderContent(BuildContext context, String raw) {
    final l10n = S.of(context);
    if (raw.startsWith(kQuickReplyImagePrefix)) {
      final String path = raw.substring(kQuickReplyImagePrefix.length);
      if (path.isEmpty) {
        final dimmedColor =
            textColor.withValues(alpha: (textColor.a * 0.6).clamp(0.0, 1.0));
        return Text(l10n.quickReplyImageInvalid,
            style: TextStyle(color: dimmedColor, fontStyle: FontStyle.italic));
      }
      return QuickReplyImagePreview(path: path);
    }

    if (raw.contains('resource:')) {
      // Markdown 渲染贴纸图片
      final String markdownData = raw == '*' ? '\\*' : raw;
      return MarkdownBody(
        data: markdownData,
        sizedImageBuilder: (config) {
          final String assetPath = config.uri.path.replaceAll('resource:', '');
          return Image(
            image: AssetImage(assetPath,
                package: config.uri.host.isEmpty ? null : config.uri.host),
            width: config.width ?? 22,
            height: config.height ?? 22,
          );
        },
        selectable: false,
        styleSheet: MarkdownStyleSheet.fromTheme(ThemeData(
          textTheme: TextTheme(
              bodyMedium: TextStyle(fontSize: fontSize, color: textColor)),
        )),
      );
    }

    final textStyle = TextStyle(fontSize: fontSize, color: textColor);
    final span = NeSpecialTextSpanBuilder().build(raw, textStyle: textStyle);
    return RichText(
      text: span,
      textScaler: MediaQuery.textScalerOf(context),
      overflow: TextOverflow.visible,
    );
  }
}
