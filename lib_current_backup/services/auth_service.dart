import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static const String _loginKey = 'is_logged_in';
  static const String _nameKey = 'user_name';
  static const String _emailKey = 'user_email';
  static const String _phoneKey = 'user_phone';
  static const String _tokenKey = 'customer_token';
  static const String _idKey = 'customer_id';

  static const String _baseUrl = 'http://10.0.2.2:3000';
  static final Dio _dio = Dio(BaseOptions(
    baseUrl: _baseUrl,
    connectTimeout: const Duration(seconds: 20),
    receiveTimeout: const Duration(seconds: 20),
    headers: {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    },
  ));

  static Future<void> register(
    String name, {
    required String email,
    required String phone,
    required String password,
  }) async {
    final response = await _dio.post('/api/auth/register', data: {
      'name': name.trim(),
      'email': email.trim().toLowerCase(),
      'phone': phone.trim(),
      'password': password,
    });
    final body = response.data;
    if (body is! Map || body['success'] != true) {
      throw Exception(body is Map ? body['message'] ?? 'Registration failed.' : 'Registration failed.');
    }
  }

  static Future<String> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_nameKey) ?? 'Traveller';
  }

  static Future<String> getUserEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_emailKey) ?? '';
  }

  static Future<String> getUserPhone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_phoneKey) ?? '';
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  static Future<bool> login({required String email, required String password}) async {
    final response = await _dio.post('/api/auth/login', data: {
      'email': email.trim().toLowerCase(),
      'password': password,
    });
    final body = response.data;
    if (body is! Map || body['success'] != true || body['token'] == null || body['data'] is! Map) {
      return false;
    }
    final user = Map<String, dynamic>.from(body['data']);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, body['token'].toString());
    await prefs.setString(_idKey, user['id']?.toString() ?? '');
    await prefs.setString(_nameKey, user['name']?.toString() ?? 'Traveller');
    await prefs.setString(_emailKey, user['email']?.toString() ?? '');
    await prefs.setString(_phoneKey, user['phone']?.toString() ?? '');
    await prefs.setBool(_loginKey, true);
    return true;
  }

  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getString(_tokenKey)?.isNotEmpty ?? false) &&
        (prefs.getBool(_loginKey) ?? false);
  }

  static Future<void> updateUserProfile({
    required String name,
    required String email,
    required String phone,
  }) async {
    final token = await getToken();
    if (token == null || token.isEmpty) throw Exception('Please login again.');
    final response = await _dio.put(
      '/api/auth/me',
      data: {'name': name.trim(), 'email': email.trim(), 'phone': phone.trim()},
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );
    final body = response.data;
    if (body is! Map || body['success'] != true) {
      throw Exception(body is Map ? body['message'] ?? 'Profile update failed.' : 'Profile update failed.');
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_nameKey, name.trim());
    await prefs.setString(_emailKey, email.trim().toLowerCase());
    await prefs.setString(_phoneKey, phone.trim());
  }

  static Future<void> updateUserName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_nameKey, name.trim());
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_loginKey, false);
    await prefs.remove(_tokenKey);
    await prefs.remove(_idKey);
  }
}
