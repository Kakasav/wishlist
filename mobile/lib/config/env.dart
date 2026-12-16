import 'package:flutter/foundation.dart';

/// Konfigurasi aplikasi yang dibaca saat build.
///
/// Jalankan dengan:
///   flutter run --dart-define-from-file=config/env.json
///
/// Alamat default REST API CI4 (bila API_BASE_URL tidak diisi):
/// - Chrome / Web, Windows : `http://localhost:8080/api`
/// - Emulator Android      : `http://10.0.2.2:8080/api` (10.0.2.2 = localhost laptop)
/// - HP fisik              : isi manual `http://IP-LAPTOP:8080/api` (satu Wi-Fi)
///
/// Alamat server juga bisa diubah dari halaman Pengaturan tanpa build ulang.
class Env {
  Env._();

  static const String _dariBuild = String.fromEnvironment('API_BASE_URL');

  static const String urlLocalhost = 'http://localhost:8080/api';
  static const String urlEmulator = 'http://10.0.2.2:8080/api';

  /// Base URL REST API: dari --dart-define bila ada, selain itu sesuai platform.
  static String get apiBaseUrl {
    if (_dariBuild.isNotEmpty) return rapikan(_dariBuild);
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) return urlEmulator;
    return urlLocalhost;
  }

  /// 10.0.2.2 hanya dikenal emulator Android. Di browser alamat itu tidak pernah
  /// bisa dihubungi, jadi diganti localhost (mis. dari config/env.json atau
  /// alamat lama yang tersimpan di Pengaturan).
  static String rapikan(String url, {bool? web}) {
    if ((web ?? kIsWeb) && url.contains('10.0.2.2')) {
      return url.replaceAll('10.0.2.2', 'localhost');
    }
    return url;
  }

  /// Menyamarkan token Bearer di log / pesan error.
  static String samarkan(String teks) {
    return teks.replaceAllMapped(
      RegExp(r'(Bearer\s+)[A-Za-z0-9]+', caseSensitive: false),
      (m) => '${m[1]}***',
    );
  }
}
