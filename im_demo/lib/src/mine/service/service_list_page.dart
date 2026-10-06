import 'dart:io';

import 'package:common/common.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:laicai_chat/l10n/S.dart';
import 'package:nim_searchkit_ui/helper/navigation_helper.dart';

import 'service_repository.dart';

class ServiceListPage extends StatefulWidget {
  const ServiceListPage({Key? key}) : super(key: key);

  @override
  State<ServiceListPage> createState() => _ServiceListPageState();
}

class _ServiceListPageState extends State<ServiceListPage> {
  List<ServiceConfig> _services = <ServiceConfig>[];
  String? _currentId;
  bool _loading = true;
  bool _fetching = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final services = await ServiceRepository.loadServices();
    String? currentId;
    if (services.isNotEmpty) {
      final current = services.firstWhere(
        (element) => element.isDefault,
        orElse: () => services.first,
      );
      currentId = current.id;
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _services = services;
      _currentId = currentId;
      _loading = false;
    });
  }

  Future<void> _select(ServiceConfig service) async {
    if (_currentId == service.id) {
      return;
    }
    await ServiceRepository.setCurrentService(service.id);
    await _load();
    await _promptRestartIfDesktop();
  }

  bool get _isDesktop => !kIsWeb && (Platform.isWindows || Platform.isMacOS);

  Future<void> _promptRestartIfDesktop() async {
    if (!_isDesktop) {
      return;
    }
    final s = S.of(context);
    final confirmed = await showCupertinoDialog<bool>(
          context: context,
          builder: (context) {
            return CupertinoAlertDialog(
              title: Text(s.serviceRestartTitle),
              content: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(s.serviceRestartContent),
              ),
              actions: [
                CupertinoDialogAction(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(s.serviceRestartLater),
                ),
                CupertinoDialogAction(
                  isDefaultAction: true,
                  onPressed: () => Navigator.of(context).pop(true),
                  child: Text(s.serviceRestartNow),
                ),
              ],
            );
          },
        ) ??
        false;

    if (!confirmed) {
      return;
    }

    await _restartAppProcess();
  }

  Future<void> _restartAppProcess() async {
    try {
      await Process.start(
        Platform.resolvedExecutable,
        Platform.executableArguments,
        workingDirectory: Directory.current.path,
        mode: ProcessStartMode.detached,
      );
    } catch (_) {
      // Best-effort restart; ignore failures and still exit.
    }
    exit(0);
  }

  Future<void> _openEdit({ServiceConfig? service}) async {
    final previousCurrentId = _currentId;
    final changed = await NavigationHelper.pushPage<bool>(
      context,
      (context) => ServiceEditPage(service: service),
    );
    if (changed == true) {
      await _load();
      final currentChanged =
          _currentId != null && previousCurrentId != _currentId;
      if (currentChanged) {
        await _promptRestartIfDesktop();
      }
    }
  }

  Widget _buildBody() {
    final s = S.of(context);
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_services.isEmpty) {
      return Center(child: Text(s.serviceListEmpty));
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      itemCount: _services.length,
      itemBuilder: (context, index) {
        final item = _services[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: InkWell(
            onTap: () => _select(item),
            child: Container(
              height: 108,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE6E8EC), width: 0.8),
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 30,
                            child: Row(
                              children: [
                                Text(
                                  s.serviceRemarkValue(
                                    item.remark.isEmpty
                                        ? s.serviceUnnamed
                                        : item.remark,
                                  ),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    color: Color(0xFF111111),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (item.isDefault)
                                  _buildTag(s.serviceCurrentTag),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            s.serviceIdLabel(item.id),
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF8D8D8D),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            "${s.servicePushLanguage}: ${Global.pushLanguage}",
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF8D8D8D),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // GestureDetector(
                    //   onTap: () => _openEdit(service: item),
                    //   child: Container(
                    //     width: 80,
                    //     height: 60,
                    //     color: Colors.transparent,
                    //     alignment: Alignment.centerRight,
                    //     child: const Icon(
                    //       Icons.edit,
                    //       color: Color(0xFF8D8D8D),
                    //       size: 16,
                    //     ),
                    //   ),
                    // ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTag(String text) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEAD6),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: const TextStyle(color: Color(0xFFEB6A45), fontSize: 12),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        title: Text(s.serviceListTitle),
        actions: [
          // IconButton(
          //   icon: const Icon(Icons.add),
          //   onPressed: () => _openEdit(),
          // ),
        ],
      ),
      body: _buildBody(),
    );
  }
}

class ServiceEditPage extends StatefulWidget {
  const ServiceEditPage({Key? key, this.service}) : super(key: key);

  final ServiceConfig? service;

  @override
  State<ServiceEditPage> createState() => _ServiceEditPageState();
}

class _ServiceEditPageState extends State<ServiceEditPage> {
  late final TextEditingController _remarkController;
  late final TextEditingController _serviceIdController;
  String _locale = 'en';
  bool _setDefault = false;

  static const List<String> _localeOptions = <String>['zh', 'en', 'vi'];

  @override
  void initState() {
    super.initState();
    _remarkController =
        TextEditingController(text: widget.service?.remark ?? '');

    _serviceIdController = TextEditingController();
    if (widget.service != null) {
      _serviceIdController.text = widget.service!.id;
    }
    _locale = widget.service?.locale ?? 'en';
    _setDefault = widget.service?.isDefault ?? false;
  }

  @override
  void dispose() {
    _remarkController.dispose();
    _serviceIdController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final s = S.of(context);
    final remark = _remarkController.text.trim();
    final serviceId = _serviceIdController.text.trim();
    final locale = _locale.trim().isEmpty ? 'en' : _locale;

    if (remark.isEmpty) {
      ChatToast.toast(s.serviceToastRemarkRequired);
      return;
    }
    if (serviceId.isEmpty) {
      ChatToast.toast(s.serviceToastIdRequired);
      return;
    }

    final model = ServiceConfig(
      id: serviceId,
      remark: remark,
      locale: locale,
      isDefault: _setDefault,
    );

    await ServiceRepository.upsert(model, setDefault: _setDefault);
    if (_setDefault || widget.service?.isDefault == true) {
      Global.currentServerLocale = locale;
    }
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop(true);
  }

  Future<void> _delete() async {
    if (widget.service == null) {
      return;
    }
    final s = S.of(context);
    final bool confirmed = await showCupertinoDialog<bool>(
          context: context,
          builder: (context) {
            return CupertinoAlertDialog(
              title: Text(s.serviceDelete),
              content: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(s.serviceDeleteConfirm),
              ),
              actions: [
                CupertinoDialogAction(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(s.contactCancel),
                ),
                CupertinoDialogAction(
                  isDestructiveAction: true,
                  onPressed: () => Navigator.of(context).pop(true),
                  child: Text(s.serviceDelete),
                ),
              ],
            );
          },
        ) ??
        false;
    if (!confirmed) {
      return;
    }
    await ServiceRepository.delete(widget.service!.id);
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop(true);
  }

  Widget _buildInput({
    required String label,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 14, color: Color(0xFF666666))),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFF337EFF)),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final bool editing = widget.service != null;
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        title: Text(s.serviceEditTitle),
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildFieldRow(
              label: s.serviceRemarkLabel,
              controller: _remarkController,
              hint: s.serviceRemarkHint,
            ),
            const SizedBox(height: 12),
            _buildFieldRow(
              label: s.serviceServiceIdLabel,
              controller: _serviceIdController,
              hint: s.serviceServiceIdHint,
              keyboardType: TextInputType.text,
            ),
            const SizedBox(height: 12),
            _buildLocaleSelector(),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.serviceSetDefault,
                        style: const TextStyle(
                            fontSize: 15, color: Color(0xFF222222)),
                      ),
                    ),
                    CupertinoSwitch(
                      value: _setDefault,
                      activeColor: const Color(0xFF1D6CF0),
                      onChanged: (value) => setState(() => _setDefault = value),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 48,
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1D6CF0),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: _save,
                child: Text(
                  s.serviceSave,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600),
                ),
              ),
            ),
            if (editing) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 48,
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE6605C),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: _delete,
                  child: Text(
                    s.serviceDelete,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFieldRow({
    required String label,
    required TextEditingController controller,
    String? hint,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 15,
                color: Color(0xFF222222),
              ),
            ),
          ),
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: keyboardType,
              decoration: InputDecoration(
                hintText: hint,
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocaleSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(
              S.of(context).serverLocale,
              style: TextStyle(
                fontSize: 15,
                color: Color(0xFF222222),
              ),
            ),
          ),
          const Spacer(),
          Align(
            alignment: Alignment.centerLeft,
            child: PopupMenuButton<String>(
              initialValue: _locale,
              onSelected: (value) => setState(() => _locale = value),
              itemBuilder: (context) => _localeOptions
                  .map(
                    (value) => PopupMenuItem<String>(
                      value: value,
                      child: Text(value.toLowerCase()),
                    ),
                  )
                  .toList(),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE0E0E0)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _locale.toLowerCase(),
                      style: const TextStyle(
                        fontSize: 15,
                        color: Color(0xFF222222),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.arrow_drop_down,
                      color: Color(0xFF8D8D8D),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
