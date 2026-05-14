import 'dart:convert';
import '../data/order_db.dart';
import '../data/product_db.dart';

class AnalyticsService {
  const AnalyticsService();

  Future<AnalyticsData> getAnalytics({String period = 'all'}) async {
    final now = DateTime.now();
    final normalizedPeriod = _normalizePeriod(period);

    final orderRows = await OrderDb.getOrders();
    final orders = orderRows.map(_AnalyticsOrder.fromRow).toList();

    final productRows = await ProductDB.getAll();
    final categoryByProductId = <String, String>{};
    for (final row in productRows) {
      final id = (row['id'] ?? '').toString();
      if (id.isEmpty) continue;
      categoryByProductId[id] = (row['category'] ?? '').toString();
    }

    final filtered = _filterByPeriod(orders, normalizedPeriod, now);
    final previous = _previousPeriodOrders(orders, normalizedPeriod, now);

    final totalRevenue = filtered.fold<double>(0.0, (sum, o) => sum + o.total);
    final totalProductsRevenue = filtered.fold<double>(
      0.0,
      (sum, o) => sum + o.subtotal,
    );
    final totalDeliveryRevenue = filtered.fold<double>(
      0.0,
      (sum, o) => sum + o.deliveryFee,
    );

    final todayOrders = _filterByPeriod(orders, 'today', now);
    final monthOrders = _filterByPeriod(orders, 'month', now);

    final revenue = RevenueMetrics(
      orderCount: filtered.length,
      total: totalRevenue,
      avgOrderValue: filtered.isEmpty ? 0.0 : (totalRevenue / filtered.length),
      products: totalProductsRevenue,
      delivery: totalDeliveryRevenue,
      today: todayOrders.fold<double>(0.0, (sum, o) => sum + o.total),
      month: monthOrders.fold<double>(0.0, (sum, o) => sum + o.total),
    );

    final salesByDay = _buildSalesByDay(filtered);
    final topProducts = _buildTopProducts(filtered);
    final categories = _buildCategoryPerformance(filtered, categoryByProductId);
    final orderStatus = _buildOrderStatus(filtered);
    final customerStats = _buildCustomerStats(filtered);
    final paymentMethods = _buildPaymentMethods(filtered);
    final growth = _buildGrowth(filtered, previous);

    return AnalyticsData(
      period: normalizedPeriod,
      revenue: revenue,
      salesByDay: salesByDay,
      topProducts: topProducts,
      categories: categories,
      orderStatus: orderStatus,
      customerStats: customerStats,
      paymentMethods: paymentMethods,
      growth: growth,
    );
  }

  String _normalizePeriod(String period) {
    switch (period.toLowerCase()) {
      case 'today':
      case 'week':
      case 'month':
      case 'year':
      case 'all':
        return period.toLowerCase();
      default:
        return 'all';
    }
  }

  List<_AnalyticsOrder> _filterByPeriod(
    List<_AnalyticsOrder> orders,
    String period,
    DateTime now,
  ) {
    if (period == 'all') return orders;

    final startToday = DateTime(now.year, now.month, now.day);
    return orders.where((order) {
      final d = order.createdAt;
      switch (period) {
        case 'today':
          return d.year == now.year && d.month == now.month && d.day == now.day;
        case 'week':
          final start = startToday.subtract(const Duration(days: 6));
          return !d.isBefore(start);
        case 'month':
          return d.year == now.year && d.month == now.month;
        case 'year':
          return d.year == now.year;
        default:
          return true;
      }
    }).toList();
  }

  List<_AnalyticsOrder> _previousPeriodOrders(
    List<_AnalyticsOrder> orders,
    String period,
    DateTime now,
  ) {
    final startToday = DateTime(now.year, now.month, now.day);

    switch (period) {
      case 'today':
        final prev = startToday.subtract(const Duration(days: 1));
        return orders
            .where(
              (o) =>
                  o.createdAt.year == prev.year &&
                  o.createdAt.month == prev.month &&
                  o.createdAt.day == prev.day,
            )
            .toList();
      case 'week':
        final currentStart = startToday.subtract(const Duration(days: 6));
        final previousStart = currentStart.subtract(const Duration(days: 7));
        return orders
            .where(
              (o) =>
                  !o.createdAt.isBefore(previousStart) &&
                  o.createdAt.isBefore(currentStart),
            )
            .toList();
      case 'month':
        final previousMonth = DateTime(now.year, now.month - 1, 1);
        return orders
            .where(
              (o) =>
                  o.createdAt.year == previousMonth.year &&
                  o.createdAt.month == previousMonth.month,
            )
            .toList();
      case 'year':
        final prevYear = now.year - 1;
        return orders.where((o) => o.createdAt.year == prevYear).toList();
      default:
        return const [];
    }
  }

  List<SalesByDay> _buildSalesByDay(List<_AnalyticsOrder> orders) {
    final grouped = <String, Map<String, dynamic>>{};
    for (final order in orders) {
      final d = order.createdAt;
      final key =
          '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      final current =
          grouped[key] ?? <String, dynamic>{'orders': 0, 'revenue': 0.0};
      grouped[key] = {
        'orders': (current['orders'] as int) + 1,
        'revenue': (current['revenue'] as double) + order.total,
      };
    }

    final keys = grouped.keys.toList()..sort();
    return keys
        .map(
          (k) => SalesByDay(
            date: k,
            orders: grouped[k]!['orders'] as int,
            revenue: grouped[k]!['revenue'] as double,
          ),
        )
        .toList();
  }

  List<TopProduct> _buildTopProducts(List<_AnalyticsOrder> orders) {
    final agg = <String, _TopProductAgg>{};

    for (final order in orders) {
      for (final item in order.items) {
        final key = item.productId.isNotEmpty
            ? item.productId
            : item.name.toLowerCase();
        final entry = agg.putIfAbsent(
          key,
          () => _TopProductAgg(name: item.name, image: item.image),
        );
        entry.qty += item.qty;
        entry.revenue += item.price * item.qty;
        entry.orderIds.add(order.id);
      }
    }

    final list = agg.values
        .map(
          (e) => TopProduct(
            name: e.name,
            image: e.image,
            price: e.qty == 0 ? 0.0 : e.revenue / e.qty,
            qty: e.qty,
            orders: e.orderIds.length,
          ),
        )
        .toList();
    list.sort((a, b) => b.qty.compareTo(a.qty));
    return list;
  }

  List<CategoryPerformance> _buildCategoryPerformance(
    List<_AnalyticsOrder> orders,
    Map<String, String> categoryByProductId,
  ) {
    final agg = <String, _CategoryAgg>{};

    for (final order in orders) {
      for (final item in order.items) {
        final category =
            categoryByProductId[item.productId]?.trim().isNotEmpty == true
            ? categoryByProductId[item.productId]!.trim()
            : 'Uncategorized';
        final entry = agg.putIfAbsent(category, () => _CategoryAgg());
        entry.orderCount += item.qty;
        entry.revenue += item.price * item.qty;
      }
    }

    final list = agg.entries
        .map(
          (e) => CategoryPerformance(
            name: e.key,
            orderCount: e.value.orderCount,
            revenue: e.value.revenue,
          ),
        )
        .toList();
    list.sort((a, b) => b.revenue.compareTo(a.revenue));
    return list;
  }

  Map<String, OrderStatusData> _buildOrderStatus(List<_AnalyticsOrder> orders) {
    final agg = <String, _StatusAgg>{};

    for (final order in orders) {
      final key = order.status.toLowerCase();
      final entry = agg.putIfAbsent(key, () => _StatusAgg());
      entry.count += 1;
      entry.revenue += order.total;
    }

    final out = <String, OrderStatusData>{};
    for (final entry in agg.entries) {
      out[entry.key] = OrderStatusData(
        count: entry.value.count,
        revenue: entry.value.revenue,
      );
    }
    return out;
  }

  CustomerStats _buildCustomerStats(List<_AnalyticsOrder> orders) {
    final names = orders
        .map((o) => o.customerName.trim().toLowerCase())
        .where((n) => n.isNotEmpty)
        .toSet();
    final unique = names.length;
    return CustomerStats(
      uniqueCustomers: unique,
      avgOrdersPerCustomer: unique == 0 ? 0.0 : orders.length / unique,
    );
  }

  List<PaymentMethodData> _buildPaymentMethods(List<_AnalyticsOrder> orders) {
    final agg = <String, _StatusAgg>{};

    for (final order in orders) {
      final key = order.paymentMethod.trim().isEmpty
          ? 'cod'
          : order.paymentMethod.trim().toLowerCase();
      final entry = agg.putIfAbsent(key, () => _StatusAgg());
      entry.count += 1;
      entry.revenue += order.total;
    }

    final list = agg.entries
        .map(
          (e) => PaymentMethodData(
            method: e.key,
            count: e.value.count,
            revenue: e.value.revenue,
          ),
        )
        .toList();
    list.sort((a, b) => b.count.compareTo(a.count));
    return list;
  }

  GrowthData _buildGrowth(
    List<_AnalyticsOrder> current,
    List<_AnalyticsOrder> previous,
  ) {
    final currentRevenue = current.fold<double>(0.0, (sum, o) => sum + o.total);
    final previousRevenue = previous.fold<double>(
      0.0,
      (sum, o) => sum + o.total,
    );

    final revenueGrowth = _percentGrowth(currentRevenue, previousRevenue);
    final ordersGrowth = _percentGrowth(
      current.length.toDouble(),
      previous.length.toDouble(),
    );

    return GrowthData(revenue: revenueGrowth, orders: ordersGrowth);
  }

  double _percentGrowth(double current, double previous) {
    if (previous == 0) {
      return current == 0 ? 0 : 100;
    }
    return ((current - previous) / previous) * 100;
  }
}

class _AnalyticsOrder {
  final String id;
  final String customerName;
  final String paymentMethod;
  final String status;
  final double subtotal;
  final double deliveryFee;
  final double total;
  final DateTime createdAt;
  final List<_AnalyticsOrderItem> items;

  const _AnalyticsOrder({
    required this.id,
    required this.customerName,
    required this.paymentMethod,
    required this.status,
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
    required this.createdAt,
    required this.items,
  });

  factory _AnalyticsOrder.fromRow(Map<String, dynamic> row) {
    final createdAtRaw = row['created_at'];
    DateTime createdAt = DateTime.now();
    if (createdAtRaw is num) {
      createdAt = DateTime.fromMillisecondsSinceEpoch(createdAtRaw.toInt());
    } else if (createdAtRaw != null) {
      createdAt = DateTime.tryParse(createdAtRaw.toString()) ?? createdAt;
    }

    final items = <_AnalyticsOrderItem>[];
    try {
      final decoded = json.decode((row['items_json'] ?? '[]').toString());
      if (decoded is List) {
        for (final raw in decoded) {
          if (raw is! Map) continue;
          final m = raw.cast<String, dynamic>();
          final qtyRaw = m['qty'] ?? m['quantity'] ?? 1;
          final priceRaw = m['price'] ?? 0;
          items.add(
            _AnalyticsOrderItem(
              productId: (m['productId'] ?? m['product_id'] ?? '').toString(),
              name: (m['name'] ?? m['productName'] ?? 'Unknown Product')
                  .toString(),
              qty: qtyRaw is num
                  ? qtyRaw.toInt()
                  : int.tryParse('$qtyRaw') ?? 1,
              price: priceRaw is num
                  ? priceRaw.toDouble()
                  : double.tryParse('$priceRaw') ?? 0.0,
              image: (m['image'] ?? '').toString(),
            ),
          );
        }
      }
    } catch (_) {
      // Keep analytics resilient if one record is malformed.
    }

    final subtotalRaw = row['subtotal'];
    final deliveryRaw = row['delivery_fee'];
    final totalRaw = row['total'];

    return _AnalyticsOrder(
      id: (row['id'] ?? '').toString(),
      customerName: (row['customer_name'] ?? '').toString(),
      paymentMethod: (row['payment_method'] ?? 'cod').toString(),
      status: (row['status'] ?? 'pending').toString(),
      subtotal: subtotalRaw is num
          ? subtotalRaw.toDouble()
          : double.tryParse(subtotalRaw?.toString() ?? '') ?? 0.0,
      deliveryFee: deliveryRaw is num
          ? deliveryRaw.toDouble()
          : double.tryParse(deliveryRaw?.toString() ?? '') ?? 0.0,
      total: totalRaw is num
          ? totalRaw.toDouble()
          : double.tryParse(totalRaw?.toString() ?? '') ?? 0.0,
      createdAt: createdAt,
      items: items,
    );
  }
}

class _AnalyticsOrderItem {
  final String productId;
  final String name;
  final int qty;
  final double price;
  final String image;

  const _AnalyticsOrderItem({
    required this.productId,
    required this.name,
    required this.qty,
    required this.price,
    required this.image,
  });
}

class _TopProductAgg {
  final String name;
  final String image;
  int qty = 0;
  double revenue = 0;
  final Set<String> orderIds = <String>{};

  _TopProductAgg({required this.name, required this.image});
}

class _CategoryAgg {
  int orderCount = 0;
  double revenue = 0;
}

class _StatusAgg {
  int count = 0;
  double revenue = 0;
}

class AnalyticsData {
  final String period;
  final RevenueMetrics revenue;
  final List<SalesByDay> salesByDay;
  final List<TopProduct> topProducts;
  final List<CategoryPerformance> categories;
  final Map<String, OrderStatusData> orderStatus;
  final CustomerStats customerStats;
  final List<PaymentMethodData> paymentMethods;
  final GrowthData growth;

  AnalyticsData({
    required this.period,
    required this.revenue,
    required this.salesByDay,
    required this.topProducts,
    required this.categories,
    required this.orderStatus,
    required this.customerStats,
    required this.paymentMethods,
    required this.growth,
  });

  factory AnalyticsData.fromJson(
    Map<String, dynamic> json, {
    OrderStats? orderStats,
  }) {
    final revenueJson =
        (json['revenue'] as Map?)?.cast<String, dynamic>() ?? {};
    final revenue = RevenueMetrics.fromJson(revenueJson).applyStats(orderStats);

    final statusMap = <String, OrderStatusData>{};
    final rawStatus = json['order_status'];
    if (rawStatus is Map) {
      rawStatus.forEach((key, value) {
        if (value is Map) {
          statusMap[key.toString()] = OrderStatusData.fromJson(
            value.cast<String, dynamic>(),
          );
        }
      });
    }

    return AnalyticsData(
      period: (json['period'] ?? 'all').toString(),
      revenue: revenue,
      salesByDay: ((json['sales_by_day'] as List?) ?? [])
          .whereType<Map>()
          .map((e) => SalesByDay.fromJson(e.cast<String, dynamic>()))
          .toList(),
      topProducts: ((json['top_products'] as List?) ?? [])
          .whereType<Map>()
          .map((e) => TopProduct.fromJson(e.cast<String, dynamic>()))
          .toList(),
      categories: ((json['categories'] as List?) ?? [])
          .whereType<Map>()
          .map((e) => CategoryPerformance.fromJson(e.cast<String, dynamic>()))
          .toList(),
      orderStatus: statusMap,
      customerStats: CustomerStats.fromJson(
        (json['customer_stats'] as Map?)?.cast<String, dynamic>() ??
            <String, dynamic>{},
      ),
      paymentMethods: ((json['payment_methods'] as List?) ?? [])
          .whereType<Map>()
          .map((e) => PaymentMethodData.fromJson(e.cast<String, dynamic>()))
          .toList(),
      growth: GrowthData.fromJson(
        (json['growth'] as Map?)?.cast<String, dynamic>() ?? {},
      ),
    );
  }
}

class RevenueMetrics {
  final int orderCount;
  final double total;
  final double avgOrderValue;
  final double products;
  final double delivery;
  final double today;
  final double month;

  RevenueMetrics({
    required this.orderCount,
    required this.total,
    required this.avgOrderValue,
    required this.products,
    required this.delivery,
    this.today = 0,
    this.month = 0,
  });

  factory RevenueMetrics.fromJson(Map<String, dynamic> json) {
    return RevenueMetrics(
      orderCount: (json['total_orders'] ?? 0) is int
          ? json['total_orders'] as int
          : int.tryParse(json['total_orders'].toString()) ?? 0,
      total: _toDouble(json['total_revenue']),
      avgOrderValue: _toDouble(json['avg_order_value']),
      products: _toDouble(json['products_revenue']),
      delivery: _toDouble(json['delivery_revenue']),
    );
  }

  RevenueMetrics copyWith({
    int? orderCount,
    double? total,
    double? avgOrderValue,
    double? products,
    double? delivery,
    double? today,
    double? month,
  }) {
    return RevenueMetrics(
      orderCount: orderCount ?? this.orderCount,
      total: total ?? this.total,
      avgOrderValue: avgOrderValue ?? this.avgOrderValue,
      products: products ?? this.products,
      delivery: delivery ?? this.delivery,
      today: today ?? this.today,
      month: month ?? this.month,
    );
  }

  RevenueMetrics applyStats(OrderStats? stats) {
    if (stats == null) return this;
    return copyWith(
      today: stats.todayRevenue,
      month: stats.monthRevenue,
      // Use stats totals when analytics totals are missing
      orderCount: orderCount == 0 ? stats.totalOrders : orderCount,
      total: total == 0 ? stats.totalRevenue : total,
    );
  }
}

class SalesByDay {
  final String date;
  final int orders;
  final double revenue;

  SalesByDay({required this.date, required this.orders, required this.revenue});

  factory SalesByDay.fromJson(Map<String, dynamic> json) {
    return SalesByDay(
      date: (json['date'] ?? '').toString(),
      orders: (json['orders'] ?? 0) is int
          ? json['orders'] as int
          : int.tryParse(json['orders'].toString()) ?? 0,
      revenue: _toDouble(json['revenue']),
    );
  }
}

class TopProduct {
  final String name;
  final String image;
  final double price;
  final int qty;
  final int orders;

  TopProduct({
    required this.name,
    required this.image,
    required this.price,
    required this.qty,
    required this.orders,
  });

  factory TopProduct.fromJson(Map<String, dynamic> json) {
    return TopProduct(
      name: (json['name'] ?? 'Unknown').toString(),
      image: (json['image'] ?? '').toString(),
      price: _toDouble(json['price']),
      qty: (json['qty'] ?? 0) is int
          ? json['qty'] as int
          : int.tryParse(json['qty'].toString()) ?? 0,
      orders: (json['orders'] ?? 0) is int
          ? json['orders'] as int
          : int.tryParse(json['orders'].toString()) ?? 0,
    );
  }
}

class CategoryPerformance {
  final String name;
  final int orderCount;
  final double revenue;

  CategoryPerformance({
    required this.name,
    required this.orderCount,
    required this.revenue,
  });

  factory CategoryPerformance.fromJson(Map<String, dynamic> json) {
    return CategoryPerformance(
      name: (json['name'] ?? 'Category').toString(),
      orderCount: (json['order_count'] ?? 0) is int
          ? json['order_count'] as int
          : int.tryParse(json['order_count'].toString()) ?? 0,
      revenue: _toDouble(json['revenue']),
    );
  }
}

class OrderStatusData {
  final int count;
  final double revenue;

  OrderStatusData({required this.count, required this.revenue});

  factory OrderStatusData.fromJson(Map<String, dynamic> json) {
    return OrderStatusData(
      count: (json['count'] ?? 0) is int
          ? json['count'] as int
          : int.tryParse(json['count'].toString()) ?? 0,
      revenue: _toDouble(json['revenue']),
    );
  }
}

class CustomerStats {
  final int uniqueCustomers;
  final double avgOrdersPerCustomer;

  CustomerStats({
    required this.uniqueCustomers,
    required this.avgOrdersPerCustomer,
  });

  factory CustomerStats.fromJson(Map<String, dynamic> json) {
    return CustomerStats(
      uniqueCustomers: (json['unique_customers'] ?? 0) is int
          ? json['unique_customers'] as int
          : int.tryParse(json['unique_customers'].toString()) ?? 0,
      avgOrdersPerCustomer: _toDouble(json['avg_orders_per_customer']),
    );
  }
}

class PaymentMethodData {
  final String method;
  final int count;
  final double revenue;

  PaymentMethodData({
    required this.method,
    required this.count,
    required this.revenue,
  });

  factory PaymentMethodData.fromJson(Map<String, dynamic> json) {
    return PaymentMethodData(
      method: (json['method'] ?? '').toString(),
      count: (json['count'] ?? 0) is int
          ? json['count'] as int
          : int.tryParse(json['count'].toString()) ?? 0,
      revenue: _toDouble(json['revenue']),
    );
  }
}

class GrowthData {
  final double revenue;
  final double orders;

  GrowthData({required this.revenue, required this.orders});

  factory GrowthData.fromJson(Map<String, dynamic> json) {
    return GrowthData(
      revenue: _toDouble(json['revenue']),
      orders: _toDouble(json['orders']),
    );
  }
}

class OrderStats {
  final int totalOrders;
  final double totalRevenue;
  final int todayOrders;
  final double todayRevenue;
  final int monthOrders;
  final double monthRevenue;

  OrderStats({
    required this.totalOrders,
    required this.totalRevenue,
    required this.todayOrders,
    required this.todayRevenue,
    required this.monthOrders,
    required this.monthRevenue,
  });

  factory OrderStats.fromJson(Map<String, dynamic> json) {
    final today = (json['today'] as Map?)?.cast<String, dynamic>() ?? {};
    final month = (json['month'] as Map?)?.cast<String, dynamic>() ?? {};
    return OrderStats(
      totalOrders: (json['total_orders'] ?? 0) is int
          ? json['total_orders'] as int
          : int.tryParse(json['total_orders'].toString()) ?? 0,
      totalRevenue: _toDouble(json['total_revenue']),
      todayOrders: (today['orders'] ?? 0) is int
          ? today['orders'] as int
          : int.tryParse(today['orders'].toString()) ?? 0,
      todayRevenue: _toDouble(today['revenue']),
      monthOrders: (month['orders'] ?? 0) is int
          ? month['orders'] as int
          : int.tryParse(month['orders'].toString()) ?? 0,
      monthRevenue: _toDouble(month['revenue']),
    );
  }
}

double _toDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}
