import 'package:web/web.dart' as web;

Future<void> webStorageSet(String key, String value) async {
  web.window.localStorage.setItem(key, value);
}

Future<String?> webStorageGet(String key) async {
  return web.window.localStorage.getItem(key);
}
