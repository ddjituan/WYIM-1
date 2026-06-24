// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:convert';
import 'dart:io';

import 'package:netease_common/netease_common.dart';
import 'package:nim_chatkit/model/contact_info.dart';
import 'package:nim_chatkit/model/custom_type_constant.dart';
import 'package:nim_chatkit/service_locator.dart';
import 'package:nim_chatkit/services/contact/contact_provider.dart';
import 'package:nim_chatkit/services/message/nim_chat_cache.dart';
import 'package:nim_chatkit/message/merge_message.dart';
import 'package:nim_chatkit/repo/chat_message_repo.dart';
import 'package:nim_chatkit_ui/helper/chat_message_user_helper.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:path_provider/path_provider.dart';

import 'chat_message_helper.dart';

class MergeMessageHelper {
  ///解析合并消息
  static MergedMessage? parseMergeMessage(NIMMessage message) {
    if (message.messageType == NIMMessageType.custom &&
        message.attachment?.raw?.isNotEmpty == true) {
      try {
        final data = jsonDecode(message.attachment!.raw!);
        if (data?[CustomMessageKey.type] ==
                CustomMessageType.customMergeMessageType &&
            data?[CustomMessageKey.data] is Map) {
          return MergedMessage.fromMap(
              (data![CustomMessageKey.data] as Map).cast<String, dynamic>());
        }
      } on FormatException catch (error) {
        print('parseMergeMessage invalid json: $error');
      } on TypeError catch (error) {
        print('parseMergeMessage invalid merge payload: $error');
      }
    }
    return null;
  }

  ///创建合并消息
  static Future<NIMResult<NIMMessage>> createMergedMessage(
      List<NIMMessage> messages) async {
    if (messages.isEmpty) {
      return NIMResult.failure(message: 'message list is empty');
    }
    final mergedMessage = await mergeMessage(messages);
    if (mergedMessage.isSuccess && mergedMessage.data != null) {
      final customMsgBuilder = await MessageCreator.createCustomMessage(
          '', jsonEncode(mergedMessage.data!));
      if (customMsgBuilder.isSuccess && customMsgBuilder.data != null) {
        customMsgBuilder.data!.pushConfig = NIMMessagePushConfig();
        return NIMResult.success(data: customMsgBuilder.data!);
      } else {
        return NIMResult.failure(message: customMsgBuilder.errorDetails);
      }
    } else {
      return NIMResult.failure(message: mergedMessage.errorDetails);
    }
  }

  static int getMergedMessageDepth(NIMMessage message) {
    var mergeMsg = parseMergeMessage(message);
    if (mergeMsg != null) {
      return mergeMsg.depth ?? 0;
    }
    return 0;
  }

  ///合并消息，返回Map
  static Future<NIMResult<Map<String, dynamic>>> mergeMessage(
      List<NIMMessage> messageList) async {
    if (messageList.isEmpty) {
      return NIMResult.failure(message: 'merge message list is empty');
    }
    final messages = messageList;

    if (messages.isEmpty) {
      return NIMResult.failure(message: 'filtrated messages is empty');
    }
    final messageUpload = await uploadMergedMessageFile(messages);
    if (messageUpload.isSuccess && messageUpload.data != null) {
      final Map<String, dynamic> result = {};
      result[CustomMessageKey.type] = CustomMessageType.customMergeMessageType;
      String url = messageUpload.data!.url;
      String md5 = messageUpload.data!.md5;
      var depth = 0;
      String sessionId;
      String sessionName;
      sessionId = (await NimCore.instance.conversationIdUtil
              .conversationTargetId(messages.first.conversationId!))
          .data!;
      if (messages.first.conversationType == NIMConversationType.p2p) {
        sessionName = await sessionId.getUserName(needAlias: false);
      } else if (messages.first.conversationType == NIMConversationType.team) {
        sessionName = NIMChatCache.instance.teamInfo?.name ?? sessionId;
      } else {
        sessionName = sessionId;
      }
      final List<MergeMessageAbstract> abstracts = List.empty(growable: true);
      for (int i = 0; i < messages.length; i++) {
        var message = messages[i];
        if (i < 3) {
          String userAccId = message.senderId!;
          String senderNick = (await getIt<ContactProvider>()
                      .getContact(userAccId, needFriend: false))
                  ?.getName(needAlias: false) ??
              userAccId;
          String content = ChatMessageHelper.getMessageBrief(message);
          abstracts.add(MergeMessageAbstract(
              senderNick: senderNick, content: content, userAccId: userAccId));
        }
        var mergeMsg = parseMergeMessage(message);
        if (mergeMsg != null &&
            mergeMsg.depth != null &&
            mergeMsg.depth! > depth) {
          depth = mergeMsg.depth!;
        }
      }
      depth++;
      result[CustomMessageKey.data] = MergedMessage(
              sessionId: sessionId,
              sessionName: sessionName,
              url: url,
              md5: md5,
              depth: depth,
              abstracts: abstracts)
          .toMap();
      return NIMResult.success(data: result);
    }
    return NIMResult.failure(message: messageUpload.errorDetails);
  }

  ///合并并上传消息，返回上传后的url和md5
  static Future<NIMResult<MessageUploadInfo>> uploadMergedMessageFile(
      List<NIMMessage> messages) async {
    final mergeMsg = await createForwardMessageListFileDetail(messages);
    if (mergeMsg.isSuccess && mergeMsg.data != null) {
      final List<int> fileBytes = utf8.encode(mergeMsg.data!);
      String fileName =
          "${ChatMessageRepo.mergeFileName}${DateTime.now().millisecondsSinceEpoch}";
      var directory;
      if (Platform.isAndroid) {
        directory = await getExternalStorageDirectory();
      } else {
        directory = await getApplicationDocumentsDirectory();
      }
      if (directory == null) {
        return NIMResult.failure(message: 'directory is null');
      }
      File file;
      try {
        file = File('${directory.path}/$fileName');
        file.writeAsBytesSync(fileBytes);
      } catch (e) {
        return NIMResult.failure(message: 'create file error ${e.toString()}');
      }
      final uploadTask = await NimCore.instance.storageService
          .createUploadFileTask(NIMUploadFileParams(filePath: file.path));
      if (uploadTask.data == null) {
        return NIMResult.failure(message: 'create task failed');
      }
      final uploadRes =
          await NimCore.instance.storageService.uploadFile(uploadTask.data!);
      if (uploadRes.isSuccess && uploadRes.data != null) {
        try {
          final md5 = await file.md5;
          file.delete();
          return NIMResult.success(
              data: MessageUploadInfo(uploadRes.data!, md5));
        } catch (exception) {
          return NIMResult.failure(
              message: 'get md5 error ${exception.toString()}');
        }
      } else {
        return NIMResult.failure(message: uploadRes.errorDetails);
      }
    } else {
      return NIMResult.failure(message: mergeMsg.errorDetails);
    }
  }

  static Future<NIMResult<String>> createForwardMessageListFileDetail(
      List<NIMMessage> messages) async {
    if (messages.isEmpty) {
      return NIMResult.failure(message: 'message is empty');
    }
    var sessionId = messages.first.conversationId;
    if (sessionId == null) {
      return NIMResult.failure(message: 'sessionId is null');
    }
    var forwardMsgList = messages.where((msg) {
      //不是来自同一会话，不添加
      //不是可以转发的类型，不添加,通知，语音，话单，机器人等不可转发
      return msg.conversationId == sessionId &&
          (msg.messageType != NIMMessageType.notification &&
              msg.messageType != NIMMessageType.avChat &&
              msg.messageType != NIMMessageType.robot);
    }).toList();
    String header = _buildHeader(0, forwardMsgList.length);
    var bodyResult = await _buildBody(forwardMsgList);
    if (bodyResult.isSuccess) {
      return NIMResult.success(data: '$header\n${bodyResult.data}');
    } else {
      return NIMResult.failure(message: bodyResult.errorDetails);
    }
  }

  ///创建文件头部，里面的数据都是可以自己选择添加的
  ///占一行
  ///[version]代表功能版本
  ///[messageCount] 转发消息数量，可用于展示
  static String _buildHeader(int version, int messageCount) {
    return json.encode(<String, dynamic>{
      'version': 0,
      'terminal': 3,
      'message_count': messageCount
    });
  }

  ///把需要进行上传的数据 按照约定的“数据字段字典”转换后的json格式字符串，每条记录一行，存储在文本文件中，
  ///并从第二行开始存储(因为第一行存的是head信息)
  static Future<NIMResult<String>> _buildBody(List<NIMMessage> messages) async {
    String enter = '\n';
    if (messages.isEmpty) {
      return NIMResult.failure(message: 'messages is empty');
    }
    final stringBuilder = StringBuffer();
    for (final msg in messages) {
      //保存扩展信息
      var extension = msg.serverExtension;

      //由于消息中的fromNick 不可靠，此处需要设置消息显示的昵称
      String userAccId = msg.senderId!;
      ContactInfo? contactInfo =
          await getIt<ContactProvider>().getContact(userAccId);
      String senderNick = contactInfo?.getName(needAlias: false) ?? userAccId;
      String? senderAvatar = contactInfo?.user.avatar;
      msg.serverExtension = jsonEncode({
        mergedMessageNickKey: senderNick,
        mergedMessageAvatarKey: senderAvatar
      });

      //  转换成json
      var encodeResult =
          await await NimCore.instance.messageService.messageSerialization(msg);
      if (encodeResult.isSuccess && encodeResult.data != null) {
        stringBuilder.write('$enter${encodeResult.data}');
      }
      msg.serverExtension = extension;
    }
    var resultString = stringBuilder.toString();
    return NIMResult.success(data: resultString.substring(enter.length));
  }
}
