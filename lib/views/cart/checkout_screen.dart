import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../services/cart_service.dart' as cart;
import '../../services/session_manager.dart';
import '../../services/order_service.dart';

/// Checkout Screen
/// Customer enters delivery details and confirms order
class CheckoutScreen extends StatefulWidget {
  final double totalAmount;

  const CheckoutScreen({super.key, required this.totalAmount});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();

  String _paymentMethod = 'cod';
  bool _isProcessing = false;
  bool _loadingProfile = true;
  cart.CartTotals? _cartTotals;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _prefillFromSession();
    _loadCartTotals();
  }

  Future<void> _loadCartTotals() async {
    final isPremium = await SessionManager.getIsPremium();
    final totals = await cart.CartService().getTotals(isPremium: isPremium);
    if (!mounted) return;
    setState(() => _cartTotals = totals);
  }

  Future<void> _prefillFromSession() async {
    final user = await SessionManager.getUser();
    if (user != null) {
      _nameController.text = user.name;
      _phoneController.text = user.phone;
      _addressController.text = user.defaultAddress;
    }
    if (!mounted) return;
    setState(() => _loadingProfile = false);
  }

  Future<void> _processOrder() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isProcessing = true);
      try {
        final user = await SessionManager.getUser();
        final items = await cart.CartService().getItems();
        final isPremium = await SessionManager.getIsPremium();
        final totals =
            _cartTotals ??
            await cart.CartService().getTotals(isPremium: isPremium);

        if (_cartTotals == null && mounted) {
          setState(() => _cartTotals = totals);
        }

        if (user == null) {
          if (!mounted) return;
          setState(() => _isProcessing = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please log in before placing an order'),
            ),
          );
          return;
        }

        final svc = const OrderService();
        final ok = await svc.createOrder(
          userId: user.id,
          customerName: _nameController.text.trim(),
          phone: _phoneController.text.trim(),
          deliveryAddress: _addressController.text.trim(),
          notes: _notesController.text.trim(),
          paymentMethod: 'cod',
          items: items
              .map(
                (e) => OrderItemDto(
                  productId: e.productId,
                  qty: e.qty,
                  price: e.price,
                  name: e.name,
                  image: e.image,
                ),
              )
              .toList(),
          subtotal: totals.subtotal,
          deliveryFee: totals.shipping,
          discount: totals.discount,
        );

        if (!mounted) return;
        setState(() => _isProcessing = false);
        if (ok) {
          await cart.CartService().clearCart();
          _showSuccessDialog();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to place order'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } catch (_) {
        if (!mounted) return;
        setState(() => _isProcessing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Unexpected error during checkout'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Icon(
          Icons.check_circle,
          color: AppTheme.success,
          size: 60,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Order Placed Successfully!',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              'Your order has been received and will be processed soon.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: AppTheme.textSecondary),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(); // Close dialog
              Navigator.of(context).pop(); // Go back to cart
              Navigator.of(context).pop(); // Go back to home
            },
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingProfile) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _buildSectionTitle('Delivery Information'),
            const SizedBox(height: 16),
            _buildDeliveryForm(),

            const SizedBox(height: 24),

            _buildSectionTitle('Payment Method'),
            const SizedBox(height: 16),
            _buildPaymentMethods(),

            const SizedBox(height: 24),

            _buildSectionTitle('Order Summary'),
            const SizedBox(height: 16),
            _buildOrderSummary(),

            const SizedBox(height: 100),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
    );
  }

  Widget _buildDeliveryForm() {
    return Column(
      children: [
        TextFormField(
          controller: _nameController,
          decoration: const InputDecoration(
            labelText: 'Full Name',
            hintText: 'Enter your full name',
            prefixIcon: Icon(Icons.person_outline),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please enter your name';
            }
            return null;
          },
        ),

        const SizedBox(height: 16),

        TextFormField(
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'Phone Number',
            hintText: 'Enter your phone number',
            prefixIcon: Icon(Icons.phone_outlined),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please enter your phone number';
            }
            return null;
          },
        ),

        const SizedBox(height: 16),

        TextFormField(
          controller: _addressController,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Delivery Address',
            hintText: 'Enter complete delivery address',
            prefixIcon: Icon(Icons.location_on_outlined),
            alignLabelWithHint: true,
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please enter delivery address';
            }
            return null;
          },
        ),

        const SizedBox(height: 16),

        TextFormField(
          controller: _notesController,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Order Notes (Optional)',
            hintText: 'Add any special instructions',
            prefixIcon: Icon(Icons.note_outlined),
            alignLabelWithHint: true,
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentMethods() {
    return Column(
      children: [
        _buildPaymentOption(
          value: 'cod',
          title: 'Cash on Delivery',
          subtitle: 'Pay when you receive your order',
          icon: Icons.money,
        ),
      ],
    );
  }

  Widget _buildPaymentOption({
    required String value,
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(
          color: _paymentMethod == value
              ? AppTheme.primaryGreen
              : Colors.grey[300]!,
          width: _paymentMethod == value ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(12),
        color: _paymentMethod == value
            ? AppTheme.primaryGreen.withValues(alpha: 0.05)
            : Colors.white,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          setState(() => _paymentMethod = value);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  _paymentMethod == value
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: _paymentMethod == value
                      ? AppTheme.primaryGreen
                      : AppTheme.textSecondary,
                ),
              ),
              const SizedBox(width: 12),
              Icon(
                icon,
                color: _paymentMethod == value
                    ? AppTheme.primaryGreen
                    : AppTheme.textSecondary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: _paymentMethod == value
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 12, color: AppTheme.textLight),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOrderSummary() {
    final totals = _cartTotals;
    if (totals == null) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.grey[50],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: const Center(
          child: SizedBox(
            height: 24,
            width: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    final subtotal = totals.subtotal;
    final deliveryFee = totals.shipping;
    final discount = totals.discount;
    final totalAmount = totals.total;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        children: [
          _buildSummaryRow('Subtotal', subtotal),
          if (discount > 0) ...[
            const SizedBox(height: 12),
            _buildSummaryRow(
              'Premium Discount (15%)',
              -discount,
              isDiscount: true,
            ),
          ],
          const SizedBox(height: 12),
          _buildSummaryRow('Delivery Fee', deliveryFee),
          const SizedBox(height: 16),
          Divider(color: Colors.grey[300]),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total Amount',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text(
                '₱${totalAmount.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryGreen,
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
          style: TextStyle(fontSize: 14, color: AppTheme.textSecondary),
        ),
        Text(
          '₱${amount.toStringAsFixed(2)}',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: isDiscount ? Colors.green : AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: ElevatedButton(
          onPressed: _isProcessing ? null : _processOrder,
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          child: _isProcessing
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : const Text('Place Order', style: TextStyle(fontSize: 16)),
        ),
      ),
    );
  }
}
