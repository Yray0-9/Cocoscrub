import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../widgets/logo_widget.dart';
import '../../services/cart_service.dart';
import '../../services/product_service.dart';
import '../../services/category_service.dart';
import '../../services/server_config.dart';
import '../../services/session_manager.dart';
import 'product_details_screen.dart';
import 'categories_screen.dart';
import '../orders/my_orders_screen.dart';
import '../profile/profile_screen.dart';

/// Product Category Model
class ProductCategory {
  final String name;
  final IconData icon;

  ProductCategory({required this.name, required this.icon});
}

/// Product Item Model
class ProductItem {
  final String id;
  final String name;
  final double price;
  final String image;
  final double rating;
  final int stock;
  final bool isFeatured;
  final bool isOrganic;

  ProductItem({
    required this.id,
    required this.name,
    required this.price,
    required this.image,
    required this.rating,
    required this.stock,
    this.isFeatured = false,
    this.isOrganic = false,
  });
}

/// Marketplace Home Screen - Main customer interface
/// Browse products, search, view categories, featured items
class MarketplaceHomeScreen extends StatefulWidget {
  const MarketplaceHomeScreen({super.key});

  @override
  State<MarketplaceHomeScreen> createState() => _MarketplaceHomeScreenState();
}

class _MarketplaceHomeScreenState extends State<MarketplaceHomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  int _selectedIndex = 0;
  Timer? _searchDebounce;
  List<ProductItem> _allProducts = [];
  List<ProductItem> _filteredProducts = [];
  int _cartCount = 0;
  bool _isPremium = false;

  final TextEditingController _aiChatController = TextEditingController();

  // Sample categories
  final List<ProductCategory> _categories = [];
  String _selectedCategory = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    _searchDebounce?.cancel();
    _aiChatController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // Initialize sample products for grid (local demo)
    _loadCategories();
    _loadProducts();
    _refreshCartCount();
  }

  Future<void> _loadCategories() async {
    final baseUrl = await ServerConfig.getBaseUrl();
    final cats = await CategoryService(baseUrl: baseUrl).getCategories();
    if (!mounted) return;
    setState(() {
      _categories.clear();
      for (final c in cats) {
        // Map icon names to material icons if needed; keep simple for now
        _categories.add(
          ProductCategory(name: c.name, icon: _iconForCategory(c.name)),
        );
      }
    });
  }

  IconData _iconForCategory(String name) {
    switch (name.toLowerCase()) {
      case 'vegetables':
        return Icons.eco;
      case 'fruits':
        return Icons.apple;
      case 'grains':
        return Icons.grass;
      case 'organic':
        return Icons.verified;
      default:
        return Icons.grid_view;
    }
  }

  Future<void> _loadProducts() async {
    final baseUrl = await ServerConfig.getBaseUrl();
    final items = await ProductService(baseUrl: baseUrl).getProducts();
    final mapped = items
        .map(
          (p) => ProductItem(
            id: p.id,
            name: p.name,
            price: p.price,
            image: p.image,
            rating: p.rating,
            stock: p.stock,
            isFeatured: p.isFeatured,
            isOrganic: p.isOrganic,
          ),
        )
        .toList();
    if (!mounted) return;
    setState(() {
      _allProducts = mapped;
      _filteredProducts = List<ProductItem>.from(mapped);
    });
  }

  Future<void> _refreshCartCount() async {
    final isPremium = await SessionManager.getIsPremium();
    final totals = await CartService().getTotals(isPremium: isPremium);
    if (!mounted) return;
    setState(() {
      _cartCount = totals.itemCount;
      _isPremium = isPremium;
    });
  }

  // Helper: Format price with comma separators for readability
  String _formatPrice(double price) {
    final formatter = _PriceFormatter();
    return formatter.format(price);
  }

  // Price formatting with unit emphasis and comma separators
  Widget _buildPrice(double price, {String unit = 'kg'}) {
    final formattedPrice = _formatPrice(price);
    return RichText(
      text: TextSpan(
        style: const TextStyle(fontFamily: 'Roboto'),
        children: [
          TextSpan(
            text: '₱$formattedPrice',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.cocoscrubButtonGreen,
            ),
          ),
          TextSpan(
            text: ' / $unit',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppTheme.textLight.withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
    );
  }

  // Helper: Format stock status with color indicator
  Color _getStockStatusColor(int stock) {
    if (stock <= 0) return Colors.red.shade600;
    if (stock <= 5) return Colors.orange.shade600;
    return AppTheme.cocoscrubButtonGreen;
  }

  String _getStockStatusText(int stock) {
    if (stock <= 0) return 'Out of Stock';
    if (stock <= 5) return 'Low Stock';
    return '$stock Available';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cocoscrubCream,
      appBar: _buildAppBar(),
      body: _getBody(_selectedIndex),
      bottomNavigationBar: _buildBottomNav(),
      floatingActionButton: _selectedIndex == 0
          ? _buildAiFloatingButton()
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppTheme.cocoscrubButtonGreen,
      foregroundColor: Colors.white,
      elevation: 0,
      title: Row(children: const [Text('COCOSCRUB')]),
      actions: [
        IconButton(
          icon: const Icon(Icons.notifications_outlined),
          onPressed: () {
            // TODO: Navigate to notifications
          },
        ),
        IconButton(
          icon: const Icon(Icons.star_rounded),
          tooltip: 'Premium',
          onPressed: () {
            Navigator.pushNamed(context, '/premium');
          },
        ),
        Stack(
          alignment: Alignment.center,
          children: [
            IconButton(
              icon: const Icon(Icons.shopping_cart_outlined),
              onPressed: () async {
                await Navigator.pushNamed(context, '/cart');
                // Refresh count after returning from cart
                _refreshCartCount();
              },
            ),
            if (_cartCount > 0)
              Positioned(
                right: 10,
                top: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryGreen,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$_cartCount',
                    style: const TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _getBody(int index) {
    switch (index) {
      case 0:
        return _buildHomeTab();
      case 1:
        return _buildCategoriesTab();
      case 2:
        return _buildOrdersTab();
      case 3:
        return _buildProfileTab();
      default:
        return _buildHomeTab();
    }
  }

  Widget _buildHomeTab() {
    return RefreshIndicator(
      onRefresh: () async {
        await _loadProducts();
        _applySearch(_searchController.text);
        await _refreshCartCount();
      },
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Welcome Header
            _buildWelcomeHeader(),

            // Search Bar
            _buildSearchBar(),

            const SizedBox(height: 6),

            // Promotional Banner (only show for non-premium users)
            if (!_isPremium) _buildPromoBanner(),

            // Categories Row
            _buildCategoriesRow(),

            // Featured Products
            _buildSectionHeader('Featured Products', onSeeAll: () {}),
            _buildFeaturedProducts(),

            const SizedBox(height: 16),

            // Featured Products
            _buildSectionHeader('Featured Products', onSeeAll: () {}),
            _buildProductGrid(),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Search cocoscrub products...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () {
              // TODO: Show filter options
            },
          ),
        ),
        onChanged: _onSearchChanged,
        onSubmitted: (value) {
          _applySearch(value);
        },
      ),
    );
  }

  Widget _buildAiFloatingButton() {
    return FloatingActionButton.extended(
      onPressed: _showAiChatModal,
      backgroundColor: AppTheme.cocoscrubButtonGreen,
      foregroundColor: Colors.white,
      label: const Text('AI Help', style: TextStyle(color: Colors.white)),
      icon: const Icon(Icons.smart_toy_rounded, color: Colors.white),
    );
  }

  Future<void> _showAiChatModal() async {
    final messages = [
      {
        'role': 'assistant',
        'text': 'Hi! I’m COCOSCRUB AI. How can I help you today?',
      },
      {
        'role': 'user',
        'text':
            'What product is best for washing vegetables and delicate dishes?',
      },
      {
        'role': 'assistant',
        'text':
            'Our Natural Coir Sponge is perfect for washing vegetables and delicate dishes. It has a softer texture that cleans gently without scratching, and its more absorbent than regular sponges.',
      },
    ];

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.74,
          minChildSize: 0.5,
          maxChildSize: 0.9,
          builder: (_, controller) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 64,
                    height: 6,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.smart_toy_rounded,
                          color: AppTheme.cocoscrubButtonGreen,
                          size: 30,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'COCOSCRUB AI Assistant',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.cocoscrubTextBrown,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Chat with your smart shopping guide. This UI is ready for future AI integration.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ListView.separated(
                      controller: controller,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      itemCount: messages.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final message = messages[index];
                        final isUser = message['role'] == 'user';
                        return _buildAiChatBubble(
                          message['text'] ?? '',
                          isUser: isUser,
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _aiChatController,
                            decoration: InputDecoration(
                              hintText: 'Type your question...',
                              filled: true,
                              fillColor: AppTheme.cocoscrubCream,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 16,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          decoration: BoxDecoration(
                            color: AppTheme.cocoscrubButtonGreen,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: IconButton(
                            icon: const Icon(Icons.send, color: Colors.white),
                            onPressed: () {
                              // UI-only placeholder; functionality not implemented yet.
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildAiChatBubble(String text, {required bool isUser}) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.72,
        ),
        decoration: BoxDecoration(
          color: isUser
              ? AppTheme.cocoscrubButtonGreen
              : AppTheme.cocoscrubCream,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isUser ? 18 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 18),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Text(
          text,
          style: TextStyle(
            color: isUser ? Colors.white : AppTheme.cocoscrubTextBrown,
            fontSize: 14,
            height: 1.45,
          ),
        ),
      ),
    );
  }

  void _onSearchChanged(String query) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      _applySearch(query);
    });
  }

  void _applySearch(String? query) {
    final q = (query ?? '').trim().toLowerCase();
    setState(() {
      if (q.isEmpty) {
        _filteredProducts = _filterByCategory(_allProducts, _selectedCategory);
      } else {
        final base = _filterByCategory(_allProducts, _selectedCategory);
        _filteredProducts = base
            .where((p) => p.name.toLowerCase().contains(q))
            .toList();
      }
    });
  }

  Widget _buildWelcomeHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          LogoWidget(
            size: 90,
            zoom: 2.5,
            circle: true,
            backgroundColor: Colors.white,
            padding: const EdgeInsets.all(6.0),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome Back!',
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    color: AppTheme.cocoscrubTextBrown,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Shop premium cocoscrub products from local artisans',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.cocoscrubTextBrown,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () {
              _applySearch('');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.cocoscrubButtonGreen,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Shop'),
          ),
        ],
      ),
    );
  }

  List<ProductItem> _filterByCategory(List<ProductItem> list, String category) {
    if (category.toLowerCase() == 'all') return List<ProductItem>.from(list);
    return list.where((p) => _categoryMatches(p.name, category)).toList();
  }

  bool _categoryMatches(String name, String category) {
    final c = category.toLowerCase();
    final n = name.toLowerCase();
    if (c == 'vegetables') {
      return n.contains('tomato') ||
          n.contains('lettuce') ||
          n.contains('carrot') ||
          n.contains('cabbage') ||
          n.contains('potato');
    }
    if (c == 'fruits') {
      return n.contains('mango') || n.contains('pineapple');
    }
    if (c == 'grains') {
      return n.contains('rice');
    }
    if (c == 'organic') {
      // Placeholder: treat lettuce as organic example
      return n.contains('lettuce');
    }
    return true;
  }

  Widget _buildPromoBanner() {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, '/premium'),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        height: 180,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [
              AppTheme.cocoscrubButtonGreen,
              AppTheme.cocoscrubButtonGreen.withValues(alpha: 0.8),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: AppTheme.cocoscrubButtonGreen.withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Background decorative circles
            Positioned(
              right: -30,
              top: -30,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.1),
                ),
              ),
            ),
            Positioned(
              left: -20,
              bottom: -20,
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
            ),
            // Content
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.star_rounded,
                        color: Colors.amber.shade300,
                        size: 32,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Unlock Premium',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Save 15% + Free Shipping',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.9),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'From ₱4.99',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '✓ Free Shipping  ✓ Priority Support',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            '✓ Early Access  ✓ 2x Rewards',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'View →',
                          style: TextStyle(
                            color: AppTheme.cocoscrubButtonGreen,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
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

  Widget _buildCategoriesRow() {
    return SizedBox(
      height: 100,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _categories.length,
        itemBuilder: (context, index) {
          final category = _categories[index];
          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedCategory = category.name;
                _applySearch(_searchController.text);
              });
            },
            child: _buildCategoryCard(category),
          );
        },
      ),
    );
  }

  Widget _buildCategoryCard(ProductCategory category) {
    return Container(
      width: 80,
      margin: const EdgeInsets.only(right: 12),
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: AppTheme.primaryGreen.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(category.icon, color: AppTheme.primaryGreen, size: 28),
          ),
          const SizedBox(height: 8),
          Text(
            category.name,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, {required VoidCallback onSeeAll}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          TextButton(onPressed: onSeeAll, child: const Text('See All')),
        ],
      ),
    );
  }

  Widget _buildFeaturedProducts() {
    final featuredProducts = _allProducts.where((p) => p.isFeatured).toList();
    if (featuredProducts.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Text(
          'No featured products yet.',
          style: TextStyle(color: Colors.grey.shade600),
        ),
      );
    }

    return SizedBox(
      height: 185, // increased to fully eliminate lingering 4px overflow on web
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: featuredProducts.length,
        itemBuilder: (context, index) {
          return _buildFeaturedProductCard(featuredProducts[index]);
        },
      ),
    );
  }

  Widget _buildFeaturedProductCard(ProductItem product) {
    return Container(
      width: 160,
      margin: const EdgeInsets.only(right: 12),
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: Colors.grey.shade200, width: 1),
        ),
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ProductDetailsScreen(
                  productId: product.id,
                  productName: product.name,
                  productPrice: product.price,
                  productImage: product.image,
                  productRating: product.rating,
                ),
              ),
            );
          },
          borderRadius: BorderRadius.circular(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product Image with badge
              Stack(
                children: [
                  Container(
                    height: 100,
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(14),
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(14),
                      ),
                      child: _buildImage(product.image),
                    ),
                  ),
                  if (product.isOrganic)
                    Positioned(
                      top: 4,
                      right: 4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.cocoscrubButtonGreen,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Organic',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 6, 10, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    _buildPrice(product.price),
                    const SizedBox(height: 3),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: _getStockStatusColor(
                          product.stock,
                        ).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        _getStockStatusText(product.stock),
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          color: _getStockStatusColor(product.stock),
                        ),
                      ),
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

  Widget _buildProductGrid() {
    final products = _filteredProducts;
    if (products.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Icon(Icons.search_off, color: Colors.grey.shade400),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'No products found for "${_searchController.text}"',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
              ),
              TextButton(
                onPressed: () {
                  _searchController.clear();
                  _applySearch('');
                },
                child: const Text('Clear'),
              ),
            ],
          ),
        ),
      );
    }

    final limitedProducts = products.length > 4
        ? products.take(4).toList()
        : products;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.75,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: limitedProducts.length,
      itemBuilder: (context, index) {
        return _buildProductCard(limitedProducts[index]);
      },
    );
  }

  Widget _buildProductCard(ProductItem product) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.grey.shade200, width: 1),
      ),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ProductDetailsScreen(
                productId: product.id,
                productName: product.name,
                productPrice: product.price,
                productImage: product.image,
                productRating: product.rating,
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product Image with badge
            Expanded(
              child: Stack(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(14),
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(14),
                      ),
                      child: _buildImage(product.image),
                    ),
                  ),
                  if (product.isOrganic)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.cocoscrubButtonGreen,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'Organic',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: AppTheme.cocoscrubTextBrown,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: _getStockStatusColor(
                        product.stock,
                      ).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      _getStockStatusText(product.stock),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: _getStockStatusColor(product.stock),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildPrice(product.price),
                      InkWell(
                        onTap: () async {
                          await CartService().addItem(
                            productId: product.id,
                            name: product.name,
                            price: product.price,
                            image: product.image,
                            qty: 1,
                          );
                          await _refreshCartCount();
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${product.name} added to cart'),
                              action: SnackBarAction(
                                label: 'View',
                                onPressed: () =>
                                    Navigator.pushNamed(context, '/cart'),
                              ),
                            ),
                          );
                        },
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppTheme.cocoscrubButtonGreen,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.cocoscrubButtonGreen.withValues(
                                  alpha: 0.3,
                                ),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.add,
                            color: Colors.white,
                            size: 20,
                          ),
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

  Widget _buildCategoriesTab() {
    return const CategoriesScreen();
  }

  Widget _buildOrdersTab() {
    return const MyOrdersScreen();
  }

  Widget _buildProfileTab() {
    return const ProfileScreen();
  }

  Widget _buildBottomNav() {
    return BottomNavigationBar(
      currentIndex: _selectedIndex,
      onTap: (index) {
        setState(() => _selectedIndex = index);
      },
      type: BottomNavigationBarType.fixed,
      selectedItemColor: AppTheme.primaryGreen,
      unselectedItemColor: AppTheme.textLight,
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.home_outlined),
          activeIcon: Icon(Icons.home),
          label: 'Home',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.category_outlined),
          activeIcon: Icon(Icons.category),
          label: 'Categories',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.receipt_long_outlined),
          activeIcon: Icon(Icons.receipt_long),
          label: 'Orders',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline),
          activeIcon: Icon(Icons.person),
          label: 'Profile',
        ),
      ],
    );
  }

  Widget _buildImage(String image) {
    if (image.isEmpty) return _placeholderImage();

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
      child: Icon(Icons.shopping_basket, size: 40, color: Colors.grey[400]),
    );
  }
}

/// Helper class for price formatting with comma separators
class _PriceFormatter {
  String format(double price) {
    final parts = price.toStringAsFixed(2).split('.');
    final integerPart = parts[0];
    final decimalPart = parts[1];

    // Add commas to integer part
    final reversed = integerPart.split('').reversed.join();
    final withCommas = <String>[];
    for (int i = 0; i < reversed.length; i++) {
      if (i > 0 && i % 3 == 0) {
        withCommas.add(',');
      }
      withCommas.add(reversed[i]);
    }
    final formatted = withCommas.reversed
        .join('')
        .padLeft(integerPart.length, '0');

    return '$formatted.$decimalPart';
  }
}
