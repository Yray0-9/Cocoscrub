import '../data/user_db.dart';

class AuthService {
  const AuthService();

  Future<({bool ok, String message, Map<String, dynamic>? data})> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String address,
  }) async {
    try {
      final normalizedEmail = email.trim().toLowerCase();
      final exists = await UserDb.emailExists(normalizedEmail);
      if (exists) {
        return (ok: false, message: 'Email is already registered', data: null);
      }

      final id = await UserDb.createUser(
        name: name.trim(),
        email: normalizedEmail,
        phone: phone.trim(),
        password: password,
        address: address.trim(),
        accountType: 'customer',
      );

      return (
        ok: true,
        message: 'Account created successfully',
        data: {
          'id': id.toString(),
          'name': name.trim(),
          'email': normalizedEmail,
          'phone': phone.trim(),
          'address': address.trim(),
          'user_type': 'customer',
        },
      );
    } catch (e) {
      return (ok: false, message: 'Registration failed: $e', data: null);
    }
  }

  Future<({bool ok, String message, Map<String, dynamic>? data})> login({
    required String email,
    required String password,
  }) async {
    try {
      final normalizedEmail = email.trim().toLowerCase();
      final user = await UserDb.findByEmail(normalizedEmail);
      if (user == null) {
        return (ok: false, message: 'Invalid email or password', data: null);
      }

      final savedPassword = (user['password'] ?? '').toString();
      if (savedPassword != password) {
        return (ok: false, message: 'Invalid email or password', data: null);
      }

      return (
        ok: true,
        message: 'Login successful',
        data: {
          'id': (user['id'] ?? '').toString(),
          'name': (user['name'] ?? '').toString(),
          'email': (user['email'] ?? '').toString(),
          'phone': (user['phone'] ?? '').toString(),
          'address': (user['address'] ?? '').toString(),
          'user_type': (user['account_type'] ?? 'customer').toString(),
          'profile_image': user['profile_image']?.toString(),
          'isPremium': (user['premium_status'] ?? 0) == 1,
        },
      );
    } catch (e) {
      return (ok: false, message: 'Login failed: $e', data: null);
    }
  }

  Future<({bool ok, String message, Map<String, dynamic>? data})>
  updateProfile({
    required String id,
    required String name,
    required String email,
    required String phone,
    String? address,
    String? profileImage,
  }) async {
    try {
      final parsedId = int.tryParse(id);
      if (parsedId == null) {
        return (ok: false, message: 'Invalid user id', data: null);
      }

      final normalizedEmail = email.trim().toLowerCase();
      final exists = await UserDb.emailExists(
        normalizedEmail,
        excludeId: parsedId,
      );
      if (exists) {
        return (ok: false, message: 'Email is already in use', data: null);
      }

      final current = await UserDb.findById(id);
      if (current == null) {
        return (ok: false, message: 'User not found', data: null);
      }

      final rows = await UserDb.updateProfile(
        id: parsedId,
        name: name.trim(),
        email: normalizedEmail,
        phone: phone.trim(),
        address: (address ?? (current['address'] ?? '')).toString(),
        profileImage: profileImage ?? current['profile_image']?.toString(),
      );
      if (rows <= 0) {
        return (ok: false, message: 'No changes saved', data: null);
      }

      final updated = await UserDb.findById(id);
      return (
        ok: true,
        message: 'Profile updated',
        data: {
          'id': (updated?['id'] ?? id).toString(),
          'name': (updated?['name'] ?? name).toString(),
          'email': (updated?['email'] ?? normalizedEmail).toString(),
          'phone': (updated?['phone'] ?? phone).toString(),
          'address': (updated?['address'] ?? (address ?? '')).toString(),
          'user_type': (updated?['account_type'] ?? 'customer').toString(),
          'profile_image': updated?['profile_image']?.toString(),
        },
      );
    } catch (e) {
      return (ok: false, message: 'Profile update failed: $e', data: null);
    }
  }

  Future<({bool ok, String message, Map<String, dynamic>? data})>
  changePassword({
    required String id,
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final parsedId = int.tryParse(id);
      if (parsedId == null) {
        return (ok: false, message: 'Invalid user id', data: null);
      }

      final valid = await UserDb.verifyPassword(
        id: parsedId,
        currentPassword: currentPassword,
      );
      if (!valid) {
        return (
          ok: false,
          message: 'Current password is incorrect',
          data: null,
        );
      }

      final rows = await UserDb.updatePassword(
        id: parsedId,
        newPassword: newPassword,
      );
      if (rows <= 0) {
        return (ok: false, message: 'Unable to update password', data: null);
      }

      return (ok: true, message: 'Password updated successfully', data: null);
    } catch (e) {
      return (ok: false, message: 'Password update failed: $e', data: null);
    }
  }
}
