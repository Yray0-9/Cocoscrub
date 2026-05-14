import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../models/product_model.dart';
import 'add_product_screen.dart';
import 'edit_product_screen.dart';
import '../../services/product_service.dart' as svc;

/// Manage Products Screen
/// Admin interface for viewing and managing product inventory
class ManageProductsScreen extends StatefulWidget {
  const ManageProductsScreen({super.key});

  @override
  State<ManageProductsScreen> createState() => _ManageProductsScreenState();
}

class _ManageProductsScreenState extends State<ManageProductsScreen> {
  final TextEditingController _searchController = TextEditingController();

  List<ProductModel> _products = [];
  List<ProductModel> _filteredProducts = [];
  String _selectedFilter = 'all'; // all, low_stock, out_of_stock

  // Removed demo/sample product; we will only show actual data

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _loadProducts() {
    () async {
      try {
        final items = await svc.ProductService().getProducts();
        if (!mounted) return;
        setState(() {
          _products = items
              .map(
                (p) => ProductModel(
                  id: p.id,
                  name: p.name,
                  category: p.category,
                  price: p.price,
                  stock: p.stock,
                  unit: p.unit.isNotEmpty ? p.unit : 'kg',
                  description: p.description,
                  image: p.image.isNotEmpty ? p.image : null,
                  isActive: p.isActive,
                  createdAt: DateTime.now(),
                ),
              )
              .toList();
          _applyFilters();
        });
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _products = [];
          _applyFilters();
        });
      }
    }();
  }

  void _applyFilters() {
    setState(() {
      List<ProductModel> filtered = _products;

      // Apply category filter
      if (_selectedFilter == 'low_stock') {
        filtered = filtered.where((p) => p.isLowStock && p.stock > 0).toList();
      } else if (_selectedFilter == 'out_of_stock') {
        filtered = filtered.where((p) => p.stock == 0).toList();
      }

      // Apply search
      if (_searchController.text.isNotEmpty) {
        final query = _searchController.text.toLowerCase();
        filtered = filtered
            .where(
              (p) =>
                  p.name.toLowerCase().contains(query) ||
                  p.category.toLowerCase().contains(query),
            )
            .toList();
      }

      _filteredProducts = filtered;
    });
  }

  Color _getStockColor(int stock) {
    if (stock == 0) return Colors.red.shade600;
    if (stock < 20) return AppTheme.secondary;
    return AppTheme.primaryGreen;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(),
          _buildSearchAndFilter(),
          _buildInventoryStats(),
          _filteredProducts.isEmpty ? _buildEmptyState() : _buildProductsList(),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddProductScreen()),
          ).then((result) async {
            // After returning, refresh from the local SQLite service.
            _loadProducts();
          });
        },
        backgroundColor: AppTheme.primaryGreen,
        icon: const Icon(Icons.add),
        label: const Text('Add Product'),
      ),
    );
  }

  Widget _buildSliverAppBar() {
    return SliverAppBar(
      expandedHeight: 200,
      floating: false,
      pinned: true,
      backgroundColor: AppTheme.primaryGreen,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsets.only(left: 56, bottom: 16),
        title: const Text(
          'Manage Products',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppTheme.primaryGreen, AppTheme.primaryLight],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -50,
                top: -50,
                child: Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                ),
              ),
              Positioned(
                left: -30,
                bottom: -30,
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.05),
                  ),
                ),
              ),
              const Positioned(
                bottom: 70,
                left: 20,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Inventory',
                      style: TextStyle(color: Colors.white70, fontSize: 16),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Product Control',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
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

  Widget _buildSearchAndFilter() {
    return SliverToBoxAdapter(
      child: Column(
        children: [
          const SizedBox(height: 16),
          // Search bar
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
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
            child: TextField(
              controller: _searchController,
              onChanged: (value) => _applyFilters(),
              decoration: InputDecoration(
                hintText: 'Search products...',
                hintStyle: TextStyle(color: Colors.grey.shade400),
                prefixIcon: Icon(Icons.search, color: AppTheme.primaryGreen),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _applyFilters();
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Filter chips
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Wrap(
                spacing: 8,
                children: [
                  _buildFilterChip('All Products', 'all'),
                  _buildFilterChip('Low Stock', 'low_stock'),
                  _buildFilterChip('Out of Stock', 'out_of_stock'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _selectedFilter == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _selectedFilter = value;
          _applyFilters();
        });
      },
      backgroundColor: Colors.white,
      selectedColor: AppTheme.primaryGreen.withValues(alpha: 0.2),
      checkmarkColor: AppTheme.primaryGreen,
      labelStyle: TextStyle(
        color: isSelected ? AppTheme.primaryGreen : Colors.grey.shade700,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      side: BorderSide(
        color: isSelected ? AppTheme.primaryGreen : Colors.grey.shade300,
      ),
    );
  }

  Widget _buildInventoryStats() {
    final totalProducts = _products.length;
    final lowStockCount = _products
        .where((p) => p.isLowStock && p.stock > 0)
        .length;
    final outOfStockCount = _products.where((p) => p.stock == 0).length;

    return SliverToBoxAdapter(
      child: Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppTheme.secondary,
              AppTheme.secondary.withValues(alpha: 0.8),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppTheme.secondary.withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildStatItem(
              Icons.inventory_2,
              totalProducts.toString(),
              'Total',
            ),
            Container(
              width: 1,
              height: 35,
              color: Colors.white.withValues(alpha: 0.3),
            ),
            _buildStatItem(
              Icons.warning_amber,
              lowStockCount.toString(),
              'Low',
            ),
            Container(
              width: 1,
              height: 35,
              color: Colors.white.withValues(alpha: 0.3),
            ),
            _buildStatItem(
              Icons.remove_circle,
              outOfStockCount.toString(),
              'Out',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 22),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.9),
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return SliverFillRemaining(
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.inventory_outlined,
              size: 80,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              'No products found',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try adjusting your search or filter',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductsList() {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          return _buildProductCard(_filteredProducts[index]);
        }, childCount: _filteredProducts.length),
      ),
    );
  }

  Widget _buildProductCard(ProductModel product) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            _showProductOptions(product);
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                // Product thumbnail or fallback icon
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: _buildThumbnail(product.image),
                  ),
                ),
                const SizedBox(width: 12),
                // Product info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        product.category,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: _getStockColor(
                                product.stock,
                              ).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.inventory_2,
                                  size: 12,
                                  color: _getStockColor(product.stock),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${product.stock} ${product.unit}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: _getStockColor(product.stock),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '₱${product.price.toStringAsFixed(2)}/${product.unit}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.primaryGreen,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(Icons.more_vert, color: Colors.grey.shade400, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildThumbnail(String? src) {
    final fallback = Icon(
      Icons.shopping_basket,
      color: AppTheme.primaryGreen,
      size: 28,
    );
    final s = src ?? '';
    if (s.isEmpty) return fallback;
    // Handle data URLs on mobile (Android/iOS) using Image.memory
    if (s.startsWith('data:image')) {
      try {
        final data = Uri.parse(s);
        final bytes = data.data?.contentAsBytes();
        if (bytes != null) {
          return Image.memory(bytes, fit: BoxFit.cover);
        }
      } catch (_) {}
      return fallback;
    }
    // Default to network image
    return Image.network(
      s,
      fit: BoxFit.cover,
      errorBuilder: (context, _, __) => fallback,
    );
  }

  void _showProductOptions(ProductModel product) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    product.description,
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 20),
                  _buildOptionItem(
                    Icons.edit,
                    'Edit Product',
                    AppTheme.primaryGreen,
                    () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              EditProductScreen(product: product),
                        ),
                      ).then((result) async {
                        if (!mounted) return;
                        if (result is ProductModel) {
                          // Update local list item and refresh filters
                          final idx = _products.indexWhere(
                            (p) => p.id == result.id,
                          );
                          if (idx != -1) {
                            setState(() {
                              _products[idx] = result;
                            });
                            _applyFilters();
                          } else {
                            // Fallback: reload from service
                            _loadProducts();
                          }
                          // Success banner
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            const SnackBar(
                              content: Text('Product updated successfully'),
                              backgroundColor: AppTheme.primaryGreen,
                            ),
                          );
                        }
                      });
                    },
                  ),
                  _buildOptionItem(
                    Icons.add_circle_outline,
                    'Update Stock',
                    Colors.blue,
                    () {
                      Navigator.pop(context);
                      _showUpdateStockDialog(product);
                    },
                  ),
                  _buildOptionItem(
                    Icons.visibility_off,
                    product.isActive ? 'Deactivate' : 'Activate',
                    AppTheme.secondary,
                    () {
                      Navigator.pop(context);
                      _toggleActive(product);
                    },
                  ),
                  _buildOptionItem(
                    Icons.delete_outline,
                    'Delete Product',
                    Colors.red.shade600,
                    () {
                      Navigator.pop(context);
                      _showDeleteConfirmation(product);
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionItem(
    IconData icon,
    String title,
    Color color,
    VoidCallback onTap,
  ) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDeleteConfirmation(ProductModel product) {
    bool deleting = false;
    showDialog(
      context: context,
      barrierDismissible: !deleting,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text(
                'Delete Product',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              content: Text(
                'Are you sure you want to delete "${product.name}"? This action cannot be undone.',
              ),
              actions: [
                TextButton(
                  onPressed: deleting
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: Text(
                    'Cancel',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ),
                ElevatedButton(
                  onPressed: deleting
                      ? null
                      : () async {
                          setState(() => deleting = true);
                          try {
                            final deleted = await svc.ProductService()
                                .deleteProduct(product.id);
                            if (!mounted || !dialogContext.mounted) return;
                            if (deleted) {
                              setState(() => deleting = false);
                              Navigator.pop(dialogContext);
                              setState(() {
                                _products.removeWhere(
                                  (p) => p.id == product.id,
                                );
                                _applyFilters();
                              });
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                const SnackBar(
                                  content: Text('Product deleted successfully'),
                                  backgroundColor: AppTheme.primaryGreen,
                                ),
                              );
                            } else {
                              setState(() => deleting = false);
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                const SnackBar(
                                  content: Text('Failed to delete product'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          } catch (e) {
                            setState(() => deleting = false);
                            if (!mounted) return;
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              SnackBar(
                                content: Text('Failed to delete product: $e'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade600,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: deleting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : const Text('Delete'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showUpdateStockDialog(ProductModel product) {
    final controller = TextEditingController(text: product.stock.toString());
    bool saving = false;

    showDialog(
      context: context,
      barrierDismissible: !saving,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text('Update Stock'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Adjust quantity for this product'),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: saving
                            ? null
                            : () {
                                final current =
                                    int.tryParse(controller.text) ?? 0;
                                final next = current > 0 ? current - 1 : 0;
                                controller.text = next.toString();
                                controller.selection = TextSelection.collapsed(
                                  offset: controller.text.length,
                                );
                              },
                      ),
                      Expanded(
                        child: TextField(
                          controller: controller,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Stock Quantity',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: saving
                            ? null
                            : () {
                                final current =
                                    int.tryParse(controller.text) ?? 0;
                                final next = current + 1;
                                controller.text = next.toString();
                                controller.selection = TextSelection.collapsed(
                                  offset: controller.text.length,
                                );
                              },
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final value = int.tryParse(controller.text.trim());
                          if (value == null || value < 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Please enter a valid non-negative stock value',
                                ),
                                backgroundColor: Colors.red,
                              ),
                            );
                            return;
                          }

                          setState(() => saving = true);
                          try {
                            final service = svc.ProductService();
                            await service.updateProduct(
                              id: product.id,
                              stock: value,
                            );

                            if (!mounted || !dialogContext.mounted) return;
                            setState(() => saving = false);
                            Navigator.pop(dialogContext);

                            // Update local list and filters
                            setState(() {
                              final idx = _products.indexWhere(
                                (p) => p.id == product.id,
                              );
                              if (idx != -1) {
                                final current = _products[idx];
                                _products[idx] = ProductModel(
                                  id: current.id,
                                  name: current.name,
                                  category: current.category,
                                  price: current.price,
                                  stock: value,
                                  unit: current.unit,
                                  description: current.description,
                                  image: current.image,
                                  isActive: current.isActive,
                                  createdAt: current.createdAt,
                                );
                              }
                              _applyFilters();
                            });

                            ScaffoldMessenger.of(this.context).showSnackBar(
                              SnackBar(
                                content: Text('Stock updated to $value'),
                                backgroundColor: AppTheme.primaryGreen,
                              ),
                            );
                          } catch (e) {
                            setState(() => saving = false);
                            if (!mounted) return;
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              SnackBar(
                                content: Text('Failed to update stock: $e'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _toggleActive(ProductModel product) {
    final target = !product.isActive;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(target ? 'Activate Product' : 'Deactivate Product'),
        content: Text(
          target
              ? 'Make this product active and visible?'
              : 'Make this product inactive? It will be hidden from listings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                final service = svc.ProductService();
                await service.updateProduct(id: product.id, isActive: target);

                if (!mounted) return;
                setState(() {
                  final idx = _products.indexWhere((p) => p.id == product.id);
                  if (idx != -1) {
                    final current = _products[idx];
                    _products[idx] = ProductModel(
                      id: current.id,
                      name: current.name,
                      category: current.category,
                      price: current.price,
                      stock: current.stock,
                      unit: current.unit,
                      description: current.description,
                      image: current.image,
                      isActive: target,
                      createdAt: current.createdAt,
                    );
                  }
                  _applyFilters();
                });

                ScaffoldMessenger.of(this.context).showSnackBar(
                  SnackBar(
                    content: Text(
                      target ? 'Product activated' : 'Product deactivated',
                    ),
                    backgroundColor: AppTheme.primaryGreen,
                  ),
                );
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(this.context).showSnackBar(
                  SnackBar(
                    content: Text('Failed to update status: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: target
                  ? AppTheme.primaryGreen
                  : Colors.red.shade600,
              foregroundColor: Colors.white,
            ),
            child: Text(target ? 'Activate' : 'Deactivate'),
          ),
        ],
      ),
    );
  }
}
