import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class ServiceConfig {
  ServiceConfig({
    required this.id,
    required this.remark,
    required this.serviceId,
    this.endpoint,
    this.isDefault = false,
  });

  final String id;
  final String remark;
  final String serviceId;
  final String? endpoint;
  final bool isDefault;

  ServiceConfig copyWith({
    String? id,
    String? remark,
    String? serviceId,
    String? endpoint,
    bool? isDefault,
  }) {
    return ServiceConfig(
      id: id ?? this.id,
      remark: remark ?? this.remark,
      serviceId: serviceId ?? this.serviceId,
      endpoint: endpoint ?? this.endpoint,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  factory ServiceConfig.fromJson(Map<String, dynamic> json) {
    return ServiceConfig(
      id: json['id'] as String,
      remark: json['remark'] as String? ?? '',
      serviceId: json['serviceId'] as String? ?? '',
      endpoint: json['endpoint'] as String?,
      isDefault: json['isDefault'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'remark': remark,
      'serviceId': serviceId,
      'endpoint': endpoint,
      'isDefault': isDefault,
    };
  }
}

class ServiceRepository {
  static const String _listKey = 'im_service_config_list';
  static const String _currentKey = 'im_service_config_current_id';

  static String newId() => DateTime.now().microsecondsSinceEpoch.toString();

  static Future<List<ServiceConfig>> loadServices() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_listKey) ?? <String>[];
    String? currentId = prefs.getString(_currentKey);
    final services = rawList
        .map((e) =>
            ServiceConfig.fromJson(jsonDecode(e) as Map<String, dynamic>))
        .toList();
    if (currentId == null && services.isNotEmpty) {
      currentId = services.first.id;
      final normalized = services
          .map((item) => item.copyWith(isDefault: item.id == currentId))
          .toList();
      await _saveList(normalized, currentId: currentId);
      return normalized;
    }
    return services
        .map((item) => item.copyWith(isDefault: item.id == currentId))
        .toList();
  }

  static Future<ServiceConfig?> currentService() async {
    final services = await loadServices();
    if (services.isEmpty) {
      return null;
    }
    return services.firstWhere(
      (element) => element.isDefault,
      orElse: () => services.first,
    );
  }

  static Future<String?> currentServiceId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_currentKey);
  }

  static Future<void> setCurrentService(String serviceId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_currentKey, serviceId);

    final services = await loadServices();
    final updated =
        services.map((e) => e.copyWith(isDefault: e.id == serviceId)).toList();
    await _saveList(updated, currentId: serviceId);
  }

  static Future<void> upsert(ServiceConfig config,
      {bool setDefault = false}) async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_listKey) ?? <String>[];
    final currentId = prefs.getString(_currentKey);
    final services = rawList
        .map((e) =>
            ServiceConfig.fromJson(jsonDecode(e) as Map<String, dynamic>))
        .toList();

    final index = services.indexWhere((element) => element.id == config.id);
    final shouldBeDefault = setDefault || config.isDefault || services.isEmpty;

    if (index >= 0) {
      services[index] = config.copyWith(isDefault: shouldBeDefault);
    } else {
      services.add(config.copyWith(isDefault: shouldBeDefault));
    }

    final nextCurrentId = shouldBeDefault
        ? config.id
        : currentId ?? (services.isNotEmpty ? services.first.id : null);

    final normalized = services
        .map((e) => e.copyWith(isDefault: e.id == nextCurrentId))
        .toList();

    await _saveList(normalized, currentId: nextCurrentId);
  }

  static Future<void> delete(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_listKey) ?? <String>[];
    final currentId = prefs.getString(_currentKey);
    final services = rawList
        .map((e) =>
            ServiceConfig.fromJson(jsonDecode(e) as Map<String, dynamic>))
        .where((element) => element.id != id)
        .toList();

    String? nextCurrentId = currentId;
    if (currentId == id) {
      nextCurrentId = services.isNotEmpty ? services.first.id : null;
    }

    final normalized = services
        .map((e) => e.copyWith(isDefault: e.id == nextCurrentId))
        .toList();

    await _saveList(normalized, currentId: nextCurrentId);
  }

  static Future<void> _saveList(List<ServiceConfig> services,
      {String? currentId}) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = services
        .map((e) =>
            jsonEncode(e.copyWith(isDefault: e.id == currentId).toJson()))
        .toList();
    await prefs.setStringList(_listKey, encoded);
    if (currentId == null) {
      await prefs.remove(_currentKey);
    } else {
      await prefs.setString(_currentKey, currentId);
    }
  }
}
