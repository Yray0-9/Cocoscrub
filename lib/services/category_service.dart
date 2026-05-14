import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../data/category_db.dart';
import '../utils/web_storage_stub.dart'
    if (dart.library.html) '../utils/web_storage_html.dart';

class CategorySummary {
  final String id;
  final String name;
  final String icon; // material icon name or asset key

  const CategorySummary({required this.id, required this.name, this.icon = ''});
}

class CategoryService {
  String? baseUrl;
  CategoryService({this.baseUrl});

  // In-memory local fallback store (persists during app lifetime)
  static List<CategorySummary> _localCategories = [];
  static const String _webStorageKey = 'cocoscrub_categories';

  Future<List<CategorySummary>> getCategories() async {
    // First try SQLite
    try {
      final rows = await CategoryDb.getAll();
      if (rows.isNotEmpty) {
        final list = rows
            .map(
              (r) => CategorySummary(
                id: (r['id']!).toString(),
                name: (r['name'] as String),
                icon: ((r['icon'] ?? '') as String),
              ),
            )
            .toList();
        _localCategories = list; // mirror
        return list;
      }
    } catch (_) {
      // ignore and try network/local cache
    }
    // Web fallback: try localStorage mirror if SQLite is empty/unavailable
    try {
      final cached = await webStorageGet(_webStorageKey);
      if (cached != null && cached.isNotEmpty) {
        final listJson = json.decode(cached);
        if (listJson is List) {
          final list = listJson.map<CategorySummary>((e) {
            final m = (e as Map).cast<String, dynamic>();
            return CategorySummary(
              id: (m['id'] ?? '').toString(),
              name: (m['name'] ?? '').toString(),
              icon: (m['icon'] ?? '').toString(),
            );
          }).toList();
          // Attempt to restore into SQLite so future loads use DB
          for (final c in list) {
            try {
              if (!await CategoryDb.existsByName(c.name)) {
                await CategoryDb.insert(
                  name: c.name,
                  icon: c.icon.isEmpty ? 'category' : c.icon,
                );
              }
            } catch (_) {}
          }
          _localCategories = list;
          return list;
        }
      }
    } catch (_) {}
    return _localCategories;
  }

  Future<bool> createCategory({
    required String name,
    String icon = 'category',
  }) async {
    await getCategories();
    if (await CategoryDb.existsByName(name)) return false;
    final next = <CategorySummary>[
      ..._localCategories,
      CategorySummary(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        icon: icon,
      ),
    ];
    try {
      await CategoryDb.insert(name: name, icon: icon);
      _localCategories = await getCategories();
      await _persistWebMirror(_localCategories);
      return true;
    } catch (_) {
      if (kIsWeb) {
        _localCategories = next;
        await _persistWebMirror(_localCategories);
        return true;
      }
      return false;
    }
  }

  Future<bool> updateCategory({
    required String id,
    required String name,
    String? icon,
  }) async {
    // Duplicate check by name excluding current id (SQLite)
    final excludeId = int.tryParse(id);
    if (await CategoryDb.existsByName(name, excludeId: excludeId)) return false;

    // SQLite local update
    if (excludeId != null) {
      final rows = await CategoryDb.update(
        id: excludeId,
        name: name,
        icon: icon,
      );
      if (rows > 0) {
        _localCategories = await getCategories();
        await _persistWebMirror(_localCategories);
        return true;
      }
      if (kIsWeb) {
        final idx = _localCategories.indexWhere((c) => c.id == id);
        if (idx != -1) {
          _localCategories[idx] = CategorySummary(
            id: id,
            name: name,
            icon: icon ?? _localCategories[idx].icon,
          );
          await _persistWebMirror(_localCategories);
          return true;
        }
      }
      return false;
    }
    return false;
  }

  Future<bool> deleteCategory(String id) async {
    final numId = int.tryParse(id);
    if (numId != null) {
      final rows = await CategoryDb.delete(numId);
      if (rows > 0) {
        _localCategories = await getCategories();
        await _persistWebMirror(_localCategories);
        return true;
      }
      if (kIsWeb) {
        final before = _localCategories.length;
        _localCategories.removeWhere((c) => c.id == id);
        await _persistWebMirror(_localCategories);
        return _localCategories.length < before;
      }
      return false;
    }
    return false;
  }

  static Future<void> _persistWebMirror(
    List<CategorySummary> categories,
  ) async {
    try {
      await webStorageSet(
        _webStorageKey,
        json.encode(
          categories
              .map((c) => {'id': c.id, 'name': c.name, 'icon': c.icon})
              .toList(),
        ),
      );
    } catch (_) {}
  }
}
