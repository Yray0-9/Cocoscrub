import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';

class SessionManager {
  static const _keyRole = 'accountType';
  static const _keyUserId = 'userId';
  static const _keyEmail = 'userEmail';
  static const _keyName = 'userName';
  static const _keyPhone = 'userPhone';
  static const _keyAddress = 'userAddress';
  static const _keyMemberSince = 'userMemberSince';
  static const _keyProfileImage = 'userProfileImage';
  static const _keyIsPremium = 'userIsPremium';

  static Future<void> saveSession({
    String? role,
    String? userId,
    String? email,
    String? name,
    String? phone,
    String? address,
    DateTime? memberSince,
    String? profileImage,
    bool? isPremium,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (role != null) await prefs.setString(_keyRole, role);
    if (userId != null) await prefs.setString(_keyUserId, userId);
    if (email != null) await prefs.setString(_keyEmail, email);
    if (name != null) await prefs.setString(_keyName, name);
    if (phone != null) await prefs.setString(_keyPhone, phone);
    if (address != null) await prefs.setString(_keyAddress, address);
    if (memberSince != null) {
      await prefs.setString(_keyMemberSince, memberSince.toIso8601String());
    }
    if (profileImage != null) {
      await prefs.setString(_keyProfileImage, profileImage);
    }
    if (isPremium != null) await prefs.setBool(_keyIsPremium, isPremium);
  }

  static Future<void> saveUser(UserModel user) async {
    await saveSession(
      role: user.accountType,
      userId: user.id,
      email: user.email,
      name: user.name,
      phone: user.phone,
      address: user.defaultAddress,
      memberSince: user.memberSince,
      profileImage: user.profileImage,
      isPremium: user.isPremium,
    );
  }

  static Future<String?> getRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyRole);
  }

  static Future<bool> getIsPremium() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyIsPremium) ?? false;
  }

  static Future<bool> isAdmin() async {
    final role = await getRole();
    return role != null && role.toLowerCase() == 'admin';
  }

  static Future<UserModel?> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(_keyName);
    final email = prefs.getString(_keyEmail);
    if (name == null || email == null) return null;

    final id = prefs.getString(_keyUserId) ?? '';
    final phone = prefs.getString(_keyPhone) ?? '';
    final address = prefs.getString(_keyAddress) ?? '';
    final memberSinceStr = prefs.getString(_keyMemberSince);
    DateTime memberSince;
    if (memberSinceStr != null) {
      try {
        memberSince = DateTime.parse(memberSinceStr);
      } catch (_) {
        memberSince = DateTime.now();
      }
    } else {
      memberSince = DateTime.now();
    }
    final role = prefs.getString(_keyRole) ?? 'customer';
    final profileImage = prefs.getString(_keyProfileImage);
    final isPremium = prefs.getBool(_keyIsPremium) ?? false;

    return UserModel(
      id: id.isNotEmpty ? id : 'local-user',
      name: name,
      email: email,
      phone: phone,
      defaultAddress: address,
      memberSince: memberSince,
      accountType: role,
      profileImage: profileImage,
      isPremium: isPremium,
    );
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyRole);
    await prefs.remove(_keyUserId);
    await prefs.remove(_keyEmail);
    await prefs.remove(_keyName);
    await prefs.remove(_keyPhone);
    await prefs.remove(_keyAddress);
    await prefs.remove(_keyMemberSince);
    await prefs.remove(_keyProfileImage);
    await prefs.remove(_keyIsPremium);
    await prefs.remove(_keyMemberSince);
    await prefs.remove(_keyProfileImage);
  }
}
