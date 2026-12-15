import 'package:get/get.dart' show Get, Inst;

import '../models/user_model.dart';
import 'api_client.dart';

class AuthResult {
  final UserModel user;
  final String token;

  const AuthResult(this.user, this.token);
}

/// Endpoint autentikasi REST API (/api/auth/*).
class AuthService {
  AuthService({ApiClient? client}) : _client = client ?? Get.find<ApiClient>();

  final ApiClient _client;

  static AuthResult _parse(dynamic data) {
    final map = data as Map<String, dynamic>;
    return AuthResult(
      UserModel.fromJson(map['user'] as Map<String, dynamic>),
      map['token'] as String,
    );
  }

  Future<ApiResult<AuthResult>> login(String email, String password) {
    return _client.request(
      (dio) => dio.post('/auth/login', data: {'email': email, 'password': password}),
      _parse,
    );
  }

  Future<ApiResult<AuthResult>> register(String name, String email, String password) {
    return _client.request(
      (dio) => dio.post(
        '/auth/register',
        data: {'name': name, 'email': email, 'password': password},
      ),
      _parse,
    );
  }

  Future<void> logout() async {
    await _client.request((dio) => dio.post('/auth/logout'), (_) => null);
  }
}
