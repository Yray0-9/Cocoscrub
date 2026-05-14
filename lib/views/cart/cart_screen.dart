import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../config/app_theme.dart';
import 'checkout_screen.dart';
import '../../services/cart_service.dart' as svc;
import '../../services/session_manager.dart';

/// Price formatter helper - adds comma separators for readability
class _PriceFormatter {
  static String format(double amount) {
    return NumberFormat('#,##0.00', 'en_US').format(amount);
  }
}

/// Cart Item Model
class CartItem {
  final String id;
  final String productName;
  final double price;
  int quantity;
  final String image;
  final String unit;

  CartItem({
    required this.id,
    required this.productName,
    required this.price,
    required this.quantity,
    required this.image,
    required this.unit,
  });
}

/// Shopping Cart Screen
/// Display items added to cart, allow quantity changes, show total
class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  List<svc.CartItem> _cartItems = [];
  svc.CartTotals _totals = const svc.CartTotals(itemCount: 0, subtotal: 0.0);

  double get _subtotal => _totals.subtotal;
  double get _discount => _totals.discount;
  double get _deliveryFee => _totals.shipping;
  double get _total => _totals.total;

  Future<void> _updateQuantity(int index, int newQuantity) async {
    final id = _cartItems[index].productId;
    await svc.CartService().updateQty(productId: id, qty: newQuantity);
    await _reloadCart();
  }

  Future<void> _removeItem(int index) async {
    final id = _cartItems[index].productId;
    await svc.CartService().removeItem(id);
    await _reloadCart();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Item removed from cart'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _reloadCart() async {
    final items = await svc.CartService().getItems();
    final isPremium = await SessionManager.getIsPremium();
    final totals = await svc.CartService().getTotals(isPremium: isPremium);
    setState(() {
      _cartItems = items;
      _totals = totals;
    });
  }

  @override
  void initState() {
    super.initState();
    _reloadCart();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cocoscrubCream,
      appBar: AppBar(
        title: const Text('Shopping Cart'),
        backgroundColor: AppTheme.cocoscrubButtonGreen,
        foregroundColor: Colors.white,
        actions: [
          if (_cartItems.isNotEmpty)
            TextButton(
              onPressed: () async {
                await svc.CartService().clearCart();
                await _reloadCart();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Cart cleared'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
              child: const Text(
                'Clear All',
                style: TextStyle(color: Colors.white),
              ),
            ),
        ],
      ),
      body: _cartItems.isEmpty ? _buildEmptyCart() : _buildCartContent(),
      bottomNavigationBar: _cartItems.isEmpty ? null : _buildBottomBar(),
    );
  }

  Widget _buildEmptyCart() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.cocoscrubButtonGreen.withValues(alpha: 0.1),
            ),
            child: Icon(
              Icons.shopping_cart_outlined,
              size: 80,
              color: AppTheme.cocoscrubButtonGreen,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Your cart is empty',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Start shopping to add items',
            style: TextStyle(fontSize: 14, color: AppTheme.textLight),
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
            },
            icon: const Icon(Icons.shopping_basket),
            label: const Text('Browse Products'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.cocoscrubButtonGreen,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCartContent() {
    return Column(
      children: [
        // Cart Items List
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _cartItems.length,
            itemBuilder: (context, index) {
              return _buildCartItemCard(_cartItems[index], index);
            },
          ),
        ),

        // Order Summary
        _buildOrderSummary(),
      ],
    );
  }

  Widget _buildCartItemCard(svc.CartItem item, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product Image
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(12),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: _buildImage(item.image),
              ),
            ),

            const SizedBox(width: 12),

            // Product Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          item.name,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.cocoscrubTextBrown,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.red.shade50,
                        ),
                        child: IconButton(
                          icon: Icon(
                            Icons.close,
                            size: 18,
                            color: Colors.red.shade600,
                          ),
                          onPressed: () => _removeItem(index),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 32,
                            minHeight: 32,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 6),

                  Text(
                    '₱${_PriceFormatter.format(item.price)}',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppTheme.cocoscrubButtonGreen,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Quantity Controls
                      Container(
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: AppTheme.cocoscrubButtonGreen.withValues(
                              alpha: 0.3,
                            ),
                            width: 1,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            InkWell(
                              onTap: () {
                                if (item.qty > 1) {
                                  _updateQuantity(index, item.qty - 1);
                                }
                              },
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                child: Icon(
                                  Icons.remove,
                                  size: 16,
                                  color: AppTheme.cocoscrubButtonGreen,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              child: Text(
                                '${item.qty}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () {
                                _updateQuantity(index, item.qty + 1);
                              },
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                child: Icon(
                                  Icons.add,
                                  size: 16,
                                  color: AppTheme.cocoscrubButtonGreen,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Item Total
                      Text(
                        '₱${_PriceFormatter.format(item.price * item.qty)}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.cocoscrubButtonGreen,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderSummary() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Order Summary',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.cocoscrubTextBrown,
            ),
          ),

          const SizedBox(height: 16),

          _buildSummaryRow('Subtotal', _subtotal),
          if (_discount > 0) ...[
            const SizedBox(height: 10),
            _buildSummaryRow(
              'Premium Discount (15%)',
              -_discount,
              isDiscount: true,
            ),
          ],
          const SizedBox(height: 10),
          _buildSummaryRow('Delivery Fee', _deliveryFee),

          const SizedBox(height: 14),

          Divider(color: Colors.grey.shade300),

          const SizedBox(height: 14),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.cocoscrubTextBrown,
                ),
              ),
              Text(
                '₱${_PriceFormatter.format(_total)}',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.cocoscrubButtonGreen,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(
    String label,
    double amount, {
    bool isDiscount = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey.shade700,
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          '₱${_PriceFormatter.format(amount.abs())}',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: isDiscount ? Colors.green : AppTheme.cocoscrubTextBrown,
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: ElevatedButton(
          onPressed: () async {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => CheckoutScreen(totalAmount: _total),
              ),
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.cocoscrubButtonGreen,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text(
            'Proceed to Checkout',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }

  Widget _buildImage(String image) {
    if (image.isEmpty) {
      return _placeholderImage();
    }

    final isUrl = image.startsWith('http://') || image.startsWith('https://');
    if (isUrl) {
      return Image.network(
        image,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => _placeholderImage(),
      );
    }

    final dataPart = image.startsWith('data:image')
        ? image.split(',').last
        : image;
    try {
      final Uint8List bytes = base64Decode(dataPart);
      return Image.memory(
        bytes,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => _placeholderImage(),
      );
    } catch (_) {
      return _placeholderImage();
    }
  }

  Widget _placeholderImage() {
    return Center(
      child: Icon(Icons.shopping_basket, size: 32, color: Colors.grey[400]),
    );
  }
}
