import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../config/app_theme.dart';
import '../../services/cart_service.dart';
import '../../services/product_service.dart';
import '../../services/category_service.dart';
import '../../services/server_config.dart';
import '../../services/session_manager.dart';

/// Price formatter helper - adds comma separators for readability
class _PriceFormatter {
  static String format(double amount) {
    return NumberFormat('#,##0.00', 'en_US').format(amount);
  }
}

/// Product Details Screen
/// Shows complete product information, images, description, reviews
class ProductDetailsScreen extends StatefulWidget {
  final String productId;
  final String productName;
  final double productPrice;
  final String productImage;
  final double productRating;

  const ProductDetailsScreen({
    super.key,
    required this.productId,
    required this.productName,
    required this.productPrice,
    required this.productImage,
    required this.productRating,
  });

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  int _quantity = 1;
  int _cartCount = 0;
  int _selectedImageIndex = 0;
  bool _loading = true;
  ProductSummary? _product;
  List<String> _productImages = const [];
  String _categoryIcon = '';

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildImageGallery(),
                _buildProductInfo(),
                _buildDivider(),
                _buildDescriptionSection(),
                _buildDivider(),
                _buildProductHighlights(),
                const SizedBox(height: 100),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      backgroundColor: AppTheme.cocoscrubButtonGreen,
      foregroundColor: Colors.white,
      elevation: 0,
      pinned: true,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: () => Navigator.pop(context),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.share_outlined),
          onPressed: () {
            // TODO: Implement share functionality
          },
        ),
        Stack(
          alignment: Alignment.center,
          children: [
            IconButton(
              icon: const Icon(Icons.shopping_cart_outlined),
              onPressed: () async {
                await Navigator.pushNamed(context, '/cart');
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
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$_cartCount',
                    style: const TextStyle(
                      color: AppTheme.cocoscrubButtonGreen,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildImageGallery() {
    final images = _productImages.isNotEmpty ? _productImages : [''];
    final currentIndex = _selectedImageIndex.clamp(0, images.length - 1);
    final currentImage = images[currentIndex];

    return Column(
      children: [
        // Main Image
        Container(
          height: 300,
          width: double.infinity,
          color: Colors.grey[100],
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(0),
            ),
            child: _buildImage(currentImage, fit: BoxFit.cover),
          ),
        ),

        const SizedBox(height: 16),

        // Image Thumbnails
        SizedBox(
          height: 70,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: images.length,
            itemBuilder: (context, index) {
              return GestureDetector(
                onTap: () {
                  setState(() => _selectedImageIndex = index);
                },
                child: Container(
                  width: 70,
                  height: 70,
                  margin: const EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _selectedImageIndex == index
                          ? AppTheme.cocoscrubButtonGreen
                          : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: _buildImage(images[index], fit: BoxFit.cover),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildProductInfo() {
    final p = _product;
    final name = p?.name ?? widget.productName;
    final category = p?.category ?? 'Category';
    final price = p?.price ?? widget.productPrice;
    final unit = (p?.unit.isNotEmpty ?? false) ? p!.unit : 'unit';

    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Product Name
          Text(
            name,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),

          const SizedBox(height: 8),

          // Category Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.cocoscrubButtonGreen.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_categoryIcon.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Icon(
                      _materialIconFromName(_categoryIcon),
                      size: 14,
                      color: AppTheme.cocoscrubButtonGreen,
                    ),
                  ),
                Text(
                  category,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.cocoscrubButtonGreen,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Price and Quantity
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Price
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Price',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '₱${_PriceFormatter.format(price)}',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.cocoscrubButtonGreen,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'per $unit',
                    style: TextStyle(fontSize: 12, color: AppTheme.textLight),
                  ),
                ],
              ),

              // Quantity Selector
              Container(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: AppTheme.cocoscrubButtonGreen.withValues(alpha: 0.3),
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        Icons.remove,
                        color: AppTheme.cocoscrubButtonGreen,
                      ),
                      onPressed: () {
                        if (_quantity > 1) {
                          setState(() => _quantity--);
                        }
                      },
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        '$_quantity',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.add,
                        color: AppTheme.cocoscrubButtonGreen,
                      ),
                      onPressed: () {
                        setState(() => _quantity++);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDescriptionSection() {
    final description = (_product?.description ?? '').trim();
    final text = description.isNotEmpty
        ? description
        : 'Premium coconut scrubbers crafted for effective cleaning, gentle use, and long-lasting durability.';
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Product Description',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Text(
            text,
            style: TextStyle(
              fontSize: 14,
              color: AppTheme.textSecondary,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductHighlights() {
    final highlights = _productHighlights(
      _product?.category ?? '',
      _categoryIcon.isNotEmpty ? _categoryIcon : _guessIconFromCategory(),
    );
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Product Highlights',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final b in highlights) _buildNutritionItem(b.$1, b.$2),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNutritionItem(String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.cocoscrubButtonGreen.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppTheme.cocoscrubButtonGreen.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.cocoscrubButtonGreen, size: 20),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppTheme.cocoscrubButtonGreen,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Divider(height: 1, thickness: 1, color: Colors.grey[200]);
  }

  Widget _buildBottomBar() {
    final p = _product;
    final price = p?.price ?? widget.productPrice;
    final image = p?.image ?? widget.productImage;
    final name = p?.name ?? widget.productName;
    final unit = (p?.unit.isNotEmpty ?? false) ? p!.unit : 'unit';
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
        child: Row(
          children: [
            // Total Price
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total',
                    style: TextStyle(fontSize: 12, color: AppTheme.textLight),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '₱${_PriceFormatter.format(price * _quantity)}',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.cocoscrubButtonGreen,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'per $unit',
                    style: TextStyle(fontSize: 12, color: AppTheme.textLight),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 12),

            // Add to Cart Button
            Expanded(
              flex: 2,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.cocoscrubButtonGreen,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () async {
                  await CartService().addItem(
                    productId: widget.productId,
                    name: name,
                    price: price,
                    image: image,
                    qty: _quantity,
                  );
                  await _refreshCartCount();
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Added $_quantity item(s) to cart'),
                      action: SnackBarAction(
                        label: 'View Cart',
                        onPressed: () {
                          if (!mounted) return;
                          Navigator.pushNamed(context, '/cart');
                        },
                      ),
                      behavior: SnackBarBehavior.floating,
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
                icon: const Icon(Icons.shopping_cart),
                label: const Text('Add to Cart'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    await Future.wait([_loadProduct(), _refreshCartCount()]);
  }

  Future<void> _loadProduct() async {
    try {
      final baseUrl = await ServerConfig.getBaseUrl();
      final productService = ProductService(baseUrl: baseUrl);
      final categoryService = CategoryService(baseUrl: baseUrl);
      final fetched = await productService.getProductById(widget.productId);
      final product =
          fetched ??
          ProductSummary(
            id: widget.productId,
            name: widget.productName,
            price: widget.productPrice,
            image: widget.productImage,
            rating: widget.productRating,
            stock: 0,
            category: '',
            description: '',
            unit: 'unit',
            isActive: true,
            isFeatured: false,
            isOrganic: false,
            images: const [],
          );

      final images = product.images.isNotEmpty
          ? product.images
          : (product.image.isNotEmpty ? [product.image] : const ['']);

      String icon = '';
      try {
        final cats = await categoryService.getCategories();
        final match = cats.firstWhere(
          (c) => c.name.toLowerCase() == product.category.toLowerCase(),
          orElse: () => const CategorySummary(id: '', name: '', icon: ''),
        );
        icon = match.icon;
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        _product = product;
        _productImages = images;
        _categoryIcon = icon;
        _selectedImageIndex = 0;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _product = null;
        _productImages = const [''];
        _categoryIcon = '';
        _loading = false;
      });
    }
  }

  Future<void> _refreshCartCount() async {
    final isPremium = await SessionManager.getIsPremium();
    final totals = await CartService().getTotals(isPremium: isPremium);
    if (!mounted) return;
    setState(() => _cartCount = totals.itemCount);
  }

  Widget _buildImage(String image, {BoxFit fit = BoxFit.cover}) {
    if (image.isEmpty) return _placeholderImage();

    final isUrl = image.startsWith('http://') || image.startsWith('https://');
    if (isUrl) {
      return Image.network(
        image,
        fit: fit,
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
        fit: fit,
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
      child: Icon(Icons.shopping_basket, size: 60, color: Colors.grey[400]),
    );
  }

  List<(String, IconData)> _productHighlights(
    String category,
    String iconName,
  ) {
    final key = iconName.toLowerCase();
    final cat = category.toLowerCase();

    if (cat.contains('scrub') || cat.contains('clean') || key == 'eco') {
      return [
        ('Natural coconut fiber', Icons.eco),
        ('Durable scrubbing power', Icons.auto_fix_high),
        ('Safe on surfaces', Icons.shield),
      ];
    }

    switch (key) {
      case 'apple':
      case 'grass':
      case 'landscape':
      case 'nature':
        return [
          ('Natural materials', Icons.eco),
          ('Gentle on skin', Icons.spa),
          ('Easy care', Icons.cleaning_services),
        ];
      case 'inventory_2':
        return [
          ('Reliable build', Icons.build),
          ('Ready to use', Icons.check_circle),
          ('Everyday cleaning', Icons.shopping_bag),
        ];
      default:
        return [
          ('Natural coconut fiber', Icons.eco),
          ('Durable & long-lasting', Icons.build),
          ('Gentle on surfaces', Icons.shield),
        ];
    }
  }

  String _guessIconFromCategory() {
    final cat = (_product?.category ?? '').toLowerCase();
    if (cat.contains('fruit')) return 'apple';
    if (cat.contains('vegetable') || cat.contains('veggie')) return 'eco';
    if (cat.contains('grain') || cat.contains('rice')) return 'inventory_2';
    if (cat.contains('egg')) return 'egg';
    return '';
  }

  IconData _materialIconFromName(String name) {
    switch (name) {
      case 'eco':
        return Icons.eco;
      case 'apple':
        return Icons.apple;
      case 'grass':
        return Icons.grass;
      case 'spa':
        return Icons.spa;
      case 'verified':
        return Icons.verified;
      case 'landscape':
        return Icons.landscape;
      case 'nature':
        return Icons.nature;
      case 'park':
        return Icons.park;
      case 'egg':
        return Icons.egg;
      case 'inventory_2':
        return Icons.inventory_2;
      default:
        return Icons.category;
    }
  }
}
