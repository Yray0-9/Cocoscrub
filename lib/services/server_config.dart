import 'package:shared_preferences/shared_preferences.dart';

class ServerConfig {
  static const _keyBaseUrl = 'base_url';
  // Point directly to the PHP API folder so endpoints like login.php, update_profile.php, change_password.php resolve correctly.
  static const String defaultBaseUrl = 'http://10.0.2.2/agrilink_api/php_api'; // emulator default

  static String _normalize(String url) {
    final trimmed = url.trim().replaceAll(RegExp(r'/+$'), '');
    if (trimmed.toLowerCase().endsWith('/php_api')) return trimmed;
    if (trimmed.toLowerCase().contains('/php_api')) return trimmed;
    return '$trimmed/php_api';
  }

  static Future<String> getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_keyBaseUrl);
    return _normalize(saved ?? defaultBaseUrl);
  }

  static Future<void> setBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyBaseUrl, _normalize(url));
  }
}
