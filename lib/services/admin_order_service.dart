import '../data/order_db.dart';
import '../models/order_model.dart';
import 'order_service.dart';

class AdminOrderService {
  const AdminOrderService();

  Future<List<OrderModel>> fetchOrders({String? status}) async {
    final orders = await const OrderService().getOrders();
    if (status == null || status.isEmpty) return orders;
    return orders
        .where((o) => o.status.toLowerCase() == status.toLowerCase())
        .toList();
  }

  Future<bool> updateOrderStatus({
    required String orderId,
    required String status,
  }) async {
    final rows = await OrderDb.updateOrderStatus(
      orderId: orderId,
      status: status,
    );
    return rows > 0;
  }
}
