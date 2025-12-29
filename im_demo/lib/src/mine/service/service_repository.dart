import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;

import 'package:common/string_offset.dart';

import 'package:im_demo/src/mine/switch_account/quick_account_model.dart';

class ServiceConfig {
  ServiceConfig({
    required this.id,
    required this.remark,
    this.isDefault = false,
  });

  final String id;
  final String remark;
  final bool isDefault;

  ServiceConfig copyWith({
    String? id,
    String? remark,
    bool? isDefault,
  }) {
    return ServiceConfig(
      id: id ?? this.id,
      remark: remark ?? this.remark,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  factory ServiceConfig.fromJson(Map<String, dynamic> json) {
    String _decodeSafe(String value) {
      try {
        return StringOffset.decode(value);
      } catch (_) {
        return value;
      }
    }

    return ServiceConfig(
      id: json['id'] as String,
      remark: json['remark'] as String? ?? '',
      isDefault: json['isDefault'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'remark': remark,
      'isDefault': isDefault,
    };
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
      'service': service.toJson(),
      'accounts': accounts.map((e) => e.toJson()).toList(),
      'groups': groups.map((e) => e.toJson()).toList(),
    };
  }

  static ServiceDataBundle? fromJson(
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
      final groups = (json['groups'] as List? ?? <dynamic>[])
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
  static const int _randomSuffixLength = 5;
  static const String _fileExtension = '.json';
  static const String _alphabet =
      'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
  static final Random _random = Random();
  static const String _builtInRemark = '来财';
  static const String _builtInAppKey = '283771062d958a957bd3d229c56a584c';
  static const String _builtInFileSuffix = '_default';

  static String newId() => DateTime.now().microsecondsSinceEpoch.toString();

  static Future<Directory> _configDirectory() async {
    final dir = Directory(p.join(Directory.current.path, 'config'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  static String _sanitizeRemark(String remark) {
    final trimmed = remark.trim();
    if (trimmed.isEmpty) {
      return 'service';
    }
    final safe = trimmed.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    final collapsed = safe.replaceAll(RegExp(r'_+'), '_');
    final cleaned = collapsed.trim().isEmpty ? trimmed : collapsed.trim();
    return cleaned.isEmpty ? 'service' : cleaned;
  }

  static String _randomSuffix() {
    final buffer = StringBuffer();
    for (var i = 0; i < _randomSuffixLength; i++) {
      buffer.write(_alphabet[_random.nextInt(_alphabet.length)]);
    }
    return buffer.toString();
  }

  static Future<String> _uniqueFileName(String remark) async {
    final dir = await _configDirectory();
    final sanitized = _sanitizeRemark(remark);
    while (true) {
      final candidate = '${sanitized}_${_randomSuffix()}$_fileExtension';
      final path = p.join(dir.path, candidate);
      if (!File(path).existsSync()) {
        return candidate;
      }
    }
  }

  static Future<String> _renameBundleFile(
    String oldFileName,
    String remark,
  ) async {
    final dir = await _configDirectory();
    final oldFile = File(p.join(dir.path, oldFileName));
    final newName = await _uniqueFileName(remark);
    final newFile = File(p.join(dir.path, newName));
    if (await oldFile.exists()) {
      await oldFile.rename(newFile.path);
    }
    return newName;
  }

  static Future<void> _writeBundle(ServiceDataBundle bundle) async {
    final dir = await _configDirectory();
    final file = File(p.join(dir.path, bundle.fileName));
    await file.writeAsString(jsonEncode(bundle.toJson()));
  }

  static Future<void> _deleteBundleFile(String fileName) async {
    final dir = await _configDirectory();
    final file = File(p.join(dir.path, fileName));
    if (await file.exists()) {
      await file.delete();
    }
  }

  static Future<void> _ensureBuiltInService(
    List<ServiceDataBundle> bundles,
  ) async {
    final builtInFileName =
        '${_sanitizeRemark(_builtInRemark)}$_builtInFileSuffix$_fileExtension';
    final builtInId = StringOffset.encode(_builtInAppKey);
    final dir = await _configDirectory();
    final builtInFile = File(p.join(dir.path, builtInFileName));

    final existsInBundles = bundles.any((b) => b.service.id == builtInId);
    if (existsInBundles && await builtInFile.exists()) {
      return;
    }

    final shouldBeDefault = bundles.isEmpty;
    final fileName = builtInFileName;
    final builtIn = ServiceDataBundle(
      service: ServiceConfig(
        id: builtInId,
        remark: _builtInRemark,
        isDefault: shouldBeDefault,
      ),
      fileName: fileName,
      accounts: const [],
      groups: const [],
    );
    bundles.add(builtIn);

    if (shouldBeDefault) {
      for (var i = 0; i < bundles.length; i++) {
        final bundle = bundles[i];
        final isDefault = bundle.service.id == builtInId;
        if (bundle.service.isDefault != isDefault) {
          bundles[i] = bundle.copyWith(
            service: bundle.service.copyWith(isDefault: isDefault),
          );
        }
      }
    }

    await _writeBundle(builtIn);
  }

  static Future<List<ServiceDataBundle>> _loadAllBundles() async {
    final dir = await _configDirectory();
    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) => p.extension(f.path).toLowerCase() == _fileExtension)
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
          final bundle = ServiceDataBundle.fromJson(
            decoded,
            fileName: p.basename(file.path),
          );
          if (bundle != null) {
            bundles.add(bundle);
          }
        }
      } catch (_) {}
    }

    if (bundles.isEmpty) {
      await _ensureBuiltInService(bundles);
      return bundles;
    }

    final hasDefault = bundles.any((element) => element.service.isDefault);
    if (!hasDefault) {
      final first = bundles.first;
      bundles[0] = first.copyWith(
        service: first.service.copyWith(isDefault: true),
      );
      await _writeBundle(bundles[0]);
    }

    return bundles;
  }

  static Future<ServiceDataBundle?> loadCurrentBundle() async {
    final bundles = await _loadAllBundles();
    if (bundles.isEmpty) {
      return null;
    }
    return bundles.firstWhere(
      (element) => element.service.isDefault,
      orElse: () => bundles.first,
    );
  }

  static Future<void> saveBundle(ServiceDataBundle bundle) async {
    await _writeBundle(bundle);
  }

  static Future<List<ServiceConfig>> loadServices() async {
    final bundles = await _loadAllBundles();
    return bundles.map((bundle) => bundle.service).toList();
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
    final bundles = await _loadAllBundles();
    if (bundles.isEmpty) {
      return;
    }
    var changed = false;
    for (var i = 0; i < bundles.length; i++) {
      final bundle = bundles[i];
      final isDefault = bundle.service.id == serviceId;
      if (bundle.service.isDefault != isDefault) {
        bundles[i] = bundle.copyWith(
          service: bundle.service.copyWith(isDefault: isDefault),
        );
        changed = true;
      }
    }
    if (!changed) {
      return;
    }
    await Future.wait(bundles.map(_writeBundle));
  }

  static Future<void> upsert(ServiceConfig config,
      {bool setDefault = false}) async {
    final bundles = await _loadAllBundles();
    final index =
        bundles.indexWhere((element) => element.service.id == config.id);
    final shouldBeDefault = setDefault || config.isDefault || bundles.isEmpty;

    if (index >= 0) {
      var bundle = bundles[index];
      var fileName = bundle.fileName;
      if (bundle.service.remark != config.remark) {
        fileName = await _renameBundleFile(bundle.fileName, config.remark);
      }
      bundle = bundle.copyWith(
        service: config.copyWith(isDefault: shouldBeDefault),
        fileName: fileName,
      );
      bundles[index] = bundle;
    } else {
      final fileName = await _uniqueFileName(config.remark);
      final bundle = ServiceDataBundle(
        service: config.copyWith(isDefault: shouldBeDefault),
        fileName: fileName,
        accounts: const [],
        groups: const [],
      );
      bundles.add(bundle);
    }

    String? currentId;
    if (shouldBeDefault) {
      currentId = config.id;
    } else {
      final defaultBundle = bundles.firstWhere(
        (element) => element.service.isDefault,
        orElse: () => bundles.first,
      );
      currentId = defaultBundle.service.id;
    }

    for (var i = 0; i < bundles.length; i++) {
      final bundle = bundles[i];
      final isDefault = bundle.service.id == currentId;
      if (bundle.service.isDefault != isDefault) {
        bundles[i] = bundle.copyWith(
          service: bundle.service.copyWith(isDefault: isDefault),
        );
      }
    }

    await Future.wait(bundles.map(_writeBundle));
  }

  static Future<void> delete(String id) async {
    final bundles = await _loadAllBundles();
    final index = bundles.indexWhere((element) => element.service.id == id);
    if (index == -1) {
      return;
    }
    final removed = bundles.removeAt(index);
    await _deleteBundleFile(removed.fileName);

    if (bundles.isEmpty) {
      return;
    }

    final defaultId = bundles.any((element) => element.service.isDefault)
        ? bundles.firstWhere((element) => element.service.isDefault).service.id
        : bundles.first.service.id;

    for (var i = 0; i < bundles.length; i++) {
      final bundle = bundles[i];
      final isDefault = bundle.service.id == defaultId;
      if (bundle.service.isDefault != isDefault) {
        bundles[i] = bundle.copyWith(
          service: bundle.service.copyWith(isDefault: isDefault),
        );
      }
    }

    await Future.wait(bundles.map(_writeBundle));
  }
}
