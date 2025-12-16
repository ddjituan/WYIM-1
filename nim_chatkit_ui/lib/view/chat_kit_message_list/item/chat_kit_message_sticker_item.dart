import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:nim_chatkit_ui/model/sticker_attachment.dart';

class ChatKitMessageStickerItem extends StatelessWidget {
  final NIMMessage message;
  final StickerAttachment sticker;
  final bool showBg;

  const ChatKitMessageStickerItem({
    Key? key,
    required this.message,
    required this.sticker,
    this.showBg = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 120,
      height: 120,
      color: showBg ? Colors.white : Colors.transparent,
      child: Lottie.asset(
        sticker.path,
        package: 'nim_chatkit_ui',
        decoder: LottieComposition.decodeGZip,
      ),
    );
  }
}
