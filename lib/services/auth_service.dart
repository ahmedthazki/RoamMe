
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static const String _loginKey = 'is_logged_in';
  static const String _nameKey = 'user_name';
  static const String _emailKey = 'user_email';
  static const String _phoneKey = 'user_phone';

  // Register customer details
  static Future<void> register(
      String name, {
        String? email,
        String? phone,
      }) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(_nameKey, name.trim());

    if (email != null) {
      await prefs.setString(_emailKey, email.trim());
    }

    if (phone != null) {
      await prefs.setString(_phoneKey, phone.trim());
    }
  }

  // Get customer name
  static Future<String> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_nameKey) ?? 'Traveller';
  }

  // Get customer email
  static Future<String> getUserEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_emailKey) ?? '';
  }

  // Get customer phone number
  static Future<String> getUserPhone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_phoneKey) ?? '';
  }

  // Update complete customer profile
  static Future<void> updateUserProfile({
    required String name,
    required String email,
    required String phone,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(_nameKey, name.trim());
    await prefs.setString(_emailKey, email.trim());
    await prefs.setString(_phoneKey, phone.trim());
  }

  // Update customer name only
  static Future<void> updateUserName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_nameKey, name.trim());
  }

  // Login customer
  static Future<bool> login({String? email}) async {
    final prefs = await SharedPreferences.getInstance();

    // Check email if one is supplied and a registered email exists.
    if (email != null && email.trim().isNotEmpty) {
      final registeredEmail = prefs.getString(_emailKey);

      if (registeredEmail != null &&
          registeredEmail.toLowerCase() != email.trim().toLowerCase()) {
        return false;
      }
    }

    await prefs.setBool(_loginKey, true);
    return true;
  }

  // Check login status
  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_loginKey) ?? false;
  }

  // Logout customer
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_loginKey, false);
  }
}
