import 'package:dio/dio.dart' show FormData, MultipartFile;
import 'package:get/get.dart' show Get, Inst;
import 'package:image_picker/image_picker.dart' show XFile;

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
      (dio) =>
          dio.post('/auth/login', data: {'email': email, 'password': password}),
      _parse,
    );
  }

  Future<ApiResult<AuthResult>> register(
      String name, String email, String password) {
    return _client.request(
      (dio) => dio.post(
        '/auth/register',
        data: {'name': name, 'email': email, 'password': password},
      ),
      _parse,
    );
  }

  /// POST /api/auth/foto (multipart). Membaca bytes lewat XFile agar juga jalan di Chrome.
  Future<ApiResult<UserModel>> uploadFoto(XFile file) async {
    final nama = file.name.isNotEmpty ? file.name : 'foto.jpg';
    final form = FormData.fromMap({
      'foto': MultipartFile.fromBytes(await file.readAsBytes(),
          filename: nama.contains('.') ? nama : '$nama.jpg'),
    });
    return _client.request(
      (dio) => dio.post('/auth/foto', data: form),
      (data) => UserModel.fromJson(data as Map<String, dynamic>),
    );
  }

  /// PUT /api/auth/password
  /// Mengembalikan token baru dari server (sesi di perangkat lain otomatis berakhir).
  Future<ApiResult<String?>> gantiPassword(
      String lama, String baru, String konfirmasi) {
    return _client.request(
      (dio) => dio.put('/auth/password', data: {
        'password_lama': lama,
        'password_baru': baru,
        'konfirmasi_password': konfirmasi,
      }),
      (data) => data is Map ? data['token']?.toString() : null,
    );
  }

  Future<void> logout() async {
    await _client.request((dio) => dio.post('/auth/logout'), (_) => null);
  }
}
