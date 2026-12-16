import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart' show GetxService;

import '../config/env.dart';
import 'api_exception.dart';
import 'storage_service.dart';

/// Hasil pemanggilan API: pesan dari server + data yang sudah di-parse.
class ApiResult<T> {
  final String message;
  final T data;

  const ApiResult(this.message, this.data);
}

/// Layanan HTTP terpusat berbasis dio.
/// - Base URL, timeout & header ditulis sekali di BaseOptions.
/// - Token login ditambahkan otomatis oleh interceptor.
/// - LogInterceptor mencatat request/response di Debug Console (mode debug).
/// - Semua error diterjemahkan menjadi [ApiException] di satu tempat ([request]).
class ApiClient extends GetxService {
  ApiClient(this._storage);

  final StorageService _storage;
  late final Dio dio;

  /// Dipanggil saat server membalas 401 (token tidak berlaku) – diisi AuthController.
  void Function()? onUnauthorized;

  ApiClient init() {
    dio = Dio(
      BaseOptions(
        baseUrl: _storage.baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 30),
        contentType: Headers.jsonContentType,
        responseType: ResponseType.json,
        headers: {'Accept': 'application/json'},
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = _storage.token;
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) {
          final isAuthEndpoint =
              error.requestOptions.path.startsWith('/auth/login') ||
                  error.requestOptions.path.startsWith('/auth/register');
          if (error.response?.statusCode == 401 && !isAuthEndpoint) {
            onUnauthorized?.call();
          }
          handler.next(error);
        },
      ),
    );

    if (kDebugMode) {
      dio.interceptors.add(
        LogInterceptor(
          requestBody: true,
          responseBody: true,
          logPrint: (obj) => debugPrint(Env.samarkan(obj.toString())),
        ),
      );
    }
    return this;
  }

  String get baseUrl => dio.options.baseUrl;

  void updateBaseUrl(String url) => dio.options.baseUrl = url;

  /// Mengubah path foto relatif dari server (uploads/...) menjadi URL lengkap.
  String? fileUrl(String? path) {
    if (path == null || path.isEmpty) return null;
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    final root = baseUrl.replaceFirst(RegExp(r'/api/?$'), '');
    return '$root/${path.startsWith('/') ? path.substring(1) : path}';
  }

  /// Satu pintu untuk semua request: di sinilah error diterjemahkan.
  Future<ApiResult<T>> request<T>(
    Future<Response<dynamic>> Function(Dio dio) call,
    T Function(dynamic data) parser,
  ) async {
    try {
      final response = await call(dio);
      final body = response.data;

      if (body is! Map<String, dynamic>) {
        throw ApiException(_pesanDataRusak);
      }
      if (body['success'] != true) {
        throw ApiException(
          body['message']?.toString() ??
              'Maaf, permintaan Anda belum bisa diproses. Silakan coba lagi.',
          statusCode: response.statusCode,
        );
      }

      return ApiResult(
          body['message']?.toString() ?? 'Berhasil', parser(body['data']));
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    } on TypeError catch (e) {
      if (kDebugMode)
        debugPrint('[API] Struktur data tidak cocok dengan model: $e');
      throw ApiException(_pesanDataRusak);
    } on FormatException catch (e) {
      if (kDebugMode) debugPrint('[API] JSON rusak: $e');
      throw ApiException(_pesanDataRusak);
    }
  }

  static const _pesanDataRusak =
      'Maaf, data dari server tidak dapat dibaca. Silakan coba lagi nanti.';
}
