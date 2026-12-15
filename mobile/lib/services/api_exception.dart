import 'package:dio/dio.dart';

import '../config/env.dart';

/// Satu jenis error untuk seluruh kegagalan komunikasi dengan REST API.
/// UI cukup menampilkan [message] tanpa perlu tahu apa itu DioException.
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  /// Pesan validasi per field dari server, mis. {"harga_target": "..."}.
  final Map<String, String> fieldErrors;

  ApiException(this.message, {this.statusCode, this.fieldErrors = const {}});

  bool get isUnauthorized => statusCode == 401;
  bool get isNetworkError => statusCode == null;

  factory ApiException.fromDio(DioException e) {
    return switch (e.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout =>
        ApiException('Koneksi lambat. Server tidak merespons tepat waktu.'),
      DioExceptionType.connectionError => ApiException(
          'Tidak dapat terhubung ke server. Periksa koneksi internet '
          'atau alamat server di halaman Pengaturan.',
        ),
      DioExceptionType.badCertificate => ApiException('Sertifikat keamanan server tidak valid.'),
      DioExceptionType.cancel => ApiException('Permintaan dibatalkan.'),
      DioExceptionType.badResponse => _dariResponse(e.response),
      // DioExceptionType.unknown & nilai enum baru di versi dio mendatang
      // (mis. transformTimeout di dio >= 5.10).
      _ => ApiException(
          'Terjadi kesalahan tak terduga: ${Env.samarkan(e.message ?? e.error?.toString() ?? '-')}',
        ),
    };
  }

  /// Server CI4 mengirim {"success": false, "message": "...", "errors": {...}}
  static ApiException _dariResponse(Response<dynamic>? response) {
    final code = response?.statusCode;
    final data = response?.data;

    String? pesanServer;
    var fieldErrors = <String, String>{};

    if (data is Map) {
      pesanServer = data['message']?.toString();
      final errors = data['errors'];
      if (errors is Map) {
        fieldErrors = errors.map((k, v) => MapEntry(k.toString(), v.toString()));
      } else if (errors is List && errors.isNotEmpty) {
        pesanServer = errors.first.toString();
      }
    }

    // Untuk error validasi, tampilkan pesan field pertama agar lebih jelas.
    final detail = fieldErrors.isNotEmpty ? fieldErrors.values.first : null;

    final pesan = switch (code) {
      400 || 422 => detail ?? pesanServer ?? 'Data yang dikirim tidak valid.',
      401 => pesanServer ?? 'Sesi berakhir. Silakan login kembali.',
      403 => 'Anda tidak memiliki akses ke data ini.',
      404 => pesanServer ?? 'Data atau endpoint tidak ditemukan.',
      final c? when c >= 500 => 'Server sedang bermasalah ($c). Coba beberapa saat lagi.',
      _ => pesanServer ?? 'Gagal memuat data (kode ${code ?? '-'}).',
    };

    return ApiException(pesan, statusCode: code, fieldErrors: fieldErrors);
  }

  @override
  String toString() => message;
}
