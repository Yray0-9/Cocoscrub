import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../data/product_db.dart';
import '../utils/web_storage_stub.dart'
    if (dart.library.html) '../utils/web_storage_html.dart';

class ProductSummary {
  final String id;
  final String name;
  final double price;
  final String image;
  final double rating;
  final int stock;
  final String category;
  final String description;
  final String unit;
  final bool isActive;
  final bool isFeatured;
  final bool isOrganic;
  final List<String> images; // base64/data URLs

  const ProductSummary({
    required this.id,
    required this.name,
    required this.price,
    required this.image,
    required this.rating,
    required this.stock,
    required this.category,
    required this.description,
    required this.unit,
    required this.isActive,
    required this.isFeatured,
    required this.isOrganic,
    this.images = const [],
  });
}

/// Local-first product service. Later, replace with HTTP calls to backend.
class ProductService {
  String? baseUrl;
  static final List<ProductSummary> _localProducts = [];
  static const String _webStorageKey = 'cocoscrub_products';

  ProductService({this.baseUrl});

  Future<List<ProductSummary>> getProducts() async {
    // Prefer local SQLite persistence first
    try {
      final rows = await ProductDB.getAll();
      if (rows.isNotEmpty) {
        final items = rows.map((r) {
          final images = _mapImagesFromRow(r['images_json']);
          final firstImage = images.isNotEmpty ? images.first : '';
          return ProductSummary(
            id: (r['id'] ?? '').toString(),
            name: (r['name'] ?? '').toString(),
            price: (r['price'] is num) ? (r['price'] as num).toDouble() : 0.0,
            image: firstImage,
            rating: 0.0,
            stock: (r['stock'] is num) ? (r['stock'] as num).toInt() : 0,
            category: (r['category'] ?? '').toString(),
            description: (r['description'] ?? '').toString(),
            unit: (r['unit'] ?? '').toString(),
            isActive: (r['is_active'] == 1),
            isFeatured: (r['is_featured'] == 1),
            isOrganic: (r['is_organic'] == 1),
            images: images,
          );
        }).toList();
        _localProducts
          ..clear()
          ..addAll(items);
        await _persistWebMirror(items);
        return items;
      }
    } catch (_) {}

    final webItems = await _loadWebMirror();
    if (webItems.isNotEmpty) {
      for (final product in webItems) {
        try {
          final existing = await ProductDB.getById(product.id);
          if (existing == null) {
            await ProductDB.insertProduct(
              id: product.id,
              name: product.name,
              description: product.description,
              price: product.price,
              stock: product.stock,
              unit: product.unit,
              minStock: 0,
              category: product.category,
              isActive: product.isActive,
              isFeatured: product.isFeatured,
              isOrganic: product.isOrganic,
              imagesBytes: _imagesToBytes(product.images),
              createdAt: DateTime.now().millisecondsSinceEpoch,
            );
          }
        } catch (_) {}
      }
      _localProducts
        ..clear()
        ..addAll(webItems);
      return webItems;
    }

    // Finally, fall back to in-memory cache if any
    return List<ProductSummary>.unmodifiable(_localProducts);
  }

  Future<ProductSummary?> getProductById(String id) async {
    // Try SQLite first
    try {
      final row = await ProductDB.getById(id);
      if (row != null) {
        final images = _mapImagesFromRow(row['images_json']);
        final firstImage = images.isNotEmpty ? images.first : '';
        return ProductSummary(
          id: (row['id'] ?? '').toString(),
          name: (row['name'] ?? '').toString(),
          price: (row['price'] is num) ? (row['price'] as num).toDouble() : 0.0,
          image: firstImage,
          rating: 0.0,
          stock: (row['stock'] is num) ? (row['stock'] as num).toInt() : 0,
          category: (row['category'] ?? '').toString(),
          description: (row['description'] ?? '').toString(),
          unit: (row['unit'] ?? '').toString(),
          isActive: (row['is_active'] == 1),
          isFeatured: (row['is_featured'] == 1),
          isOrganic: (row['is_organic'] == 1),
          images: images,
        );
      }
    } catch (_) {}

    // Fall back to in-memory cache
    try {
      final p = _localProducts.firstWhere((p) => p.id == id);
      return p;
    } catch (_) {
      return null;
    }
  }

  Future<bool> createProduct({
    required String name,
    required double price,
    String image = '',
    double rating = 0.0,
    int stock = 0,
    String category = '',
    String description = '',
    List<Uint8List> imagesBytes = const [],
    String unit = '',
    int minStock = 0,
    bool isActive = true,
    bool isFeatured = false,
    bool isOrganic = false,
  }) async {
    await getProducts();
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final dataUrls = imagesBytes
        .map((bytes) => 'data:image/png;base64,${base64Encode(bytes)}')
        .toList();
    final product = ProductSummary(
      id: id,
      name: name,
      price: price,
      image: image.isNotEmpty
          ? image
          : (dataUrls.isNotEmpty ? dataUrls.first : ''),
      rating: rating,
      stock: stock,
      category: category,
      description: description,
      unit: unit,
      isActive: isActive,
      isFeatured: isFeatured,
      isOrganic: isOrganic,
      images: dataUrls,
    );
    try {
      await ProductDB.insertProduct(
        id: id,
        name: name,
        description: description,
        price: price,
        stock: stock,
        unit: unit,
        minStock: minStock,
        category: category,
        isActive: isActive,
        isFeatured: isFeatured,
        isOrganic: isOrganic,
        imagesBytes: imagesBytes,
        createdAt: DateTime.now().millisecondsSinceEpoch,
      );
      _localProducts.add(product);
      await _persistWebMirror(_localProducts);
      return true;
    } catch (_) {
      if (kIsWeb) {
        _localProducts.add(product);
        await _persistWebMirror(_localProducts);
        return true;
      }
      return false;
    }
  }

  Future<bool> updateProduct({
    required String id,
    String? name,
    double? price,
    String? image,
    double? rating,
    int? stock,
    String? category,
    String? description,
    String? unit,
    bool? isActive,
    bool? isFeatured,
    bool? isOrganic,
    List<String>? images,
  }) async {
    await getProducts();
    // If only main image changes, reconcile into the images array for persistence
    List<String>? imagesToSave = images;
    if (imagesToSave == null && image != null) {
      try {
        final row = await ProductDB.getById(id);
        final currentImages = row != null
            ? _mapImagesFromRow(row['images_json'])
            : const <String>[];
        if (currentImages.isEmpty) {
          imagesToSave = [image];
        } else {
          final updated = List<String>.from(currentImages);
          updated[0] = image;
          imagesToSave = updated;
        }
      } catch (_) {
        imagesToSave = [image];
      }
    }
    // Persist updates in SQLite
    try {
      final rows = await ProductDB.updateProduct(
        id: id,
        name: name,
        description: description,
        price: price,
        stock: stock,
        unit: unit,
        category: category,
        isActive: isActive,
        isFeatured: isFeatured,
        isOrganic: isOrganic,
        imagesDataUrls: imagesToSave,
      );
      // If the product was not found in DB, create it to ensure persistence
      if (rows == 0) {
        // Try to build a complete record from current values, DB snapshot, or in-memory cache
        Map<String, dynamic>? currentRow;
        try {
          currentRow = await ProductDB.getById(id);
        } catch (_) {}
        final memoryIdx = _localProducts.indexWhere((p) => p.id == id);
        final memory = memoryIdx != -1 ? _localProducts[memoryIdx] : null;

        final String finalName =
            name ?? currentRow?["name"]?.toString() ?? memory?.name ?? '';
        final String finalDescription =
            description ??
            currentRow?["description"]?.toString() ??
            memory?.description ??
            '';
        final double finalPrice =
            price ??
            (currentRow?["price"] is num
                ? (currentRow?["price"] as num).toDouble()
                : memory?.price ?? 0.0);
        final int finalStock =
            stock ??
            (currentRow?["stock"] is num
                ? (currentRow?["stock"] as num).toInt()
                : memory?.stock ?? 0);
        final String finalUnit =
            unit ?? currentRow?["unit"]?.toString() ?? memory?.unit ?? '';
        final int finalMinStock = currentRow?["min_stock"] is num
            ? (currentRow?["min_stock"] as num).toInt()
            : 0;
        final String finalCategory =
            category ??
            currentRow?["category"]?.toString() ??
            memory?.category ??
            '';
        final bool finalIsActive =
            isActive ??
            ((currentRow?["is_active"] == 1) || (memory?.isActive ?? true));
        final bool finalIsFeatured =
            isFeatured ??
            ((currentRow?["is_featured"] == 1) ||
                (memory?.isFeatured ?? false));
        final bool finalIsOrganic =
            isOrganic ??
            ((currentRow?["is_organic"] == 1) || (memory?.isOrganic ?? false));

        // Convert images (data URLs or base64) to bytes for insert
        final List<Uint8List> imageBytes = <Uint8List>[];
        final List<String> sourceImages =
            imagesToSave ??
            (currentRow != null
                ? _mapImagesFromRow(currentRow['images_json'])
                : (memory?.images ?? const <String>[]));
        for (final s in sourceImages) {
          try {
            if (s.startsWith('data:image')) {
              final idx = s.indexOf(',');
              if (idx != -1) {
                imageBytes.add(base64Decode(s.substring(idx + 1)));
              }
            } else if (s.isNotEmpty && !s.startsWith('http')) {
              imageBytes.add(base64Decode(s));
            }
          } catch (_) {}
        }

        await ProductDB.insertProduct(
          id: id,
          name: finalName,
          description: finalDescription,
          price: finalPrice,
          stock: finalStock,
          unit: finalUnit,
          minStock: finalMinStock,
          category: finalCategory,
          isActive: finalIsActive,
          isFeatured: finalIsFeatured,
          isOrganic: finalIsOrganic,
          imagesBytes: imageBytes,
          createdAt: DateTime.now().millisecondsSinceEpoch,
        );
      }
      await getProducts();
      await _persistWebMirror(_localProducts);
      return true;
    } catch (_) {
      if (kIsWeb) {
        final index = _localProducts.indexWhere((p) => p.id == id);
        if (index != -1) {
          final current = _localProducts[index];
          _localProducts[index] = ProductSummary(
            id: id,
            name: name ?? current.name,
            price: price ?? current.price,
            image: image ?? current.image,
            rating: rating ?? current.rating,
            stock: stock ?? current.stock,
            category: category ?? current.category,
            description: description ?? current.description,
            unit: unit ?? current.unit,
            isActive: isActive ?? current.isActive,
            isFeatured: isFeatured ?? current.isFeatured,
            isOrganic: isOrganic ?? current.isOrganic,
            images: imagesToSave ?? images ?? current.images,
          );
          await _persistWebMirror(_localProducts);
          return true;
        }
      }
      return false;
    }
  }

  Future<bool> deleteProduct(String id) async {
    try {
      final rows = await ProductDB.deleteProduct(id);
      // Remove from in-memory cache too
      _localProducts.removeWhere((p) => p.id == id);
      await _persistWebMirror(_localProducts);
      return rows > 0;
    } catch (_) {
      if (kIsWeb) {
        final before = _localProducts.length;
        _localProducts.removeWhere((p) => p.id == id);
        await _persistWebMirror(_localProducts);
        return _localProducts.length < before;
      }
      return false;
    }
  }

  static Future<void> _persistWebMirror(List<ProductSummary> products) async {
    try {
      await webStorageSet(
        _webStorageKey,
        json.encode(products.map(_productToJson).toList()),
      );
    } catch (_) {}
  }

  static Future<List<ProductSummary>> _loadWebMirror() async {
    try {
      final cached = await webStorageGet(_webStorageKey);
      if (cached == null || cached.isEmpty) return const [];
      final decoded = json.decode(cached);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map((e) => _productFromJson(e.cast<String, dynamic>()))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static Map<String, dynamic> _productToJson(ProductSummary product) => {
    'id': product.id,
    'name': product.name,
    'price': product.price,
    'image': product.image,
    'rating': product.rating,
    'stock': product.stock,
    'category': product.category,
    'description': product.description,
    'unit': product.unit,
    'isActive': product.isActive,
    'isFeatured': product.isFeatured,
    'isOrganic': product.isOrganic,
    'images': product.images,
  };

  static ProductSummary _productFromJson(Map<String, dynamic> jsonMap) {
    final images = (jsonMap['images'] is List)
        ? (jsonMap['images'] as List)
              .map((e) => e.toString())
              .where((s) => s.isNotEmpty)
              .toList()
        : const <String>[];
    return ProductSummary(
      id: jsonMap['id']?.toString() ?? '',
      name: jsonMap['name']?.toString() ?? '',
      price: (jsonMap['price'] is num)
          ? (jsonMap['price'] as num).toDouble()
          : double.tryParse(jsonMap['price']?.toString() ?? '') ?? 0.0,
      image: jsonMap['image']?.toString() ?? '',
      rating: (jsonMap['rating'] is num)
          ? (jsonMap['rating'] as num).toDouble()
          : double.tryParse(jsonMap['rating']?.toString() ?? '') ?? 0.0,
      stock: (jsonMap['stock'] is num)
          ? (jsonMap['stock'] as num).toInt()
          : int.tryParse(jsonMap['stock']?.toString() ?? '') ?? 0,
      category: jsonMap['category']?.toString() ?? '',
      description: jsonMap['description']?.toString() ?? '',
      unit: jsonMap['unit']?.toString() ?? '',
      isActive: jsonMap['isActive'] == true,
      isFeatured: jsonMap['isFeatured'] == true,
      isOrganic: jsonMap['isOrganic'] == true,
      images: images,
    );
  }

  static List<Uint8List> _imagesToBytes(List<String> images) {
    final out = <Uint8List>[];
    for (final s in images) {
      try {
        if (s.startsWith('data:image')) {
          final idx = s.indexOf(',');
          if (idx != -1) {
            out.add(base64Decode(s.substring(idx + 1)));
          }
        } else if (s.isNotEmpty && !s.startsWith('http')) {
          out.add(base64Decode(s));
        }
      } catch (_) {}
    }
    return out;
  }

  static List<String> _mapImagesFromRow(Object? imagesJson) {
    try {
      final list = json.decode((imagesJson ?? '[]') as String);
      if (list is List) {
        return list
            .map<String>((e) {
              final s = e.toString();
              if (s.startsWith('data:image') || s.startsWith('http')) return s;
              if (s.isEmpty) return '';
              return 'data:image/png;base64,$s';
            })
            .where((s) => s.isNotEmpty)
            .toList();
      }
    } catch (_) {}
    return const [];
  }
}
