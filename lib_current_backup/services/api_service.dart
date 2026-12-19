import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String baseUrl = 'http://10.0.2.2:3000';

  static const String adminTokenKey = 'admin_token';

  late final Dio dio;

  ApiService() {
    dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final prefs = await SharedPreferences.getInstance();
          final token = prefs.getString(adminTokenKey);

          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }

          handler.next(options);
        },
        onError: (error, handler) {
          handler.next(error);
        },
      ),
    );

    dio.interceptors.add(
      LogInterceptor(
        request: true,
        requestBody: true,
        responseBody: true,
        error: true,
      ),
    );
  }

  // Save Admin JWT Token
  Future<void> saveAdminToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(adminTokenKey, token);
  }

  // Get Admin JWT Token
  Future<String?> getAdminToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(adminTokenKey);
  }

  // Remove Admin JWT Token
  Future<void> removeAdminToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(adminTokenKey);
  }

  // GET Request
  Future<Response> get(String endpoint) async {
    return await dio.get(endpoint);
  }

  // POST Request
  Future<Response> post(
      String endpoint,
      Map<String, dynamic> data,
      ) async {
    return await dio.post(endpoint, data: data);
  }

  // PUT Request
  Future<Response> put(
      String endpoint,
      Map<String, dynamic> data,
      ) async {
    return await dio.put(endpoint, data: data);
  }

  // DELETE Request
  Future<Response> delete(String endpoint) async {
    return await dio.delete(endpoint);
  }
}