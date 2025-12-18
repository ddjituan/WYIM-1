// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:netease_common/netease_common.dart';
import 'package:netease_common_ui/widgets/transparent_scaffold.dart';
import 'package:nim_chatkit/message/merge_message.dart';
import 'package:nim_chatkit/repo/chat_message_repo.dart';
import 'package:nim_chatkit_ui/view/chat_kit_message_list/item/mergedMessage/chat_kit_merged_message_item.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:common/common.dart';
import 'package:path_provider/path_provider.dart';

import '../../chat_kit_client.dart';
import '../../l10n/S.dart';
import '../chat_kit_message_list/item/chat_kit_message_item.dart';

class MergedMessagePage extends StatefulWidget {
  final MergedMessage mergedMessage;

  final NIMMessage message;

  final ChatUIConfig? chatUIConfig;

  final ChatKitMessageBuilder? messageBuilder;

  const MergedMessagePage(
      {Key? key,
      required this.mergedMessage,
      required this.message,
      this.chatUIConfig,
      this.messageBuilder})
      : super(key: key);

  @override
  _MergedMessagePageState createState() => _MergedMessagePageState();
}

class _MergedMessagePageState extends State<MergedMessagePage> {
  List<NIMMessage> messages = List.empty(growable: true);

  ChatUIConfig? chatUIConfig;

  @override
  void initState() {
    chatUIConfig = widget.chatUIConfig ?? ChatKitClient.instance.chatUIConfig;
    var mergedMsg = widget.mergedMessage;
    mergedMsg.messageId = widget.message.messageClientId;
    getMessagesFromMergedMessage(mergedMsg).then((value) {
      if (value.isSuccess && value.data != null) {
        setState(() {
          messages.addAll(value.data!);
        });
      } else {
        Alog.e(
            tag: 'MergedMessagePage',
            content:
                'getMessagesFromMergedMessage error: ${value.errorDetails}');
        ChatToast.toast(S.of(context).chatMessageInfoError);
        Navigator.pop(context);
      }
    });
    super.initState();
  }

  ///获取合并转发消息中的消息列表
  static Future<NIMResult<List<NIMMessage>>> getMessagesFromMergedMessage(
      MergedMessage mergedMsg) async {
    var directory;
    if (Platform.isAndroid) {
      directory = await getExternalStorageDirectory();
    } else {
      directory = await getApplicationDocumentsDirectory();
    }

    if (directory == null) {
      return NIMResult.failure(message: 'directory is null');
    }
    final fileName = '${ChatMessageRepo.mergeFileName}${mergedMsg.messageId}';
    final filePath = '${directory.path}/$fileName';
    //先下载文件
    final downloadRes = await NimCore.instance.storageService
        .downloadFile(mergedMsg.url, filePath);
    if (downloadRes.isSuccess) {
      //读取文件
      final file = File(filePath);
      if (file.existsSync()) {
        //校验md5
        var fileMd5 = await file.md5;
        if (fileMd5 != mergedMsg.md5) {
          return NIMResult.failure(message: 'file md5 not match');
        }
        //读取文件内容
        final List<int> fileStream = file.readAsBytesSync();
        final fileContent = utf8.decode(fileStream);
        final lines = fileContent.split('\n');
        List<NIMMessage> messages = List.empty(growable: true);
        if (lines.length > 1) {
          for (int i = 1; i < lines.length; i++) {
            // 反序列化
            final data = jsonDecode(lines[i]);
            print("ddd==${i}---${data}");
            final message =
                NIMMessage(attachment: NIMMessageAttachment.fromJson(data));
            message.createTime = DateTime.now().millisecondsSinceEpoch;
            message.serverExtension = jsonEncode({
              mergedMessageNickKey: data[mergedMessageNickKey],
            });

            print("ddd==message---${message.toJson()}");
            messages.add(message);
            // final msg = await NimCore.instance.messageService
            //     .messageDeserialization(lines[i]);
            // if (msg.isSuccess && msg.data != null) {
            //   messages.add(msg.data!);
            // }
          }
          return NIMResult.success(data: messages);
        } else {
          return NIMResult.failure(message: 'file is empty');
        }
      } else {
        return NIMResult.failure(message: 'file not exist');
      }
    } else {
      return NIMResult.failure(message: downloadRes.errorDetails);
    }
  }

  @override
  Widget build(BuildContext context) {
    return TransparentScaffold(
        centerTitle: true,
        title: S.of(context).chatMessageChatHistory,
        elevation: 0.5,
        appBarBackgroundColor: Colors.white,
        body: Container(
          color: Colors.white,
          constraints: BoxConstraints.expand(),
          child: ListView.builder(
            itemCount: messages.length,
            shrinkWrap: true,
            itemBuilder: (context, index) {
              var msg = messages[index];
              var lastTime = index > 0 ? messages[index - 1].createTime : null;
              return ChatKitMergedMessageItem(
                message: msg,
                chatTitle: widget.mergedMessage.sessionName,
                lastMessageTime: lastTime,
                chatUIConfig: chatUIConfig,
                messageBuilder:
                    widget.messageBuilder ?? chatUIConfig?.messageBuilder,
              );
            },
          ),
        ));
  }
}
