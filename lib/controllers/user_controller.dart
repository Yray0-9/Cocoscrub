import '../models/user_model.dart';
import '../services/session_manager.dart';

/// User Controller
/// Handles business logic for user profile and settings
class UserController {
  // Get current user
  Future<UserModel> getCurrentUser() async {
    final stored = await SessionManager.getUser();
    return stored ?? UserModel.getSampleUser();
  }

  // Update user profile (UI only - no actual implementation)
  Future<bool> updateProfile(UserModel user) async {
    // Simulate API call
    await Future.delayed(const Duration(seconds: 1));
    return true;
  }

  // Update password (UI only - no actual implementation)
  Future<bool> updatePassword(String oldPassword, String newPassword) async {
    // Simulate API call
    await Future.delayed(const Duration(seconds: 1));
    return true;
  }

  // Logout user (UI only - no actual implementation)
  Future<void> logout() async {
    await SessionManager.clear();
  }
}
