/// Category Model
/// Represents a product category in the marketplace
class CategoryModel {
  final String id;
  final String name;
  final String description;
  final String icon;
  final int productCount;
  final String image;

  CategoryModel({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.productCount,
    this.image = '',
  });

  // Deprecated sample categories removed to avoid phantom data.
}
