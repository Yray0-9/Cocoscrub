import '../models/order_model.dart';
import '../services/order_service.dart';
import '../services/session_manager.dart';

/// Order Controller
/// Handles business logic for orders
class OrderController {
  Future<List<OrderModel>> getAllOrders() async {
    final svc = const OrderService();
    // Admin dashboard should show real data only
    return await svc.getOrders(userId: null);
  }

  Future<List<OrderModel>> getUserOrders() async {
    final user = await SessionManager.getUser();
    if (user == null) return [];
    final svc = const OrderService();
    return await svc.getOrders(userId: user.id.toString());
  }

  Future<OrderModel?> getOrderById(String id) async {
    final orders = await getAllOrders();
    try {
      return orders.firstWhere((order) => order.id == id);
    } catch (e) {
      return null;
    }
  }

  Future<List<OrderModel>> getOrdersByStatus(String status) async {
    final orders = await getAllOrders();
    return orders
        .where((order) => order.status.toLowerCase() == status.toLowerCase())
        .toList();
  }

  Future<List<OrderModel>> getPendingOrders() {
    return getOrdersByStatus('pending');
  }

  Future<List<OrderModel>> getCompletedOrders() {
    return getOrdersByStatus('completed');
  }

  Future<List<OrderModel>> getActiveOrders() async {
    final orders = await getAllOrders();
    return orders
        .where(
          (order) =>
              order.status.toLowerCase() != 'completed' &&
              order.status.toLowerCase() != 'cancelled',
        )
        .toList();
  }

  Future<List<OrderModel>> filterByStatus(String status) {
    return getOrdersByStatus(status);
  }

  Future<Map<String, int>> getOrderStats() async {
    final orders = await getAllOrders();
    return {
      'pending': orders
          .where((o) => o.status.toLowerCase() == 'pending')
          .length,
      'confirmed': orders
          .where((o) => o.status.toLowerCase() == 'confirmed')
          .length,
      'delivering': orders
          .where((o) => o.status.toLowerCase() == 'delivering')
          .length,
      'completed': orders
          .where((o) => o.status.toLowerCase() == 'completed')
          .length,
      'cancelled': orders
          .where((o) => o.status.toLowerCase() == 'cancelled')
          .length,
    };
  }

  Future<double> calculateTotalSpent() async {
    final orders = await getAllOrders();
    return orders.fold<double>(0.0, (sum, order) => sum + order.totalAmount);
  }

  Future<int> getOrderCount() async {
    return (await getAllOrders()).length;
  }
}
