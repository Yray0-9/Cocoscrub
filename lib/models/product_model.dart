/// Product Model
/// Represents a product in the inventory
class ProductModel {
  final String id;
  final String name;
  final String category;
  final double price;
  final int stock;
  final String unit;
  final String description;
  final String? image;
  final bool isActive;
  final bool isFeatured;
  final bool isOrganic;
  final DateTime createdAt;

  ProductModel({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.stock,
    required this.unit,
    required this.description,
    this.image,
    this.isActive = true,
    this.isFeatured = false,
    this.isOrganic = false,
    required this.createdAt,
  });

  // Check if product is low stock
  bool get isLowStock => stock < 20;

  // Get stock status
  String getStockStatus() {
    if (stock == 0) return 'Out of Stock';
    if (stock < 20) return 'Low Stock';
    return 'In Stock';
  }

  // Get stock status color
  static String getStockStatusColor(int stock) {
    if (stock == 0) return 'red';
    if (stock < 20) return 'orange';
    return 'green';
  }

  // Generate sample products for UI demonstration
  static List<ProductModel> getSampleProducts() {
    return [
      ProductModel(
        id: 'PROD-001',
        name: 'Fresh Tomatoes',
        category: 'Vegetables',
        price: 80.00,
        stock: 50,
        unit: 'kg',
        description: 'Fresh, ripe tomatoes from local farms',
        isFeatured: true,
        createdAt: DateTime.now().subtract(const Duration(days: 30)),
      ),
      ProductModel(
        id: 'PROD-002',
        name: 'Organic Lettuce',
        category: 'Vegetables',
        price: 45.00,
        stock: 8,
        unit: 'pcs',
        description: 'Crisp organic lettuce, pesticide-free',
        isOrganic: true,
        createdAt: DateTime.now().subtract(const Duration(days: 25)),
      ),
      ProductModel(
        id: 'PROD-003',
        name: 'Brown Rice',
        category: 'Grains & Rice',
        price: 55.00,
        stock: 120,
        unit: 'kg',
        description: 'Premium brown rice, healthy and nutritious',
        createdAt: DateTime.now().subtract(const Duration(days: 20)),
      ),
      ProductModel(
        id: 'PROD-004',
        name: 'Fresh Carrots',
        category: 'Vegetables',
        price: 70.00,
        stock: 35,
        unit: 'kg',
        description: 'Sweet and crunchy carrots',
        createdAt: DateTime.now().subtract(const Duration(days: 18)),
      ),
      ProductModel(
        id: 'PROD-005',
        name: 'Cabbage',
        category: 'Vegetables',
        price: 50.00,
        stock: 5,
        unit: 'kg',
        description: 'Fresh green cabbage',
        createdAt: DateTime.now().subtract(const Duration(days: 15)),
      ),
      ProductModel(
        id: 'PROD-006',
        name: 'Potatoes',
        category: 'Root Crops',
        price: 60.00,
        stock: 90,
        unit: 'kg',
        description: 'Quality potatoes for cooking',
        createdAt: DateTime.now().subtract(const Duration(days: 12)),
      ),
      ProductModel(
        id: 'PROD-007',
        name: 'Organic Bananas',
        category: 'Fruits',
        price: 40.00,
        stock: 0,
        unit: 'kg',
        description: 'Sweet organic bananas',
        createdAt: DateTime.now().subtract(const Duration(days: 10)),
        isActive: false,
      ),
      ProductModel(
        id: 'PROD-008',
        name: 'Pineapple',
        category: 'Fruits',
        price: 80.00,
        stock: 25,
        unit: 'pcs',
        description: 'Juicy sweet pineapples',
        createdAt: DateTime.now().subtract(const Duration(days: 8)),
      ),
      ProductModel(
        id: 'PROD-009',
        name: 'Mango',
        category: 'Fruits',
        price: 90.00,
        stock: 15,
        unit: 'kg',
        description: 'Fresh ripe mangoes',
        createdAt: DateTime.now().subtract(const Duration(days: 5)),
      ),
      ProductModel(
        id: 'PROD-010',
        name: 'Jasmine Rice',
        category: 'Grains & Rice',
        price: 65.00,
        stock: 150,
        unit: 'kg',
        description: 'Premium jasmine rice with aromatic fragrance',
        createdAt: DateTime.now().subtract(const Duration(days: 3)),
      ),
    ];
  }
}
