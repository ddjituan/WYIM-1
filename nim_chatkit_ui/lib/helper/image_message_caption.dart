import 'package:nim_core_v2/nim_core.dart';

/// SDK 创建图片消息时写在 text 上的默认文案。
/// 这些内容仍按纯图片消息渲染；说明文字和它们不同才显示在图片下方。
const Set<String> kDefaultImageMessageTexts = <String>{
  '图片',
  '[图片]',
  'Image',
  '[Image]',
  'Ảnh',
  '[Ảnh]',
};

String? imageMessageCaption(NIMMessage message) {
  if (message.messageType != NIMMessageType.image) {
    return null;
  }
  return imageCaptionText(
    text: message.text,
    attachment: message.attachment,
  );
}

String? imageCaptionText({
  required String? text,
  NIMMessageAttachment? attachment,
}) {
  final raw = text?.trim() ?? '';
  if (raw.isEmpty || isDefaultImageCaptionText(raw, attachment: attachment)) {
    return null;
  }
  return raw;
}

bool isDefaultImageMessageText(NIMMessage message, String text) {
  return isDefaultImageCaptionText(text, attachment: message.attachment);
}

bool isDefaultImageCaptionText(
  String text, {
  NIMMessageAttachment? attachment,
}) {
  final value = text.trim();
  if (value.isEmpty || kDefaultImageMessageTexts.contains(value)) {
    return true;
  }
  final raw = attachment?.raw?.trim() ?? '';
  if (raw.isNotEmpty && value == raw) {
    return true;
  }
  if (attachment is! NIMMessageImageAttachment) {
    return false;
  }
  final name = attachment.name?.trim() ?? '';
  if (name.isNotEmpty &&
      (value == name || value == imageMessageBaseName(name))) {
    return true;
  }
  final path = attachment.path?.trim() ?? '';
  if (path.isNotEmpty &&
      (value == path || value == imageMessageBaseName(path))) {
    return true;
  }
  return false;
}

String imageMessageBaseName(String path) {
  final normalized = path.replaceAll('\\', '/');
  final index = normalized.lastIndexOf('/');
  if (index >= 0 && index < normalized.length - 1) {
    return normalized.substring(index + 1);
  }
  return normalized;
}
