import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class CartItem {
  final String productId;
  final String name;
  final double price;
  final String image;
  final int qty;

  CartItem({
    required this.productId,
    required this.name,
    required this.price,
    required this.image,
    required this.qty,
  });

  CartItem copyWith({int? qty}) => CartItem(
    productId: productId,
    name: name,
    price: price,
    image: image,
    qty: qty ?? this.qty,
  );

  Map<String, dynamic> toJson() => {
    'productId': productId,
    'name': name,
    'price': price,
    'image': image,
    'qty': qty,
  };

  factory CartItem.fromJson(Map<String, dynamic> json) => CartItem(
    productId: json['productId'] as String,
    name: json['name'] as String,
    price: (json['price'] as num).toDouble(),
    image: json['image'] as String? ?? '',
    qty: json['qty'] as int,
  );
}

class CartTotals {
  final int itemCount;
  final double subtotal;
  final double discount;
  final double shipping;
  final double total;

  const CartTotals({
    required this.itemCount,
    required this.subtotal,
    this.discount = 0.0,
    this.shipping = 0.0,
  }) : total = subtotal - discount + shipping;
}

class CartService {
  static final CartService _instance = CartService._internal();
  factory CartService() => _instance;
  CartService._internal();

  static const String _storageKey = 'cocoscrub_cart_v1';
  List<CartItem> _items = [];
  bool _loaded = false;

  Future<void> _ensureLoaded() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_storageKey);
    if (jsonStr != null && jsonStr.isNotEmpty) {
      final List<dynamic> raw = json.decode(jsonStr) as List<dynamic>;
      _items = raw
          .map((e) => CartItem.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    _loaded = true;
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = _items.map((e) => e.toJson()).toList();
    await prefs.setString(_storageKey, json.encode(raw));
  }

  Future<List<CartItem>> getItems() async {
    await _ensureLoaded();
    return List<CartItem>.from(_items);
  }

  Future<CartTotals> getTotals({bool isPremium = false}) async {
    await _ensureLoaded();
    final itemCount = _items.fold<int>(0, (sum, e) => sum + e.qty);
    final subtotal = _items.fold<double>(
      0.0,
      (sum, e) => sum + e.price * e.qty,
    );
    final discount = isPremium ? subtotal * 0.15 : 0.0;
    final shipping = isPremium
        ? 0.0
        : 50.0; // Assume 50 PHP shipping for non-premium
    return CartTotals(
      itemCount: itemCount,
      subtotal: subtotal,
      discount: discount,
      shipping: shipping,
    );
  }

  Future<void> clearCart() async {
    await _ensureLoaded();
    _items.clear();
    await _persist();
  }

  Future<void> addItem({
    required String productId,
    required String name,
    required double price,
    String image = '',
    int qty = 1,
  }) async {
    await _ensureLoaded();
    final idx = _items.indexWhere((e) => e.productId == productId);
    if (idx >= 0) {
      final current = _items[idx];
      _items[idx] = current.copyWith(qty: current.qty + qty);
    } else {
      _items.add(
        CartItem(
          productId: productId,
          name: name,
          price: price,
          image: image,
          qty: qty,
        ),
      );
    }
    await _persist();
  }

  Future<void> updateQty({required String productId, required int qty}) async {
    await _ensureLoaded();
    final idx = _items.indexWhere((e) => e.productId == productId);
    if (idx >= 0) {
      if (qty <= 0) {
        _items.removeAt(idx);
      } else {
        _items[idx] = _items[idx].copyWith(qty: qty);
      }
      await _persist();
    }
  }

  Future<void> removeItem(String productId) async {
    await _ensureLoaded();
    _items.removeWhere((e) => e.productId == productId);
    await _persist();
  }
}
