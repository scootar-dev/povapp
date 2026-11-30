import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'url_utils.dart';

const String kPovKioskHost = String.fromEnvironment(
  'POV_KIOSK_HOST',
  defaultValue: 'povstudio.local',
);
const int kPovKioskPort = int.fromEnvironment('POV_KIOSK_PORT', defaultValue: 8000);
const String kPovKioskUrlOverride = String.fromEnvironment('POV_KIOSK_URL');

class MobileStorage {
  static const _keyBaseUrl = 'api_base_url';
  static const _keyPublicBaseUrl = 'public_base_url';

  static String get kioskHostnameUrl => 'http://$kPovKioskHost:$kPovKioskPort';

  static String get defaultBaseUrl {
    final override = normalizeServerUrl(kPovKioskUrlOverride);
    if (override.isNotEmpty) return override;
    if (kIsWeb) {
      try {
        final uri = Uri.base;
        final scheme = uri.scheme.isEmpty ? 'http' : uri.scheme;
        if (uri.host.isNotEmpty &&
            uri.host != 'localhost' &&
            uri.host != '127.0.0.1') {
          final port = uri.hasPort ? ':${uri.port}' : '';
          return '$scheme://${uri.host}$port';
        }
        return '$scheme://127.0.0.1:8000';
      } catch (_) {}
      return 'http://127.0.0.1:8000';
    }
    return kioskHostnameUrl;
  }

  static Future<String> getBaseUrl() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_keyBaseUrl);
      if (saved != null && saved.trim().isNotEmpty) {
        return saved.trim();
      }
    } catch (_) {}
    return defaultBaseUrl;
  }

  static Future<String> getPublicBaseUrl() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_keyPublicBaseUrl);
      if (saved != null && saved.trim().isNotEmpty) {
        return saved.trim();
      }
    } catch (_) {}
    return getBaseUrl();
  }

  static Future<bool> hasPublicBaseUrl() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_keyPublicBaseUrl);
      return saved != null && saved.trim().isNotEmpty;
    } catch (_) {}
    return false;
  }

  static Future<void> setBaseUrl(String url) async {
    try {
      var clean = url.trim();
      if (clean.endsWith('/')) {
        clean = clean.substring(0, clean.length - 1);
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyBaseUrl, clean);
    } catch (_) {}
  }

  static Future<void> setPublicBaseUrl(String url) async {
    try {
      var clean = url.trim();
      if (clean.endsWith('/')) {
        clean = clean.substring(0, clean.length - 1);
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyPublicBaseUrl, clean);
    } catch (_) {}
  }

  static Future<void> resetBaseUrl() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyBaseUrl);
      await prefs.remove(_keyPublicBaseUrl);
    } catch (_) {}
  }
}