import 'dart:convert';
import 'dart:math' as math;

import '../data/order_db.dart';
import '../data/product_db.dart';
import '../models/order_model.dart';

class OrderItemDto {
  final String productId;
  final int qty;
  final double price;
  final String name;
  final String image;

  OrderItemDto({
    required this.productId,
    required this.qty,
    required this.price,
    required this.name,
    required this.image,
  });

  Map<String, dynamic> toJson() => {
    'productId': productId,
    'qty': qty,
    'price': price,
    'name': name,
    'image': image,
  };
}

class OrderService {
  const OrderService();

  Future<bool> createOrder({
    required String userId,
    required String customerName,
    required String phone,
    required String deliveryAddress,
    String notes = '',
    String paymentMethod = 'cod',
    required List<OrderItemDto> items,
    required double subtotal,
    required double deliveryFee,
    double discount = 0.0,
  }) async {
    if (items.isEmpty) return false;

    try {
      final orderId = DateTime.now().millisecondsSinceEpoch.toString();
      final createdAt = DateTime.now().millisecondsSinceEpoch;

      final normalizedItems = <Map<String, dynamic>>[];
      for (final item in items) {
        String unit = 'unit';
        try {
          final product = await ProductDB.getById(item.productId);
          if (product != null) {
            unit = (product['unit'] ?? 'unit').toString();
            if (product['stock'] is num) {
              final currentStock = (product['stock'] as num).toInt();
              final nextStock = math.max(0, currentStock - item.qty);
              await ProductDB.updateProduct(
                id: item.productId,
                stock: nextStock,
              );
            }
          }
        } catch (_) {
          // Keep checkout flow resilient even if stock update fails.
        }

        normalizedItems.add({...item.toJson(), 'unit': unit});
      }

      await OrderDb.insertOrder(
        id: orderId,
        userId: userId,
        customerName: customerName,
        phone: phone,
        deliveryAddress: deliveryAddress,
        notes: notes,
        paymentMethod: paymentMethod,
        status: 'pending',
        subtotal: subtotal,
        deliveryFee: deliveryFee,
        total: subtotal - discount + deliveryFee,
        itemsJson: json.encode(normalizedItems),
        createdAt: createdAt,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<List<OrderModel>> getOrders({String? userId}) async {
    try {
      final rows = await OrderDb.getOrders(userId: userId);
      return rows.map(_mapOrderFromRow).toList();
    } catch (_) {
      return [];
    }
  }

  static OrderModel _mapOrderFromRow(Map<String, dynamic> row) {
    final rawItemsJson = (row['items_json'] ?? '[]').toString();
    final parsedItems = <OrderItem>[];

    try {
      final rawItems = json.decode(rawItemsJson);
      if (rawItems is List) {
        for (final item in rawItems) {
          if (item is! Map) continue;
          final m = item.cast<String, dynamic>();
          final qtyRaw = m['qty'] ?? m['quantity'] ?? 1;
          final priceRaw = m['price'] ?? 0;
          parsedItems.add(
            OrderItem(
              productName: (m['name'] ?? m['productName'] ?? 'Unknown Product')
                  .toString(),
              quantity: qtyRaw is num
                  ? qtyRaw.toInt()
                  : int.tryParse('$qtyRaw') ?? 1,
              unit: (m['unit'] ?? 'unit').toString(),
              price: priceRaw is num
                  ? priceRaw.toDouble()
                  : double.tryParse('$priceRaw') ?? 0.0,
              image: (m['image'] ?? '').toString(),
            ),
          );
        }
      }
    } catch (_) {
      // Keep orders readable even when items payload is malformed.
    }

    DateTime createdAt = DateTime.now();
    final rawCreated = row['created_at'];
    if (rawCreated is num) {
      createdAt = DateTime.fromMillisecondsSinceEpoch(rawCreated.toInt());
    } else if (rawCreated != null) {
      createdAt = DateTime.tryParse(rawCreated.toString()) ?? createdAt;
    }

    final rawSubtotal = row['subtotal'];
    final rawDeliveryFee = row['delivery_fee'];
    final rawTotal = row['total'];

    final subtotal = rawSubtotal is num
        ? rawSubtotal.toDouble()
        : double.tryParse(rawSubtotal?.toString() ?? '') ?? 0.0;
    final deliveryFee = rawDeliveryFee is num
        ? rawDeliveryFee.toDouble()
        : double.tryParse(rawDeliveryFee?.toString() ?? '') ?? 0.0;
    final total = rawTotal is num
        ? rawTotal.toDouble()
        : double.tryParse(rawTotal?.toString() ?? '') ?? 0.0;
    final discount = (subtotal + deliveryFee - total).clamp(0.0, subtotal);

    return OrderModel(
      id: (row['id'] ?? '').toString(),
      customerName: (row['customer_name'] ?? '').toString(),
      orderDate: createdAt,
      status: (row['status'] ?? 'pending').toString(),
      subtotal: subtotal,
      deliveryFee: deliveryFee,
      discount: discount,
      totalAmount: total,
      paymentMethod: (row['payment_method'] ?? 'cod').toString(),
      deliveryAddress: (row['delivery_address'] ?? '').toString(),
      items: parsedItems,
    );
  }
}
