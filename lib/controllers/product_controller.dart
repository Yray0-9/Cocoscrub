import '../models/product_model.dart';
import '../services/product_service.dart';
import 'dart:typed_data';

/// Product Controller
/// Handles business logic for product management
class ProductController {
  final ProductService _service;

  ProductController({ProductService? service}) : _service = service ?? ProductService();

  // ORIGINAL SYNC API (kept to avoid breaking existing views)
  // Returns sample data as before to maintain compatibility.
  List<ProductModel> getAllProducts() {
    return ProductModel.getSampleProducts();
  }

  // Async persistent version for new views: fetch from SQLite
  Future<List<ProductModel>> fetchAllProducts() async {
    final items = await _service.getProducts();
    return items.map((p) => ProductModel(
      id: p.id,
      name: p.name,
      category: p.category,
      price: p.price,
      stock: p.stock,
      unit: p.unit,
      description: p.description,
      image: p.image.isNotEmpty ? p.image : (p.images.isNotEmpty ? p.images.first : null),
      isActive: p.isActive,
      isFeatured: p.isFeatured,
      isOrganic: p.isOrganic,
      createdAt: DateTime.now(),
    )).toList();
  }

  // Get product by ID
  // ORIGINAL SYNC API
  ProductModel? getProductById(String id) {
    final products = getAllProducts();
    try {
      return products.firstWhere((product) => product.id == id);
    } catch (e) {
      return null;
    }
  }

  // Async persistent version
  Future<ProductModel?> fetchProductById(String id) async {
    final p = await _service.getProductById(id);
    if (p == null) return null;
    return ProductModel(
      id: p.id,
      name: p.name,
      category: p.category,
      price: p.price,
      stock: p.stock,
      unit: p.unit,
      description: p.description,
      image: p.image.isNotEmpty ? p.image : (p.images.isNotEmpty ? p.images.first : null),
      isActive: p.isActive,
      isFeatured: p.isFeatured,
      isOrganic: p.isOrganic,
      createdAt: DateTime.now(),
    );
  }

  // Filter products by category
  // ORIGINAL SYNC API
  List<ProductModel> getProductsByCategory(String category) {
    final products = getAllProducts();
    return products.where((product) => product.category == category).toList();
  }

  // Async persistent version
  Future<List<ProductModel>> fetchProductsByCategory(String category) async {
    final products = await fetchAllProducts();
    return products.where((product) => product.category == category).toList();
  }

  // Get low stock products
  // ORIGINAL SYNC API
  List<ProductModel> getLowStockProducts() {
    final products = getAllProducts();
    return products.where((product) => product.isLowStock).toList();
  }

  // Async persistent version
  Future<List<ProductModel>> fetchLowStockProducts() async {
    final products = await fetchAllProducts();
    return products.where((product) => product.isLowStock).toList();
  }

  // Get out of stock products
  // ORIGINAL SYNC API
  List<ProductModel> getOutOfStockProducts() {
    final products = getAllProducts();
    return products.where((product) => product.stock == 0).toList();
  }

  // Async persistent version
  Future<List<ProductModel>> fetchOutOfStockProducts() async {
    final products = await fetchAllProducts();
    return products.where((product) => product.stock == 0).toList();
  }

  // Search products
  // ORIGINAL SYNC API
  List<ProductModel> searchProducts(String query) {
    final products = getAllProducts();
    final lowercaseQuery = query.toLowerCase();
    return products.where((product) =>
      product.name.toLowerCase().contains(lowercaseQuery) ||
      product.category.toLowerCase().contains(lowercaseQuery) ||
      product.description.toLowerCase().contains(lowercaseQuery)
    ).toList();
  }

  // Async persistent version
  Future<List<ProductModel>> fetchSearchProducts(String query) async {
    final products = await fetchAllProducts();
    final lowercaseQuery = query.toLowerCase();
    return products.where((product) =>
      product.name.toLowerCase().contains(lowercaseQuery) ||
      product.category.toLowerCase().contains(lowercaseQuery) ||
      product.description.toLowerCase().contains(lowercaseQuery)
    ).toList();
  }

  // Get total products count
  // ORIGINAL SYNC API
  int getTotalProductsCount() {
    return getAllProducts().length;
  }

  // Async persistent version
  Future<int> fetchTotalProductsCount() async {
    final products = await fetchAllProducts();
    return products.length;
  }

  // Get active products count
  // ORIGINAL SYNC API
  int getActiveProductsCount() {
    return getAllProducts().where((p) => p.isActive).length;
  }

  // Async persistent version
  Future<int> fetchActiveProductsCount() async {
    final products = await fetchAllProducts();
    return products.where((p) => p.isActive).length;
  }

  // Calculate total inventory value
  // ORIGINAL SYNC API
  double getTotalInventoryValue() {
    final products = getAllProducts();
    return products.fold(0.0, (sum, product) => sum + (product.price * product.stock));
  }

  // Async persistent version
  Future<double> fetchTotalInventoryValue() async {
    final products = await fetchAllProducts();
    double total = 0.0;
    for (final product in products) {
      total += (product.price * product.stock);
    }
    return total;
  }

  // Create/save a new product persistently
  Future<bool> createProduct({
    required String name,
    required double price,
    String image = '',
    int stock = 0,
    String category = '',
    String description = '',
    List<Uint8List> imagesBytes = const [],
    String unit = '',
    int minStock = 0,
    bool isActive = true,
    bool isFeatured = false,
    bool isOrganic = false,
  }) async {
    return _service.createProduct(
      name: name,
      price: price,
      image: image,
      stock: stock,
      category: category,
      description: description,
      imagesBytes: imagesBytes,
      unit: unit,
      minStock: minStock,
      isActive: isActive,
      isFeatured: isFeatured,
      isOrganic: isOrganic,
    );
  }
}
