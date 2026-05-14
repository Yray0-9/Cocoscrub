/// Order Model
/// Represents a customer order with all details
class OrderModel {
  final String id;
  final String customerName;
  final DateTime orderDate;
  final String
  status; // 'pending', 'confirmed', 'delivering', 'completed', 'cancelled'
  final double subtotal;
  final double deliveryFee;
  final double discount;
  final double totalAmount;
  final String paymentMethod;
  final String deliveryAddress;
  final List<OrderItem> items;

  OrderModel({
    required this.id,
    required this.customerName,
    required this.orderDate,
    required this.status,
    this.subtotal = 0.0,
    this.deliveryFee = 0.0,
    this.discount = 0.0,
    required this.totalAmount,
    required this.paymentMethod,
    required this.deliveryAddress,
    required this.items,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    List<OrderItem> parsedItems = [];
    if (rawItems is List) {
      parsedItems = rawItems.map((e) {
        final m = e as Map<String, dynamic>;
        return OrderItem(
          productName: (m['name'] ?? m['productName'] ?? '').toString(),
          quantity: (m['qty'] ?? m['quantity'] ?? 1) is num
              ? (m['qty'] ?? m['quantity']) as int
              : int.tryParse('${m['qty'] ?? m['quantity'] ?? 1}') ?? 1,
          unit: (m['unit'] ?? '').toString().isNotEmpty
              ? (m['unit'] ?? '').toString()
              : 'unit',
          price: (m['price'] is num)
              ? (m['price'] as num).toDouble()
              : double.tryParse('${m['price'] ?? '0'}') ?? 0.0,
          image: (m['image'] ?? '').toString(),
        );
      }).toList();
    }

    final subtotal = (json['subtotal'] is num)
        ? (json['subtotal'] as num).toDouble()
        : double.tryParse('${json['subtotal'] ?? '0'}') ?? 0.0;
    final deliveryFee = (json['delivery_fee'] is num)
        ? (json['delivery_fee'] as num).toDouble()
        : double.tryParse('${json['delivery_fee'] ?? '0'}') ?? 0.0;
    final totalAmount = (json['total'] is num)
        ? (json['total'] as num).toDouble()
        : double.tryParse('${json['total'] ?? '0'}') ?? 0.0;
    final discount = (subtotal + deliveryFee - totalAmount).clamp(
      0.0,
      subtotal,
    );

    return OrderModel(
      id: (json['id'] ?? json['order_id'] ?? '').toString(),
      customerName: (json['customer_name'] ?? json['customerName'] ?? '')
          .toString(),
      orderDate:
          DateTime.tryParse(
            (json['created_at'] ?? json['orderDate'] ?? '') as String,
          ) ??
          DateTime.now(),
      status: (json['status'] ?? 'pending').toString(),
      subtotal: subtotal,
      deliveryFee: deliveryFee,
      discount: discount,
      totalAmount: totalAmount,
      paymentMethod: (json['payment_method'] ?? json['paymentMethod'] ?? 'cod')
          .toString(),
      deliveryAddress:
          (json['delivery_address'] ?? json['deliveryAddress'] ?? '')
              .toString(),
      items: parsedItems,
    );
  }

  // Get status color
  static String getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'orange';
      case 'confirmed':
        return 'blue';
      case 'delivering':
        return 'purple';
      case 'completed':
        return 'green';
      case 'cancelled':
        return 'red';
      default:
        return 'grey';
    }
  }

  // Get status display text
  static String getStatusText(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'Pending';
      case 'confirmed':
        return 'Confirmed';
      case 'delivering':
        return 'Out for Delivery';
      case 'completed':
        return 'Completed';
      case 'cancelled':
        return 'Cancelled';
      default:
        return 'Unknown';
    }
  }

  // Generate sample orders for UI demonstration
  static List<OrderModel> getSampleOrders() {
    return [
      OrderModel(
        id: 'ORD-2025-001',
        customerName: 'Juan Dela Cruz',
        orderDate: DateTime.now().subtract(const Duration(hours: 2)),
        status: 'pending',
        totalAmount: 450.00,
        paymentMethod: 'Stripe',
        deliveryAddress: '123 Main St, Barangay Poblacion, Bansalan',
        items: [
          OrderItem(
            productName: 'Fresh Tomatoes',
            quantity: 2,
            unit: 'kg',
            price: 80.00,
          ),
          OrderItem(
            productName: 'Organic Lettuce',
            quantity: 3,
            unit: 'pcs',
            price: 45.00,
          ),
          OrderItem(
            productName: 'Brown Rice',
            quantity: 5,
            unit: 'kg',
            price: 55.00,
          ),
        ],
      ),
      OrderModel(
        id: 'ORD-2025-002',
        customerName: 'Juan Dela Cruz',
        orderDate: DateTime.now().subtract(const Duration(days: 1)),
        status: 'confirmed',
        totalAmount: 680.00,
        paymentMethod: 'GCash',
        deliveryAddress: '123 Main St, Barangay Poblacion, Bansalan',
        items: [
          OrderItem(
            productName: 'Fresh Carrots',
            quantity: 3,
            unit: 'kg',
            price: 70.00,
          ),
          OrderItem(
            productName: 'Cabbage',
            quantity: 2,
            unit: 'kg',
            price: 50.00,
          ),
          OrderItem(
            productName: 'Potatoes',
            quantity: 5,
            unit: 'kg',
            price: 60.00,
          ),
        ],
      ),
      OrderModel(
        id: 'ORD-2025-003',
        customerName: 'Juan Dela Cruz',
        orderDate: DateTime.now().subtract(const Duration(days: 2)),
        status: 'delivering',
        totalAmount: 890.00,
        paymentMethod: 'Cash on Delivery',
        deliveryAddress: '123 Main St, Barangay Poblacion, Bansalan',
        items: [
          OrderItem(
            productName: 'Organic Bananas',
            quantity: 10,
            unit: 'kg',
            price: 40.00,
          ),
          OrderItem(
            productName: 'Pineapple',
            quantity: 3,
            unit: 'pcs',
            price: 80.00,
          ),
          OrderItem(
            productName: 'Mango',
            quantity: 5,
            unit: 'kg',
            price: 90.00,
          ),
        ],
      ),
      OrderModel(
        id: 'ORD-2025-004',
        customerName: 'Juan Dela Cruz',
        orderDate: DateTime.now().subtract(const Duration(days: 5)),
        status: 'completed',
        totalAmount: 1250.00,
        paymentMethod: 'Stripe',
        deliveryAddress: '123 Main St, Barangay Poblacion, Bansalan',
        items: [
          OrderItem(
            productName: 'Jasmine Rice',
            quantity: 10,
            unit: 'kg',
            price: 65.00,
          ),
          OrderItem(productName: 'Corn', quantity: 5, unit: 'kg', price: 55.00),
          OrderItem(
            productName: 'Sweet Potato',
            quantity: 8,
            unit: 'kg',
            price: 50.00,
          ),
        ],
      ),
      OrderModel(
        id: 'ORD-2025-005',
        customerName: 'Juan Dela Cruz',
        orderDate: DateTime.now().subtract(const Duration(days: 10)),
        status: 'completed',
        totalAmount: 520.00,
        paymentMethod: 'GCash',
        deliveryAddress: '123 Main St, Barangay Poblacion, Bansalan',
        items: [
          OrderItem(
            productName: 'Mushrooms',
            quantity: 1,
            unit: 'kg',
            price: 180.00,
          ),
          OrderItem(
            productName: 'Herbs Mix',
            quantity: 2,
            unit: 'bundle',
            price: 120.00,
          ),
        ],
      ),
    ];
  }
}

/// Order Item Model
/// Represents individual items within an order
class OrderItem {
  final String productName;
  final int quantity;
  final String unit;
  final double price;
  final String image;

  OrderItem({
    required this.productName,
    required this.quantity,
    required this.unit,
    required this.price,
    this.image = '',
  });

  double get subtotal => quantity * price;
}
