import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../config/app_theme.dart';
import '../../controllers/product_controller.dart';
import '../../models/order_model.dart';
import '../../models/product_model.dart';
import '../../services/admin_order_service.dart';
import '../../services/analytics_service.dart';

/// Reports Screen
/// Generate business reports for BAFMPC management
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final AdminOrderService _adminOrderService = const AdminOrderService();
  final AnalyticsService _analyticsService = const AnalyticsService();
  final ProductController _productController = ProductController();

  String _selectedPeriod = 'month'; // today, week, month, year
  String _selectedReportType = 'sales'; // sales, inventory, financial

  List<OrderModel> _orders = [];
  List<ProductModel> _products = [];
  AnalyticsData? _analytics;

  bool _loading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final analytics = await _analyticsService.getAnalytics(
        period: _selectedPeriod,
      );
      final orders = await _adminOrderService.fetchOrders();
      final products = await _productController.fetchAllProducts();
      if (!mounted) return;
      setState(() {
        _analytics = analytics;
        _orders = orders;
        _products = products;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorMessage = 'Failed to load data: $e';
      });
      _showError('Failed to load data: $e');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() {
      _errorMessage = message;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    final revenue = _analytics?.revenue.total ?? _getRevenue();
    final ordersCount = _analytics?.revenue.orderCount ?? _getOrdersCount();
    final avgOrderValue = ordersCount > 0 ? revenue / ordersCount : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports'),
        backgroundColor: AppTheme.primaryGreen,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              color: AppTheme.primaryGreen,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Business insights and reports',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  AppTheme.primaryGreen,
                                  AppTheme.primaryGreen.withValues(alpha: 0.85),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _getPeriodLabel(),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            '₱${NumberFormat('#,##0.00').format(revenue)}',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 28,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Total Revenue',
                                            style: TextStyle(
                                              color: Colors.white.withValues(
                                                alpha: 0.9,
                                              ),
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        _buildPeriodTab('Today', 'today'),
                                        const SizedBox(height: 8),
                                        _buildPeriodTab('Week', 'week'),
                                        const SizedBox(height: 8),
                                        _buildPeriodTab('Month', 'month'),
                                        const SizedBox(height: 8),
                                        _buildPeriodTab('Year', 'year'),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    _buildQuickStat(
                                      'Orders',
                                      ordersCount.toString(),
                                      Icons.receipt_long,
                                    ),
                                    _buildQuickStat(
                                      'Avg Order',
                                      '₱${NumberFormat('#,##0.00').format(avgOrderValue)}',
                                      Icons.payments,
                                    ),
                                    _buildQuickStat(
                                      'Products',
                                      _products.length.toString(),
                                      Icons.inventory_2,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          if (_errorMessage != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.red.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline,
                                    color: Colors.red,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _errorMessage!,
                                      style: const TextStyle(
                                        color: Colors.red,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  // Report Type Cards
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.assessment,
                                color: AppTheme.primaryGreen,
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Report Types',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _buildReportTypeCard(
                            'Sales Report',
                            'sales',
                            'Revenue trends, top products, and sales performance',
                            Icons.trending_up,
                            AppTheme.primaryGreen,
                            metricLabel: 'Revenue',
                            metricValue:
                                '₱${NumberFormat('#,##0').format(revenue)}',
                          ),
                          const SizedBox(height: 12),
                          _buildReportTypeCard(
                            'Inventory Report',
                            'inventory',
                            'Stock levels, valuation, and movement analysis',
                            Icons.warehouse,
                            Colors.blue,
                            metricLabel: 'Active SKUs',
                            metricValue: '${_products.length}',
                          ),
                          const SizedBox(height: 12),
                          _buildReportTypeCard(
                            'Financial Report',
                            'financial',
                            'Comprehensive financial summary and metrics',
                            Icons.account_balance,
                            Colors.purple,
                            metricLabel: 'Avg Order Value',
                            metricValue:
                                '₱${NumberFormat('#,##0').format(avgOrderValue)}',
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildPeriodTab(String label, String value) {
    final isSelected = _selectedPeriod == value;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedPeriod = value;
        });
        _loadData();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.white.withValues(alpha: 0.15)
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? Colors.white
                : Colors.white.withValues(alpha: 0.3),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildQuickStat(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 24),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.white.withValues(alpha: 0.85),
          ),
        ),
      ],
    );
  }

  Widget _buildReportTypeCard(
    String title,
    String type,
    String description,
    IconData icon,
    Color color, {
    String? metricLabel,
    String? metricValue,
  }) {
    final isSelected = _selectedReportType == type;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected ? color : Colors.grey.shade200,
          width: isSelected ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            setState(() {
              _selectedReportType = type;
            });
            _showReportDetails(type);
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        description,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (metricLabel != null && metricValue != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          metricLabel,
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          metricValue,
                          style: TextStyle(
                            fontSize: 13,
                            color: color,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: isSelected ? color : Colors.grey.shade400,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _getPeriodLabel() {
    switch (_selectedPeriod) {
      case 'today':
        return 'Today\'s Summary';
      case 'week':
        return 'This Week\'s Summary';
      case 'month':
        return 'This Month\'s Summary';
      case 'year':
        return 'This Year\'s Summary';
      default:
        return 'Summary';
    }
  }

  double _getRevenue() {
    final completedOrders = _orders
        .where((o) => o.status == 'completed')
        .toList();

    switch (_selectedPeriod) {
      case 'today':
        final now = DateTime.now();
        final today = completedOrders.where(
          (o) =>
              o.orderDate.day == now.day &&
              o.orderDate.month == now.month &&
              o.orderDate.year == now.year,
        );
        return today.fold(0.0, (sum, order) => sum + order.totalAmount);
      case 'week':
        final weekAgo = DateTime.now().subtract(const Duration(days: 7));
        final thisWeek = completedOrders.where(
          (o) => o.orderDate.isAfter(weekAgo),
        );
        return thisWeek.fold(0.0, (sum, order) => sum + order.totalAmount);
      case 'month':
        final now = DateTime.now();
        final thisMonth = completedOrders.where(
          (o) => o.orderDate.month == now.month && o.orderDate.year == now.year,
        );
        return thisMonth.fold(0.0, (sum, order) => sum + order.totalAmount);
      case 'year':
        final thisYear = completedOrders.where(
          (o) => o.orderDate.year == DateTime.now().year,
        );
        return thisYear.fold(0.0, (sum, order) => sum + order.totalAmount);
      default:
        return completedOrders.fold(
          0.0,
          (sum, order) => sum + order.totalAmount,
        );
    }
  }

  int _getOrdersCount() {
    switch (_selectedPeriod) {
      case 'today':
        final now = DateTime.now();
        return _orders
            .where(
              (o) =>
                  o.orderDate.day == now.day &&
                  o.orderDate.month == now.month &&
                  o.orderDate.year == now.year,
            )
            .length;
      case 'week':
        final weekAgo = DateTime.now().subtract(const Duration(days: 7));
        return _orders.where((o) => o.orderDate.isAfter(weekAgo)).length;
      case 'month':
        final now = DateTime.now();
        return _orders
            .where(
              (o) =>
                  o.orderDate.month == now.month &&
                  o.orderDate.year == now.year,
            )
            .length;
      case 'year':
        return _orders
            .where((o) => o.orderDate.year == DateTime.now().year)
            .length;
      default:
        return _orders.length;
    }
  }

  void _showReportDetails(String type) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) {
          return Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Expanded(child: _buildReportContent(type, scrollController)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildReportContent(String type, ScrollController scrollController) {
    switch (type) {
      case 'sales':
        return _buildSalesReport(scrollController);
      case 'inventory':
        return _buildInventoryReport(scrollController);
      case 'financial':
        return _buildFinancialReport(scrollController);
      default:
        return const SizedBox();
    }
  }

  Widget _buildSalesReport(ScrollController scrollController) {
    final completedOrders = _orders
        .where((o) => o.status == 'completed')
        .toList();

    // Calculate top products
    Map<String, double> productRevenue = {};
    for (var order in completedOrders) {
      for (var item in order.items) {
        productRevenue[item.productName] =
            (productRevenue[item.productName] ?? 0) +
            (item.price * item.quantity);
      }
    }

    final topProducts = productRevenue.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Sales Report',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          _getPeriodLabel(),
          style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 24),

        // Revenue Summary
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppTheme.primaryGreen,
                AppTheme.primaryGreen.withValues(alpha: 0.8),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              const Text(
                'Total Revenue',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 8),
              Text(
                '₱${NumberFormat('#,##0.00').format(_getRevenue())}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      const Text(
                        'Orders',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _getOrdersCount().toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    children: [
                      const Text(
                        'Avg Order',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '₱${NumberFormat('#,##0').format(_getOrdersCount() > 0 ? _getRevenue() / _getOrdersCount() : 0)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // Top Products
        const Text(
          'Top Selling Products',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),

        ...topProducts.take(5).map((entry) {
          final index = topProducts.indexOf(entry);
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Text(
                      '#${index + 1}',
                      style: const TextStyle(
                        color: AppTheme.primaryGreen,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.key,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Revenue: ₱${NumberFormat('#,##0.00').format(entry.value)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildInventoryReport(ScrollController scrollController) {
    final totalValue = _products.fold(
      0.0,
      (sum, p) => sum + (p.price * p.stock),
    );
    final lowStock = _products.where((p) => p.isLowStock).length;
    final outOfStock = _products.where((p) => p.stock == 0).length;

    // Category breakdown
    Map<String, int> categoryCount = {};
    Map<String, double> categoryValue = {};
    for (var product in _products) {
      categoryCount[product.category] =
          (categoryCount[product.category] ?? 0) + 1;
      categoryValue[product.category] =
          (categoryValue[product.category] ?? 0) +
          (product.price * product.stock);
    }

    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Inventory Report',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          'Current Stock Summary',
          style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 24),

        // Inventory Value
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.blue, Colors.blue.withValues(alpha: 0.8)],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              const Text(
                'Total Inventory Value',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 8),
              Text(
                '₱${NumberFormat('#,##0.00').format(totalValue)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      const Text(
                        'Low Stock',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        lowStock.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    children: [
                      const Text(
                        'Out of Stock',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        outOfStock.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // Category Breakdown
        const Text(
          'Stock by Category',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),

        ...categoryCount.entries.map((entry) {
          final value = categoryValue[entry.key] ?? 0;
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.category,
                    color: AppTheme.primaryGreen,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.key,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${entry.value} products • ₱${NumberFormat('#,##0.00').format(value)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildFinancialReport(ScrollController scrollController) {
    final revenue = _getRevenue();
    final orders = _getOrdersCount();
    final inventoryValue = _products.fold(
      0.0,
      (sum, p) => sum + (p.price * p.stock),
    );

    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Financial Report',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          _getPeriodLabel(),
          style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 24),

        // Financial Summary
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.purple, Colors.purple.withValues(alpha: 0.8)],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              const Text(
                'Total Revenue',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 8),
              Text(
                '₱${NumberFormat('#,##0.00').format(revenue)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Financial Metrics
        _buildFinancialMetric(
          'Inventory Value',
          '₱${NumberFormat('#,##0.00').format(inventoryValue)}',
          Icons.inventory_2,
          Colors.blue,
        ),
        const SizedBox(height: 12),
        _buildFinancialMetric(
          'Average Order Value',
          '₱${NumberFormat('#,##0.00').format(orders > 0 ? revenue / orders : 0)}',
          Icons.shopping_cart,
          Colors.green,
        ),
        const SizedBox(height: 12),
        _buildFinancialMetric(
          'Total Orders',
          orders.toString(),
          Icons.receipt_long,
          Colors.orange,
        ),
        const SizedBox(height: 12),
        _buildFinancialMetric(
          'Total Products',
          _products.length.toString(),
          Icons.inventory,
          Colors.teal,
        ),
      ],
    );
  }

  Widget _buildFinancialMetric(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
