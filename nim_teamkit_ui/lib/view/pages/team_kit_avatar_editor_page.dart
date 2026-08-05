import 'package:common/common.dart';
// Copyright (c) 2022 NetEase, Inc. All rights reserved.
// Use of this source code is governed by a MIT license that can be
// found in the LICENSE file.

import 'dart:io';

import 'package:common/utils/toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

import 'package:common/avatar.dart';
import 'package:netease_common_ui/ui/background.dart';
import 'package:netease_common_ui/ui/photo.dart';
import 'package:netease_common_ui/utils/connectivity_checker.dart';
import 'package:netease_common_ui/widgets/transparent_scaffold.dart';
import 'package:nim_chatkit/services/message/nim_chat_cache.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:nim_chatkit/model/team_default_icon.dart';
import 'package:nim_chatkit/repo/team_repo.dart';
import 'package:file_picker/file_picker.dart';
import 'package:nim_teamkit_ui/helper/navigation_helper.dart';
import 'package:nim_teamkit_ui/view/pages/avatar_crop_page.dart';

import '../../l10n/S.dart';
import '../../team_kit_client.dart';

class TeamKitAvatarEditorPage extends StatefulWidget {
  final NIMTeam team;

  final String? avatar;

  const TeamKitAvatarEditorPage({Key? key, required this.team, this.avatar})
      : super(key: key);

  @override
  State<StatefulWidget> createState() => TeamKitAvatarEditorState();
}

class TeamKitAvatarEditorState extends State<TeamKitAvatarEditorPage> {
  String? photoAvatar;
  String? _localAvatarPath;
  bool _avatarUploading = false;
  bool _desktopAvatarPickerLocked = false;

  Future<void> _setDefaultIcon(int index) async {
    if (!(await haveConnectivity())) {
      return;
    }

    setState(() {
      photoAvatar = TeamDefaultIcons.getIconByIndex(index);
      _localAvatarPath = null;
      _avatarUploading = false;
    });
  }

  Future<String?> _pickAvatarPath() async {
    if (Platform.isWindows || Platform.isMacOS) {
      if (_desktopAvatarPickerLocked) {
        return null;
      }
      _desktopAvatarPickerLocked = true;
      try {
        final result = await FilePicker.platform.pickFiles(
          allowMultiple: false,
          type: FileType.image,
        );
        if (result == null || result.files.isEmpty) {
          return null;
        }
        final path = result.files.single.path;
        if (path == null || path.isEmpty) {
          return null;
        }
        return path;
      } catch (_) {
        ChatToast.toast(S.of(context).teamAvatarUploadFailed);
        return null;
      } finally {
        _desktopAvatarPickerLocked = false;
      }
    }
    return await showPhotoSelector(context);
  }

  Future<void> _selectPic() async {
    final path = await _pickAvatarPath();
    if (path == null || path.isEmpty) {
      return;
    }
    final editedPath = await NavigationHelper.pushPage<String?>(
      context,
      (ctx) => AvatarCropPage(imagePath: path),
    );
    if (editedPath == null || editedPath.isEmpty) {
      return;
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _localAvatarPath = editedPath;
      _avatarUploading = true;
    });

    try {
      final params = NIMUploadFileParams(filePath: editedPath);
      final uploadTask =
          await NimCore.instance.storageService.createUploadFileTask(params);
      if (uploadTask.data == null) {
        ChatToast.toast(S.of(context).teamAvatarUploadFailed);
        return;
      }

      final result =
          await NimCore.instance.storageService.uploadFile(uploadTask.data!);
      if (result.data == null || result.data!.isEmpty) {
        ChatToast.toast(S.of(context).teamAvatarUploadFailed);
        return;
      }

      if (!mounted) {
        return;
      }
      setState(() {
        photoAvatar = result.data;
      });
    } catch (e) {
      ChatToast.toast(S.of(context).teamAvatarUploadFailed);
    } finally {
      if (!mounted) {
        return;
      }
      setState(() {
        _avatarUploading = false;
        _localAvatarPath = null;
      });
    }
  }

  Widget _buildAvatar() {
    if (_localAvatarPath != null && _localAvatarPath!.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(40),
        child: Image.file(
          File(_localAvatarPath!),
          width: 80,
          height: 80,
          fit: BoxFit.cover,
        ),
      );
    }
    return CustomAvatar(
      width: 80,
      height: 80,
      avatar: photoAvatar ?? (widget.avatar ?? widget.team.avatar),
      name: widget.team.name,
    );
  }

  @override
  Widget build(BuildContext context) {
    return TransparentScaffold(
      leading: IconButton(
        onPressed: () {
          Navigator.pop(context);
        },
        icon: Text(S.of(context).teamCancel,
            style: const TextStyle(fontSize: 16, color: Color(0xFF666666)),
            maxLines: 1),
      ),
      leadingWidth: 80,
      title: S.of(context).teamUpdateIcon,
      centerTitle: true,
      actions: [
        TextButton(
            onPressed: () async {
              if (_avatarUploading) {
                ChatToast.toast(S.of(context).teamAvatarUploading);
                return;
              }
              if (!(await haveConnectivity())) {
                return;
              }
              if (photoAvatar != null) {
                TeamRepo.updateTeamIcon(
                        widget.team.teamId, widget.team.teamType, photoAvatar!)
                    .then((value) {
                  if (!value) {
                    if (!NIMChatCache.instance.hasPrivilegeToModify()) {
                      ChatToast.toast(S.of(context).teamPermissionDeny);
                    } else {
                      ChatToast.toast(S.of(context).teamSettingFailed);
                    }
                    Navigator.pop(context);
                  } else {
                    Navigator.pop(context, photoAvatar!);
                  }
                });
              }
            },
            child: Text(S.of(context).teamSave,
                style: const TextStyle(fontSize: 16, color: Color(0xFF337EFF))))
      ],
      body: Column(
        children: [
          CardBackground(
            margin:
                const EdgeInsets.only(left: 20, right: 20, top: 20, bottom: 12),
            child: Container(
                padding: const EdgeInsets.only(top: 28, bottom: 20),
                alignment: Alignment.center,
                child: SizedBox(
                  width: 80,
                  height: 80,
                  child: GestureDetector(
                    onTap: () => _selectPic(),
                    child: Stack(
                      alignment: Alignment.bottomCenter,
                      children: [
                        _buildAvatar(),
                        if (_avatarUploading)
                          Positioned.fill(
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.black45,
                                borderRadius: BorderRadius.circular(40),
                              ),
                              child: const Center(
                                child: SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        Align(
                          alignment: Alignment.bottomRight,
                          child: CommonSvgPicture.asset(
                            'images/ic_camera.svg',
                            package: kPackage,
                          ),
                        )
                      ],
                    ),
                  ),
                )),
          ),
          CardBackground(
            margin: const EdgeInsets.only(left: 20, right: 20),
            child: Container(
                padding: const EdgeInsets.only(top: 15, left: 16, right: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      S.of(context).teamDefaultIcon,
                      style: const TextStyle(
                          fontSize: 16, color: Color(0xFF333333)),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          InkWell(
                            onTap: () {
                              _setDefaultIcon(0);
                            },
                            child: CommonImage.asset(
                              'images/ic_team_0.png',
                              package: kPackage,
                              width: 48,
                              height: 48,
                            ),
                          ),
                          InkWell(
                            onTap: () {
                              _setDefaultIcon(1);
                            },
                            child: CommonImage.asset(
                              'images/ic_team_1.png',
                              package: kPackage,
                              width: 48,
                              height: 48,
                            ),
                          ),
                          InkWell(
                            onTap: () {
                              _setDefaultIcon(2);
                            },
                            child: CommonImage.asset(
                              'images/ic_team_2.png',
                              package: kPackage,
                              width: 48,
                              height: 48,
                            ),
                          ),
                          InkWell(
                            onTap: () {
                              _setDefaultIcon(3);
                            },
                            child: CommonImage.asset(
                              'images/ic_team_3.png',
                              package: kPackage,
                              width: 48,
                              height: 48,
                            ),
                          ),
                          InkWell(
                            onTap: () {
                              _setDefaultIcon(4);
                            },
                            child: CommonImage.asset(
                              'images/ic_team_4.png',
                              package: kPackage,
                              width: 48,
                              height: 48,
                            ),
                          ),
                        ],
                      ),
                    )
                  ],
                )),
          ),
        ],
      ),
    );
  }
}
