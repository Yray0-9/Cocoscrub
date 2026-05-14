import '../services/auth_service.dart';
import '../services/session_manager.dart';
import '../models/user_model.dart';

class AuthController {
  final AuthService _service;
  UserModel? _currentUser;

  AuthController({required AuthService service}) : _service = service;

  UserModel? get currentUser => _currentUser;

  Future<({bool ok, String message})> updateProfile({
    required String id,
    required String name,
    required String email,
    required String phone,
    String? address,
    String? profileImage,
  }) async {
    final res = await _service.updateProfile(
      id: id,
      name: name,
      email: email,
      phone: phone,
      address: address,
      profileImage: profileImage,
    );
    if (res.ok) {
      _currentUser = UserModel(
        id: id,
        name: name,
        email: email,
        phone: phone,
        defaultAddress: address ?? _currentUser?.defaultAddress ?? '',
        memberSince: _currentUser?.memberSince ?? DateTime.now(),
        accountType: _currentUser?.accountType ?? 'customer',
        profileImage: profileImage ?? _currentUser?.profileImage,
      );
      await SessionManager.saveUser(_currentUser!);
      return (ok: true, message: res.message.isEmpty ? 'Profile updated' : res.message);
    }
    return (ok: false, message: res.message);
  }

  Future<({bool ok, String message})> changePassword({
    required String userId,
    required String currentPassword,
    required String newPassword,
  }) async {
    final res = await _service.changePassword(
      id: userId,
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    if (res.ok) {
      return (ok: true, message: res.message.isEmpty ? 'Password updated' : res.message);
    }
    return (ok: false, message: res.message);
  }

  Future<({bool ok, String message})> registerUser({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String address,
  }) async {
    final res = await _service.register(
      name: name,
      email: email,
      phone: phone,
      password: password,
      address: address,
    );
    if (res.ok && res.data != null) {
      _currentUser = UserModel(
        id: res.data!['id'].toString(),
        name: name,
        email: email,
        phone: phone,
        defaultAddress: address,
        memberSince: DateTime.now(),
        accountType: 'customer',
      );
      await SessionManager.saveUser(_currentUser!);
      return (ok: true, message: 'Account created successfully');
    }
    return (ok: false, message: res.message);
  }

  Future<({bool ok, String message})> loginUser({
    required String email,
    required String password,
  }) async {
    final res = await _service.login(email: email, password: password);
    if (res.ok && res.data != null) {
      _currentUser = UserModel(
        id: res.data!['id'].toString(),
        name: res.data!['name'] ?? 'User',
        email: res.data!['email'] ?? email,
        phone: res.data!['phone'] ?? '',
        defaultAddress: res.data!['address'] ?? '',
        memberSince: DateTime.now(),
        accountType: (res.data!['user_type'] ?? 'customer').toString(),
      );
      await SessionManager.saveUser(_currentUser!);
      return (ok: true, message: 'Login successful');
    }
    return (ok: false, message: res.message);
  }

  void logout() {
    _currentUser = null;
    SessionManager.clear();
  }
}
