import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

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
    // Detail teknis hanya untuk pengembang (muncul di konsol saat debug),
    // pengguna cukup melihat kalimat yang mudah dipahami.
    if (kDebugMode && e.type != DioExceptionType.badResponse) {
      debugPrint(
          '[API] ${e.type} ${_alamat(e)}: ${Env.samarkan(e.message ?? e.error?.toString() ?? '-')}');
    }
    return switch (e.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout =>
        ApiException(
          'Maaf, jaringan internet Anda sedang tidak stabil. Periksa koneksi Anda lalu coba lagi.',
        ),
      DioExceptionType.connectionError => ApiException(
          'Maaf, aplikasi tidak dapat terhubung ke server. Periksa koneksi internet Anda lalu coba lagi.'
          '${kDebugMode ? '\n(Mode pengembang: pastikan backend berjalan dan alamat server ${_alamat(e)} di Pengaturan benar.)' : ''}',
        ),
      DioExceptionType.badCertificate =>
        ApiException('Koneksi ke server tidak aman. Hubungi admin aplikasi.'),
      DioExceptionType.cancel => ApiException('Permintaan dibatalkan.'),
      DioExceptionType.badResponse => _dariResponse(e.response),
      // DioExceptionType.unknown & nilai enum baru di versi dio mendatang
      // (mis. transformTimeout di dio >= 5.10).
      _ => ApiException(pesanUmum),
    };
  }

  /// Kalimat cadangan bila penyebab error tidak bisa dijelaskan ke pengguna.
  static const pesanUmum = 'Maaf, terjadi kesalahan. Silakan coba lagi.';

  /// Pesan yang aman ditampilkan ke pengguna untuk error apa pun.
  /// [ApiException] sudah berisi kalimat ramah; error lain (bug, plugin, dsb.)
  /// tidak ditampilkan mentah-mentah agar pengguna tidak melihat istilah teknis.
  static String ramah(Object? error, {String cadangan = pesanUmum}) {
    if (error is ApiException) return error.message;
    if (kDebugMode && error != null) debugPrint('[Error] $error');
    return cadangan;
  }

  /// Alamat server yang dicoba, mis. "(http://localhost:8080)".
  static String _alamat(DioException e) {
    final uri = e.requestOptions.uri;
    return uri.hasAuthority ? '(${uri.scheme}://${uri.authority})' : '';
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
        fieldErrors =
            errors.map((k, v) => MapEntry(k.toString(), v.toString()));
      } else if (errors is List && errors.isNotEmpty) {
        pesanServer = errors.first.toString();
      }
    }

    // Untuk error validasi, tampilkan pesan field pertama agar lebih jelas.
    final detail = fieldErrors.isNotEmpty ? fieldErrors.values.first : null;

    if (kDebugMode && code != null && code >= 500) {
      debugPrint('[API] HTTP $code: ${pesanServer ?? '-'}');
    }

    final pesan = switch (code) {
      400 || 422 => detail ??
          pesanServer ??
          'Data yang Anda masukkan belum sesuai. Periksa kembali isian Anda.',
      401 => pesanServer ?? 'Sesi Anda telah berakhir. Silakan masuk kembali.',
      403 => 'Anda tidak memiliki akses ke data ini.',
      404 => 'Data yang Anda cari tidak ditemukan atau sudah dihapus.',
      429 => pesanServer ??
          'Terlalu banyak percobaan. Silakan tunggu 1 menit lalu coba lagi.',
      final c? when c >= 500 =>
        'Maaf, sistem sedang mengalami gangguan. Silakan coba beberapa saat lagi.',
      _ => 'Maaf, permintaan Anda belum bisa diproses. Silakan coba lagi.',
    };

    return ApiException(pesan, statusCode: code, fieldErrors: fieldErrors);
  }

  @override
  String toString() => message;
}
