import 'package:common/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:laicai_chat/l10n/S.dart';
import 'package:netease_common_ui/ui/background.dart';
import 'package:netease_common_ui/widgets/common_list_tile.dart';
import 'package:netease_common_ui/widgets/transparent_scaffold.dart';
import 'package:nim_chatkit/repo/conversation_repo.dart';
import 'package:nim_chatkit_ui/services/media_settings_service.dart';
import 'package:nim_core_v2/nim_core.dart';

import 'data_and_storage_settings.dart';

enum _CleanHistoryType { user, group, all }

extension _CleanHistoryTypeX on _CleanHistoryType {
  String title(BuildContext context) {
    final s = S.of(context);
    switch (this) {
      case _CleanHistoryType.user:
        return s.dataStorageClearPersonalHistory;
      case _CleanHistoryType.group:
        return s.dataStorageClearGroupHistory;
      case _CleanHistoryType.all:
        return s.dataStorageClearAllHistory;
    }
  }

  String confirmTips(BuildContext context) {
    final s = S.of(context);
    switch (this) {
      case _CleanHistoryType.user:
        return s.dataStorageConfirmClearPersonal;
      case _CleanHistoryType.group:
        return s.dataStorageConfirmClearGroup;
      case _CleanHistoryType.all:
        return s.dataStorageConfirmClearAll;
    }
  }

  String successToast(BuildContext context) {
    final s = S.of(context);
    switch (this) {
      case _CleanHistoryType.user:
        return s.dataStoragePersonalSuccess;
      case _CleanHistoryType.group:
        return s.dataStorageGroupSuccess;
      case _CleanHistoryType.all:
        return s.dataStorageAllSuccess;
    }
  }

  bool get cleanUser => this != _CleanHistoryType.group;
  bool get cleanGroup => this != _CleanHistoryType.user;
}

class DataAndStoragePage extends StatefulWidget {
  const DataAndStoragePage({Key? key}) : super(key: key);

  @override
  State<DataAndStoragePage> createState() => _DataAndStoragePageState();
}

class _DataAndStoragePageState extends State<DataAndStoragePage> {
  DataAndStorageConfig _config = const DataAndStorageConfig();
  bool _loading = true;
  bool _cleaningCache = false;
  bool _cleaningHistory = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final config = await DataAndStorageSettingsStore.load();
    if (!mounted) {
      return;
    }
    setState(() {
      _config = config;
      _loading = false;
    });
    _applyMediaSettings(config);
  }

  Future<void> _persist(DataAndStorageConfig config) async {
    setState(() {
      _config = config;
    });
    _applyMediaSettings(config);
    await DataAndStorageSettingsStore.save(config);
  }

  void _applyMediaSettings(DataAndStorageConfig config) {
    MediaSettingsService.instance.update(MediaSettings(
      autoDownload: config.autoDownload,
      autoPrecache: config.autoPrecache,
      autoPlayGif: config.autoPlayGif,
      autoPlayVideo: config.autoPlayVideo,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return TransparentScaffold(
      title: s.dataStorageTitle,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    CardBackground(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Column(
                            children: ListTile.divideTiles(
                              context: context,
                              tiles: [
                                CommonListTile(
                                  title: s.dataStorageAutoDownloadMedia,
                                  trailingType: TrailingType.onOff,
                                  switchValue: _config.autoDownload,
                                  onSwitchChanged: (value) {
                                    _persist(
                                      _config.copyWith(autoDownload: value),
                                    );
                                  },
                                ),
                                CommonListTile(
                                  title: s.dataStoragePreloadMedia,
                                  trailingType: TrailingType.onOff,
                                  switchValue: _config.autoPrecache,
                                  onSwitchChanged: (value) {
                                    _persist(
                                      _config.copyWith(autoPrecache: value),
                                    );
                                  },
                                ),
                              ],
                            ).toList(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    CardBackground(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildSectionTitle(s.dataStoragePowerSavingSection),
                          Column(
                            children: ListTile.divideTiles(
                              context: context,
                              tiles: [
                                CommonListTile(
                                  title: s.dataStorageAutoPlayGif,
                                  trailingType: TrailingType.onOff,
                                  switchValue: _config.autoPlayGif,
                                  onSwitchChanged: (value) {
                                    _persist(
                                      _config.copyWith(autoPlayGif: value),
                                    );
                                  },
                                ),
                                CommonListTile(
                                  title: s.dataStorageAutoPlayVideo,
                                  trailingType: TrailingType.onOff,
                                  switchValue: _config.autoPlayVideo,
                                  onSwitchChanged: (value) {
                                    _persist(
                                      _config.copyWith(autoPlayVideo: value),
                                    );
                                  },
                                ),
                              ],
                            ).toList(),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    CardBackground(
                      child: _DangerListTile(
                        title: s.dataStorageClearCacheTitle,
                        onTap: _cleaningCache ? null : _confirmCleanCache,
                      ),
                    ),
                    const SizedBox(height: 12),
                    CardBackground(
                      child: Column(
                        children: ListTile.divideTiles(
                          context: context,
                          tiles: _CleanHistoryType.values.map((type) {
                            return _DangerListTile(
                              title: type.title(context),
                              onTap: _cleaningHistory
                                  ? null
                                  : () => _confirmCleanHistory(type),
                            );
                          }),
                        ).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: Text(
        title,
        style: const TextStyle(fontSize: 12, color: Color(0xff999999)),
      ),
    );
  }

  Future<void> _confirmCleanCache() async {
    final s = S.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(s.dataStorageClearCacheTitle),
          content: Text(s.dataStorageClearCacheConfirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(s.commonCancel),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(s.commonConfirm),
            ),
          ],
        );
      },
    );
    if (confirmed == true) {
      await _cleanCache();
    }
  }

  Future<void> _cleanCache() async {
    if (_cleaningCache) {
      return;
    }
    final s = S.of(context);
    _cleaningCache = true;
    final progress = ValueNotifier<int>(0);
    const total = 2;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return PopScope(
          canPop: false,
          child: Material(
            color: Colors.transparent,
            child: Center(
              child: Container(
                width: 120,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ValueListenableBuilder<int>(
                  valueListenable: progress,
                  builder: (_, value, __) {
                    final ratio = value / total;
                    final display = (ratio * 100).clamp(0, 100).toInt();
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$display%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        CircularProgressIndicator(
                          value: ratio,
                          backgroundColor: Colors.white24,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );

    try {
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
      progress.value = 1;
      await DefaultCacheManager().emptyCache();
      progress.value = total;
      ChatToast.toast(s.dataStorageCacheClearedToast);
    } catch (_) {
      ChatToast.toast(s.dataStorageCacheFailedToast);
    } finally {
      if (mounted) {
        final navigator = Navigator.of(context, rootNavigator: true);
        if (navigator.canPop()) {
          navigator.pop();
        }
      }
      progress.dispose();
      _cleaningCache = false;
    }
  }

  Future<void> _confirmCleanHistory(_CleanHistoryType type) async {
    final s = S.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(type.title(context)),
          content: Text(type.confirmTips(context)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(s.commonCancel),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(s.commonConfirm),
            ),
          ],
        );
      },
    );
    if (confirmed == true) {
      await _cleanHistory(type);
    }
  }

  Future<void> _cleanHistory(_CleanHistoryType type) async {
    if (_cleaningHistory) {
      return;
    }
    final s = S.of(context);
    _cleaningHistory = true;
    final progress = ValueNotifier<int>(0);
    final totalNotifier = ValueNotifier<int>(0);

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return PopScope(
          canPop: false,
          child: Material(
            color: Colors.transparent,
            child: Center(
              child: Container(
                width: 120,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ValueListenableBuilder<int>(
                  valueListenable: progress,
                  builder: (_, done, __) {
                    return ValueListenableBuilder<int>(
                      valueListenable: totalNotifier,
                      builder: (_, total, __) {
                        final ratio = total == 0 ? 0.0 : done / total;
                        final display = total == 0 ? 0 : (ratio * 100).toInt();
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$display%',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 12),
                            CircularProgressIndicator(
                              value: total == 0 ? null : ratio,
                              backgroundColor: Colors.white24,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );

    bool hasFailure = false;

    try {
      final tasks = await _buildHistoryTasks(type);
      if (tasks.isEmpty) {
        ChatToast.toast(s.dataStorageNoConversationToast);
        return;
      }
      totalNotifier.value = tasks.length;
      for (final task in tasks) {
        try {
          await task();
        } catch (_) {
          hasFailure = true;
        }
        progress.value += 1;
      }
      ChatToast.toast(hasFailure
          ? s.dataStoragePartialFailureToast
          : type.successToast(context));
    } finally {
      if (mounted) {
        final navigator = Navigator.of(context, rootNavigator: true);
        if (navigator.canPop()) {
          navigator.pop();
        }
      }
      progress.dispose();
      totalNotifier.dispose();
      _cleaningHistory = false;
    }
  }

  Future<List<Future<void> Function()>> _buildHistoryTasks(
      _CleanHistoryType type) async {
    final tasks = <Future<void> Function()>[];
    int offset = 0;
    const pageSize = 100;
    bool finished = false;
    while (!finished) {
      final result =
          await ConversationRepo.getConversationList(offset, pageSize);
      if (result == null) {
        break;
      }
      final List<NIMConversation>? page = result.conversationList;
      if (page != null && page.isNotEmpty) {
        for (final conversation in page) {
          final conversationId = conversation.conversationId;
          if (conversationId.isEmpty) {
            continue;
          }
          final isP2P = conversation.type == NIMConversationType.p2p;
          final isGroup = conversation.type == NIMConversationType.team ||
              conversation.type == NIMConversationType.superTeam;
          final allow =
              (type.cleanUser && isP2P) || (type.cleanGroup && isGroup);
          if (!allow) {
            continue;
          }
          tasks.add(() async {
            final option = NIMClearHistoryMessageOption(
                conversationId: conversationId,
                clearMode: NIMClearHistoryMode.V2NIM_CLEAR_HISTORY_MODE_LOCAL);
            try {
              await NimCore.instance.messageService
                  .clearHistoryMessage(option: option);
            } catch (error) {
              throw error;
            }
          });
          tasks.add(() async {
            ConversationRepo.deleteConversation(conversationId, true);
          });
        }
      }
      finished = result.finished == true;
      offset = result.offset;
      if (page == null || page.isEmpty) {
        break;
      }
    }
    return tasks;
  }
}

class _DangerListTile extends StatelessWidget {
  const _DangerListTile({required this.title, required this.onTap});

  final String title;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(
        title,
        style: const TextStyle(color: Color(0xffe6605c), fontSize: 16),
      ),
      trailing: const Icon(Icons.keyboard_arrow_right_outlined),
      onTap: onTap,
    );
  }
}
