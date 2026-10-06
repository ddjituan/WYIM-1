import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:netease_common_ui/utils/connectivity_checker.dart';
import 'package:netease_common_ui/widgets/transparent_scaffold.dart';
import 'package:netease_common_ui/widgets/update_text_info_page.dart';
import 'package:nim_chatkit/model/team_models.dart';
import 'package:nim_chatkit/repo/team_repo.dart';
import 'package:nim_core_v2/nim_core.dart';
import 'package:laicai_chat/l10n/S.dart' as AppStrings;
import 'package:nim_teamkit_ui/l10n/S.dart';
import 'package:nim_teamkit_ui/utils/team_extension_utils.dart';
import 'package:nim_chatkit_ui/helper/navigation_helper.dart';

class TeamAnnouncementPage extends StatefulWidget {
  const TeamAnnouncementPage({
    Key? key,
    required this.teamWithMember,
    required this.canEdit,
    this.onAnnouncementChanged,
  }) : super(key: key);

  final TeamWithMember teamWithMember;
  final bool canEdit;
  final VoidCallback? onAnnouncementChanged;

  @override
  State<TeamAnnouncementPage> createState() => _TeamAnnouncementPageState();
}

class _TeamAnnouncementPageState extends State<TeamAnnouncementPage> {
  late String _announcement;
  bool _saving = false;

  NIMTeam get _team => widget.teamWithMember.team;

  @override
  void initState() {
    super.initState();
    _announcement = _team.announcement ?? '';
  }

  Future<String?> _latestTeamExtension() async {
    final latestTeam = await TeamRepo.getTeamInfo(_team.teamId, _team.teamType);
    return latestTeam?.serverExtension ?? _team.serverExtension;
  }

  Future<bool> _updateAnnouncement(String value) async {
    final appStrings = AppStrings.S.of(context);
    if (_saving) {
      return false;
    }
    if (!(await haveConnectivity())) {
      return false;
    }
    final trimmed = value.trim();
    setState(() {
      _saving = true;
    });
    final params = NIMUpdateTeamInfoParams()..announcement = trimmed;
    final result = await NimCore.instance.teamService.updateTeamInfo(
        _team.teamId, _team.teamType, params, NIMAntispamConfig());
    if (!result.isSuccess) {
      setState(() {
        _saving = false;
      });
      ChatToast.toast(appStrings.teamAnnouncementUpdateFailed);
      return false;
    }
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final latestExtension = await _latestTeamExtension();
    final updatedExtension = writeTeamExtensionValue(
      latestExtension,
      kTeamExtensionAnnounceTimestamp,
      timestamp,
    );
    await TeamRepo.updateTeamExtension(
      _team.teamId,
      _team.teamType,
      updatedExtension,
    );
    if (mounted) {
      setState(() {
        _saving = false;
        _announcement = trimmed;
      });
    }
    ChatToast.toast(appStrings.teamAnnouncementUpdated);
    widget.onAnnouncementChanged?.call();
    return true;
  }

  Future<void> _openEditor() async {
    if (!widget.canEdit) {
      return;
    }
    final appStrings = AppStrings.S.of(context);
    await NavigationHelper.pushPage<bool>(
      context,
      (_) => UpdateTextInfoPage(
        title: appStrings.teamAnnouncementTitle,
        content: _announcement,
        maxLength: 500,
        maxLines: 6,
        privilege: widget.canEdit,
        onSave: _updateAnnouncement,
        leading: Text(
          S.of(context).teamCancel,
          style: const TextStyle(fontSize: 16, color: Color(0xFF666666)),
        ),
        sureStr: S.of(context).teamSave,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appStrings = AppStrings.S.of(context);
    final minCardHeight = MediaQuery.of(context).size.height * 0.5;
    return TransparentScaffold(
      title: appStrings.teamAnnouncementTitle,
      actions: widget.canEdit
          ? [
              TextButton(
                onPressed: _openEditor,
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).primaryColor,
                  textStyle: const TextStyle(fontSize: 16),
                ),
                child: Text(appStrings.teamAnnouncementEdit),
              )
            ]
          : null,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: Container(
            width: double.infinity,
            constraints: BoxConstraints(minHeight: minCardHeight),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x08000000),
                  blurRadius: 12,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: _announcement.isNotEmpty
                ? Text(
                    _announcement,
                    style: const TextStyle(
                      fontSize: 16,
                      color: Color(0xFF111827),
                      height: 1.5,
                    ),
                  )
                : Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        appStrings.teamAnnouncementEmpty,
                        style: const TextStyle(
                          fontSize: 16,
                          color: Color(0xFF9CA3AF),
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
