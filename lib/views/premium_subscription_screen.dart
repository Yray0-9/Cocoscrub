import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../services/session_manager.dart';
import '../data/user_db.dart';

/// Premium Subscription Screen
/// Shows premium plan benefits and subscription options
class PremiumSubscriptionScreen extends StatefulWidget {
  const PremiumSubscriptionScreen({super.key});

  @override
  State<PremiumSubscriptionScreen> createState() =>
      _PremiumSubscriptionScreenState();
}

class _PremiumSubscriptionScreenState extends State<PremiumSubscriptionScreen> {
  bool _isProcessing = false;
  @override
  Widget build(BuildContext context) {
    const monthlyPrice = 4.99;

    return Scaffold(
      backgroundColor: AppTheme.cocoscrubCream,
      appBar: AppBar(
        backgroundColor: AppTheme.cocoscrubButtonGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Go Premium',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Hero Section
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.cocoscrubButtonGreen,
                    AppTheme.cocoscrubButtonGreen.withValues(alpha: 0.8),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
              child: Column(
                children: [
                  const Icon(Icons.star_rounded, size: 60, color: Colors.amber),
                  const SizedBox(height: 16),
                  const Text(
                    'Unlock Premium',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Get exclusive benefits and save more',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // Pricing Card
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.cocoscrubButtonGreen,
                      AppTheme.cocoscrubButtonGreen.withValues(alpha: 0.85),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.cocoscrubButtonGreen.withValues(
                        alpha: 0.3,
                      ),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '\$',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          monthlyPrice.toStringAsFixed(2),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 48,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '/ month',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Billed monthly - Cancel anytime',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 32),

            // Benefits Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Premium Benefits',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: AppTheme.cocoscrubTextBrown,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildBenefitItem(
                    icon: Icons.local_shipping,
                    title: 'Free Shipping',
                    description: 'On all orders, no minimum purchase required',
                    color: AppTheme.cocoscrubButtonGreen,
                  ),
                  _buildBenefitItem(
                    icon: Icons.percent,
                    title: '15% Discount',
                    description: 'On all products in the marketplace',
                    color: AppTheme.cocoscrubButtonGreen,
                  ),
                  _buildBenefitItem(
                    icon: Icons.bolt,
                    title: 'Priority Support',
                    description: 'Get faster response to your inquiries',
                    color: AppTheme.cocoscrubButtonGreen,
                  ),
                  _buildBenefitItem(
                    icon: Icons.card_giftcard,
                    title: 'Early Access',
                    description: 'First to know about new products and sales',
                    color: AppTheme.cocoscrubButtonGreen,
                  ),
                  _buildBenefitItem(
                    icon: Icons.trending_up,
                    title: 'Reward Points',
                    description: '2x points on every purchase',
                    color: AppTheme.cocoscrubButtonGreen,
                  ),
                  _buildBenefitItem(
                    icon: Icons.shield_outlined,
                    title: 'Price Guarantee',
                    description: 'Best prices with price-match guarantee',
                    color: AppTheme.cocoscrubButtonGreen,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // Comparison Table
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Plan Comparison',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: AppTheme.cocoscrubTextBrown,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildComparisonTable(),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // Subscribe Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isProcessing ? null : _handleSubscribe,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.cocoscrubButtonGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 4,
                  ),
                  child: _isProcessing
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : const Text(
                          'Subscribe Now',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Continue as Free User
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    side: const BorderSide(
                      color: AppTheme.cocoscrubTextBrown,
                      width: 2,
                    ),
                  ),
                  child: Text(
                    'Continue as Free User',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.cocoscrubTextBrown,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Future<void> _handleSubscribe() async {
    setState(() => _isProcessing = true);

    try {
      // Simulate payment processing delay
      await Future.delayed(const Duration(seconds: 2));

      // Get current user
      final user = await SessionManager.getUser();
      if (user == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please login to subscribe'),
            backgroundColor: AppTheme.cocoscrubButtonGreen,
          ),
        );
        return;
      }

      // Update user premium status
      await SessionManager.saveSession(isPremium: true);

      // Update database
      final userId = int.tryParse(user.id) ?? 0;
      await UserDb.updatePremiumStatus(id: userId, isPremium: true);

      if (!mounted) return;

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '✓ Premium subscription activated! Enjoy exclusive benefits.',
          ),
          backgroundColor: AppTheme.cocoscrubButtonGreen,
          duration: Duration(seconds: 3),
        ),
      );

      // Navigate back after a brief delay
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Widget _buildBenefitItem({
    required IconData icon,
    required String title,
    required String description,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppTheme.cocoscrubTextBrown,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComparisonTable() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200, width: 1),
        ),
        child: Column(
          children: [
            _buildTableRow('Feature', 'Free', 'Premium', isHeader: true),
            _buildTableRow('Free Shipping', '❌', '✅'),
            _buildTableRow('Product Discount', '0%', '15%'),
            _buildTableRow('Priority Support', '❌', '✅'),
            _buildTableRow('Early Access', '❌', '✅'),
            _buildTableRow('Reward Points', '1x', '2x'),
            _buildTableRow('Price Guarantee', '❌', '✅'),
          ],
        ),
      ),
    );
  }

  Widget _buildTableRow(
    String feature,
    String free,
    String premium, {
    bool isHeader = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isHeader
            ? AppTheme.cocoscrubButtonGreen.withValues(alpha: 0.1)
            : Colors.white,
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade200, width: 1),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                feature,
                style: TextStyle(
                  fontWeight: isHeader ? FontWeight.bold : FontWeight.w500,
                  color: AppTheme.cocoscrubTextBrown,
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                free,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: isHeader ? FontWeight.bold : FontWeight.normal,
                  color: AppTheme.cocoscrubTextBrown,
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                premium,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: isHeader ? FontWeight.bold : FontWeight.normal,
                  color: AppTheme.cocoscrubButtonGreen,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
