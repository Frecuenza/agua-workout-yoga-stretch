import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_info.dart';

/// Capa mínima de feature flags / entitlements locales.
///
/// No implementa pagos ni IA. Sirve como base para habilitar capacidades
/// por configuración remota/local en el futuro.
class AppConfigService with ChangeNotifier {
  static const String _key = 'app_remote_config';

  String _serverBaseUrl = AppInfo.serverBaseUrl;
  String _updateManifestUrl = AppInfo.updateManifestUrl;
  String _websiteUrl = AppInfo.websiteUrl;
  String _privacyPolicyUrl = AppInfo.privacyPolicyUrl;
  final Map<String, bool> _entitlements = <String, bool>{
    // Reservados para futuro; desactivados por defecto.
    'cloud_sync': false,
    'ai_coach': false,
    'premium_programs': false,
  };

  String get serverBaseUrl => _serverBaseUrl;
  String get updateManifestUrl => _updateManifestUrl;
  String get websiteUrl => _websiteUrl;
  String get privacyPolicyUrl => _privacyPolicyUrl;
  Map<String, bool> get entitlements => Map.unmodifiable(_entitlements);

  bool isEnabled(String entitlement) => _entitlements[entitlement] == true;

  late final Future<void> ready;
  AppConfigService() {
    ready = _cargar();
  }

  Future<void> _cargar() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return;
    try {
      final json = (jsonDecode(raw) as Map).cast<String, dynamic>();
      _serverBaseUrl = _str(json['serverBaseUrl'], _serverBaseUrl);
      _updateManifestUrl = _str(json['updateManifestUrl'], _updateManifestUrl);
      _websiteUrl = _str(json['websiteUrl'], _websiteUrl);
      _privacyPolicyUrl = _str(json['privacyPolicyUrl'], _privacyPolicyUrl);
      final ent = json['entitlements'];
      if (ent is Map) {
        for (final entry in ent.entries) {
          if (entry.key is String && entry.value is bool) {
            _entitlements[entry.key as String] = entry.value as bool;
          }
        }
      }
      notifyListeners();
    } catch (_) {
      // Config local corrupta: se usan defaults.
    }
  }

  static String _str(dynamic value, String fallback) {
    if (value is String && value.trim().isNotEmpty) return value.trim();
    return fallback;
  }

  /// Permite actualizar la base URL/manifest desde configuración local.
  /// No realiza llamadas de red por sí sola.
  Future<void> setServerBaseUrl(String value) async {
    _serverBaseUrl = _str(value, AppInfo.serverBaseUrl);
    await _guardar();
  }

  Future<void> setUpdateManifestUrl(String value) async {
    _updateManifestUrl = _str(value, AppInfo.updateManifestUrl);
    await _guardar();
  }

  Future<void> setWebsiteUrl(String value) async {
    _websiteUrl = _str(value, AppInfo.websiteUrl);
    await _guardar();
  }

  Future<void> setPrivacyPolicyUrl(String value) async {
    _privacyPolicyUrl = _str(value, AppInfo.privacyPolicyUrl);
    await _guardar();
  }

  Future<void> setEntitlement(String name, bool enabled) async {
    _entitlements[name] = enabled;
    await _guardar();
  }

  Future<void> _guardar() async {
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({
        'serverBaseUrl': _serverBaseUrl,
        'updateManifestUrl': _updateManifestUrl,
        'websiteUrl': _websiteUrl,
        'privacyPolicyUrl': _privacyPolicyUrl,
        'entitlements': _entitlements,
      }),
    );
  }
}
