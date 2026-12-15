import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:common/global.dart';
import 'package:laicai_chat/src/mine/switch_account/quick_account_model.dart';

class ServiceConfig {
  ServiceConfig({
    required this.id,
    required this.remark,
    this.locale = 'en',
    this.isDefault = false,
  });

  final String id;
  final String remark;
  final String locale;
  final bool isDefault;

  ServiceConfig copyWith({
    String? id,
    String? remark,
    String? locale,
    bool? isDefault,
  }) {
    return ServiceConfig(
      id: id ?? this.id,
      remark: remark ?? this.remark,
      locale: locale ?? this.locale,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  factory ServiceConfig.fromJson(Map<String, dynamic> json) {
    final locale = json['locale'] as String? ?? json['region'] as String?;
    return ServiceConfig(
      id: json['id'] as String,
      remark: json['remark'] as String? ?? '',
      locale: locale ?? 'en',
      isDefault: json['isDefault'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'remark': remark,
      'locale': locale,
      'isDefault': isDefault,
    };
  }
}

class ServiceEntry {
  ServiceEntry({required this.service, required this.fileName});

  final ServiceConfig service;
  final String fileName;

  ServiceEntry copyWith({ServiceConfig? service, String? fileName}) {
    return ServiceEntry(
      service: service ?? this.service,
      fileName: fileName ?? this.fileName,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': service.id,
      'remark': service.remark,
      'locale': service.locale,
      'isDefault': service.isDefault,
      'fileName': fileName,
    };
  }

  static ServiceEntry? fromJson(Map<String, dynamic> json) {
    try {
      final fileName = json['fileName'] as String?;
      if (fileName == null || fileName.isEmpty) {
        return null;
      }
      final service = ServiceConfig.fromJson(json);
      return ServiceEntry(service: service, fileName: fileName);
    } catch (_) {
      return null;
    }
  }
}

class ServiceDataBundle {
  ServiceDataBundle({
    required this.service,
    required this.fileName,
    required this.accounts,
    required this.groups,
  });

  final ServiceConfig service;
  final String fileName;
  final List<QuickAccount> accounts;
  final List<QuickAccountGroup> groups;

  ServiceDataBundle copyWith({
    ServiceConfig? service,
    String? fileName,
    List<QuickAccount>? accounts,
    List<QuickAccountGroup>? groups,
  }) {
    return ServiceDataBundle(
      service: service ?? this.service,
      fileName: fileName ?? this.fileName,
      accounts: accounts ?? this.accounts,
      groups: groups ?? this.groups,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'accounts': accounts.map((e) => e.toJson()).toList(),
      'groups': groups.map((e) => e.toJson()).toList(),
    };
  }

  static ServiceDataBundle fromAccountJson(
    Map<String, dynamic> json, {
    required ServiceConfig service,
    required String fileName,
  }) {
    final accounts = (json['accounts'] as List? ?? <dynamic>[])
        .map((e) {
          if (e is Map<String, dynamic>) {
            return QuickAccount.fromJson(Map<String, dynamic>.from(e));
          }
          return null;
        })
        .whereType<QuickAccount>()
        .toList();
    final groups =
        (json['groups'] as List? ?? <dynamic>[])
            .map((e) {
              if (e is Map<String, dynamic>) {
                return QuickAccountGroup.fromJson(Map<String, dynamic>.from(e));
              }
              return null;
            })
            .whereType<QuickAccountGroup>()
            .toList()
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return ServiceDataBundle(
      service: service,
      fileName: fileName,
      accounts: accounts,
      groups: groups,
    );
  }

  static ServiceDataBundle? fromLegacyJson(
    Map<String, dynamic> json, {
    required String fileName,
  }) {
    final rawService = json['service'];
    if (rawService is! Map<String, dynamic>) {
      return null;
    }
    try {
      final service = ServiceConfig.fromJson(rawService);
      final accounts = (json['accounts'] as List? ?? <dynamic>[])
          .map((e) {
            if (e is Map<String, dynamic>) {
              return QuickAccount.fromJson(Map<String, dynamic>.from(e));
            }
            return null;
          })
          .whereType<QuickAccount>()
          .toList();
      final groups =
          (json['groups'] as List? ?? <dynamic>[])
              .map((e) {
                if (e is Map<String, dynamic>) {
                  return QuickAccountGroup.fromJson(
                    Map<String, dynamic>.from(e),
                  );
                }
                return null;
              })
              .whereType<QuickAccountGroup>()
              .toList()
            ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      return ServiceDataBundle(
        service: service,
        fileName: fileName,
        accounts: accounts,
        groups: groups,
      );
    } catch (_) {
      return null;
    }
  }
}

class ServiceRepository {
  static const String _fileExtension = '.json';
  static const String _builtInRemark = '米刻';
  static const String _builtInAppKey = '1b4542bfab4f2f384146db2364e5da1d';
  static const String _serviceListFile = 'service.json';
  static bool enableBuiltInService = true;

  static String newId() => DateTime.now().microsecondsSinceEpoch.toString();

  static Future<Directory> _serviceConfigDirectory() async {
    final dir = Directory(p.join(Directory.current.path, 'config'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  static Future<Directory> _accountsDirectory() async {
    if (Platform.isWindows) {
      final dir = Directory('C:/${Global.appName}');
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      return dir;
    }
    final supportDir = await getApplicationSupportDirectory();
    final dir = Directory(p.join(supportDir.path, 'config'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  static File _serviceListFilePath(Directory dir) {
    return File(p.join(dir.path, _serviceListFile));
  }

  static Future<bool> hasServiceConfigFile() async {
    final entries = await _loadServiceEntries();
    if (entries.isEmpty) {
      return false;
    }
    return entries.any((e) => e.service.isDefault);
  }

  static Future<File> _accountsFile(String fileName) async {
    final dir = await _accountsDirectory();
    return File(p.join(dir.path, fileName));
  }

  static void _syncGlobalLocale(
    List<ServiceEntry> entries, {
    String? preferredId,
  }) {
    if (entries.isEmpty) {
      Global.currentServerLocale = null;
      return;
    }
    ServiceEntry entry;
    if (preferredId != null) {
      entry = entries.firstWhere(
        (e) => e.service.id == preferredId,
        orElse: () => entries.first,
      );
    } else {
      entry = entries.firstWhere(
        (e) => e.service.isDefault,
        orElse: () => entries.first,
      );
    }
    Global.currentServerLocale = entry.service.locale;
  }

  static String _sanitizeName(String value, {required String fallback}) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return fallback;
    }
    final safe = trimmed.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    final collapsed = safe.replaceAll(RegExp(r'_+'), '_');
    final cleaned = collapsed.trim().isEmpty ? trimmed : collapsed.trim();
    return cleaned.isEmpty ? fallback : cleaned;
  }

  static String _sanitizeRemark(String remark) =>
      _sanitizeName(remark, fallback: 'service');

  static String _sanitizeKey(String key) => _sanitizeName(key, fallback: 'key');

  static String _fileNameFor(String remark, String id) {
    final safeRemark = _sanitizeRemark(remark);
    final safeId = _sanitizeKey(id);
    return '${safeRemark}_${safeId}$_fileExtension';
  }

  static Future<void> _writeServiceEntries(List<ServiceEntry> entries) async {
    final dir = await _serviceConfigDirectory();
    final file = _serviceListFilePath(dir);
    final payload = {'services': entries.map((e) => e.toJson()).toList()};
    await file.writeAsString(jsonEncode(payload));
  }

  static Future<void> _ensureAccountsFile(String fileName) async {
    final file = await _accountsFile(fileName);
    if (!await file.exists()) {
      await file.writeAsString(
        jsonEncode({'accounts': <dynamic>[], 'groups': <dynamic>[]}),
      );
    }
  }

  static Future<String> _renameAccountsFile(
    String oldFileName,
    String remark,
    String id,
  ) async {
    final newName = _fileNameFor(remark, id);
    if (oldFileName == newName) {
      return newName;
    }

    final dir = await _accountsDirectory();
    final oldFile = File(p.join(dir.path, oldFileName));
    final newFile = File(p.join(dir.path, newName));

    if (await newFile.exists()) {
      return newName;
    }

    if (await oldFile.exists()) {
      await oldFile.rename(newFile.path);
    }

    return newName;
  }

  static Future<void> _writeAccountsFile(ServiceDataBundle bundle) async {
    final file = await _accountsFile(bundle.fileName);
    await file.writeAsString(jsonEncode(bundle.toJson()));
  }

  static Future<void> _deleteAccountsFile(String fileName) async {
    final file = await _accountsFile(fileName);
    if (await file.exists()) {
      await file.delete();
    }
  }

  static Future<List<ServiceDataBundle>> _loadLegacyBundles() async {
    final dir = await _accountsDirectory();
    final files = dir
        .listSync()
        .whereType<File>()
        .where(
          (f) =>
              p.extension(f.path).toLowerCase() == _fileExtension &&
              p.basename(f.path) != _serviceListFile,
        )
        .toList();
    final bundles = <ServiceDataBundle>[];
    for (final file in files) {
      try {
        final raw = await file.readAsString();
        if (raw.trim().isEmpty) {
          continue;
        }
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          final bundle = ServiceDataBundle.fromLegacyJson(
            decoded,
            fileName: p.basename(file.path),
          );
          if (bundle != null) {
            bundles.add(bundle);
          }
        }
      } catch (_) {}
    }
    return bundles;
  }

  static Future<List<ServiceEntry>> _loadServiceEntries() async {
    final serviceDir = await _serviceConfigDirectory();
    final accountsDir = await _accountsDirectory();
    final serviceFile = _serviceListFilePath(serviceDir);
    final legacyServiceFile = _serviceListFilePath(accountsDir);
    var entries = <ServiceEntry>[];
    var changed = false;

    final sourceFile =
        await serviceFile.exists() &&
            serviceFile.statSync().type != FileSystemEntityType.notFound
        ? serviceFile
        : legacyServiceFile;

    if (await sourceFile.exists()) {
      try {
        final raw = await sourceFile.readAsString();
        if (raw.trim().isNotEmpty) {
          final decoded = jsonDecode(raw);
          final list = decoded is Map<String, dynamic>
              ? decoded['services']
              : decoded;
          if (list is List) {
            entries = list
                .map(
                  (e) => e is Map<String, dynamic>
                      ? ServiceEntry.fromJson(e)
                      : null,
                )
                .whereType<ServiceEntry>()
                .toList();
          }
        }
      } catch (_) {}
    }

    if (entries.isEmpty) {
      final legacyBundles = await _loadLegacyBundles();
      if (legacyBundles.isNotEmpty) {
        entries = legacyBundles
            .map(
              (bundle) => ServiceEntry(
                service: bundle.service,
                fileName: bundle.fileName,
              ),
            )
            .toList();
        changed = true;
        for (final bundle in legacyBundles) {
          await _writeAccountsFile(bundle);
        }
      }
    }

    if (enableBuiltInService) {
      final builtInId = _builtInAppKey;
      final builtInFileName = _fileNameFor(_builtInRemark, _builtInAppKey);
      final hasBuiltIn = entries.any((e) => e.service.id == builtInId);
      final shouldAddBuiltIn = entries.isEmpty && !hasBuiltIn;

      if (shouldAddBuiltIn) {
        final builtIn = ServiceEntry(
          service: ServiceConfig(
            id: builtInId,
            remark: _builtInRemark,
            isDefault: true,
            locale: Global.pushLanguage,
          ),
          fileName: builtInFileName,
        );
        entries.add(builtIn);
        changed = true;
        await _ensureAccountsFile(builtInFileName);
      }
    }

    if (entries.isNotEmpty && !entries.any((e) => e.service.isDefault)) {
      final first = entries.first;
      entries[0] = entries[0].copyWith(
        service: first.service.copyWith(isDefault: true),
      );
      changed = true;
    }

    if (changed || sourceFile.path != serviceFile.path) {
      await _writeServiceEntries(entries);
    }

    return entries;
  }

  static Future<ServiceDataBundle> _loadBundle(ServiceEntry entry) async {
    final file = await _accountsFile(entry.fileName);
    if (!await file.exists()) {
      await _ensureAccountsFile(entry.fileName);
      return ServiceDataBundle(
        service: entry.service,
        fileName: entry.fileName,
        accounts: const [],
        groups: const [],
      );
    }

    try {
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) {
        return ServiceDataBundle(
          service: entry.service,
          fileName: entry.fileName,
          accounts: const [],
          groups: const [],
        );
      }
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return ServiceDataBundle.fromAccountJson(
          decoded,
          service: entry.service,
          fileName: entry.fileName,
        );
      }
    } catch (_) {}
    return ServiceDataBundle(
      service: entry.service,
      fileName: entry.fileName,
      accounts: const [],
      groups: const [],
    );
  }

  static Future<List<ServiceDataBundle>> _loadAllBundles() async {
    final entries = await _loadServiceEntries();
    final bundles = <ServiceDataBundle>[];
    for (final entry in entries) {
      bundles.add(await _loadBundle(entry));
    }
    return bundles;
  }

  static Future<ServiceDataBundle?> loadCurrentBundle() async {
    final entries = await _loadServiceEntries();
    if (entries.isEmpty) {
      return null;
    }
    final current = entries.firstWhere(
      (element) => element.service.isDefault,
      orElse: () => entries.first,
    );
    return _loadBundle(current);
  }

  static Future<void> saveBundle(ServiceDataBundle bundle) async {
    await _writeAccountsFile(bundle);
  }

  static Future<List<ServiceConfig>> loadServices() async {
    final entries = await _loadServiceEntries();
    return entries.map((entry) => entry.service).toList();
  }

  static Future<ServiceConfig?> currentService() async {
    final bundle = await loadCurrentBundle();
    return bundle?.service;
  }

  static Future<String?> currentServiceId() async {
    final service = await currentService();
    return service?.id;
  }

  static Future<void> setCurrentService(String serviceId) async {
    final entries = await _loadServiceEntries();
    if (entries.isEmpty) {
      return;
    }
    var changed = false;
    for (var i = 0; i < entries.length; i++) {
      final entry = entries[i];
      final isDefault = entry.service.id == serviceId;
      if (entry.service.isDefault != isDefault) {
        entries[i] = entry.copyWith(
          service: entry.service.copyWith(isDefault: isDefault),
        );
        changed = true;
      }
    }
    if (changed) {
      await _writeServiceEntries(entries);
    }
    _syncGlobalLocale(entries, preferredId: serviceId);
  }

  static Future<void> upsert(
    ServiceConfig config, {
    bool setDefault = false,
  }) async {
    final entries = await _loadServiceEntries();
    final index = entries.indexWhere(
      (element) => element.service.id == config.id,
    );
    final shouldBeDefault = setDefault || config.isDefault || entries.isEmpty;

    if (index >= 0) {
      var entry = entries[index];
      var fileName = entry.fileName;
      final desiredFileName = _fileNameFor(config.remark, config.id);
      if (fileName != desiredFileName) {
        fileName = await _renameAccountsFile(
          entry.fileName,
          config.remark,
          config.id,
        );
        await _ensureAccountsFile(fileName);
      }
      entry = entry.copyWith(
        service: config.copyWith(isDefault: shouldBeDefault),
        fileName: fileName,
      );
      entries[index] = entry;
    } else {
      final fileName = _fileNameFor(config.remark, config.id);
      entries.add(
        ServiceEntry(
          service: config.copyWith(isDefault: shouldBeDefault),
          fileName: fileName,
        ),
      );
      await _ensureAccountsFile(fileName);
    }

    final currentId = shouldBeDefault
        ? config.id
        : entries
              .firstWhere(
                (element) => element.service.isDefault,
                orElse: () => entries.first,
              )
              .service
              .id;

    for (var i = 0; i < entries.length; i++) {
      final entry = entries[i];
      final isDefault = entry.service.id == currentId;
      if (entry.service.isDefault != isDefault) {
        entries[i] = entry.copyWith(
          service: entry.service.copyWith(isDefault: isDefault),
        );
      }
    }

    await _writeServiceEntries(entries);
    _syncGlobalLocale(entries, preferredId: currentId);
  }

  static Future<void> delete(String id) async {
    final entries = await _loadServiceEntries();
    final index = entries.indexWhere((element) => element.service.id == id);
    if (index == -1) {
      return;
    }
    final removed = entries.removeAt(index);
    await _deleteAccountsFile(removed.fileName);

    if (entries.isEmpty) {
      await _writeServiceEntries(entries);
      _syncGlobalLocale(entries);
      return;
    }

    final defaultId = entries.any((element) => element.service.isDefault)
        ? entries.firstWhere((element) => element.service.isDefault).service.id
        : entries.first.service.id;

    for (var i = 0; i < entries.length; i++) {
      final entry = entries[i];
      final isDefault = entry.service.id == defaultId;
      if (entry.service.isDefault != isDefault) {
        entries[i] = entry.copyWith(
          service: entry.service.copyWith(isDefault: isDefault),
        );
      }
    }

    await _writeServiceEntries(entries);
    _syncGlobalLocale(entries, preferredId: defaultId);
  }
}
