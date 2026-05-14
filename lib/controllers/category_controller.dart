import '../models/category_model.dart';

/// Category Controller
/// Handles business logic for categories
class CategoryController {
  // Get all categories
  List<CategoryModel> getAllCategories() {
    // Deprecated: remove sample categories, return empty until service-driven
    return [];
  }

  // Get category by ID
  CategoryModel? getCategoryById(String id) {
    try {
      return getAllCategories().firstWhere((cat) => cat.id == id);
    } catch (e) {
      return null;
    }
  }

  // Search categories by name
  List<CategoryModel> searchCategories(String query) {
    if (query.isEmpty) return getAllCategories();
    
    final lowercaseQuery = query.toLowerCase();
    return getAllCategories()
        .where((cat) =>
            cat.name.toLowerCase().contains(lowercaseQuery) ||
            cat.description.toLowerCase().contains(lowercaseQuery))
        .toList();
  }

  // Get categories sorted by product count
  List<CategoryModel> getCategoriesSortedByProducts({bool descending = true}) {
    final categories = getAllCategories();
    categories.sort((a, b) =>
        descending
            ? b.productCount.compareTo(a.productCount)
            : a.productCount.compareTo(b.productCount));
    return categories;
  }

  // Get total product count across all categories
  int getTotalProductCount() {
    return getAllCategories()
        .fold(0, (sum, category) => sum + category.productCount);
  }
}
