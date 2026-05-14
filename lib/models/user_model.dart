/// User Model
/// Represents a customer user account
class UserModel {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String? profileImage;
  final String defaultAddress;
  final DateTime memberSince;
  final String accountType; // 'customer' or 'admin'
  final bool isPremium;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    this.profileImage,
    required this.defaultAddress,
    required this.memberSince,
    this.accountType = 'customer',
    this.isPremium = false,
  });

  // Get sample user for UI demonstration
  static UserModel getSampleUser() {
    return UserModel(
      id: 'USR-2025-001',
      name: 'Juan Dela Cruz',
      email: 'juan.delacruz@example.com',
      phone: '+63 912 345 6789',
      defaultAddress:
          '123 Main St, Barangay Poblacion, Bansalan, Davao del Sur',
      memberSince: DateTime(2024, 6, 15),
      accountType: 'customer',
      isPremium: false,
    );
  }

  // Get initials for avatar
  String getInitials() {
    final nameParts = name.split(' ');
    if (nameParts.length >= 2) {
      return '${nameParts[0][0]}${nameParts[1][0]}'.toUpperCase();
    } else if (nameParts.isNotEmpty) {
      return nameParts[0][0].toUpperCase();
    }
    return 'U';
  }
}
