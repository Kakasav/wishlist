/// Konfigurasi aplikasi yang dibaca saat build.
///
/// Jalankan dengan:
///   flutter run --dart-define-from-file=config/env.json
///
/// - Emulator Android : `http://10.0.2.2:8080/api` (10.0.2.2 = localhost laptop)
/// - HP fisik         : `http://IP-LAPTOP:8080/api` (satu jaringan Wi-Fi)
///
/// Alamat server juga bisa diubah dari halaman Pengaturan tanpa build ulang.
class Env {
  Env._();

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080/api',
  );

  /// Menyamarkan token Bearer di log / pesan error.
  static String samarkan(String teks) {
    return teks.replaceAllMapped(
      RegExp(r'(Bearer\s+)[A-Za-z0-9]+', caseSensitive: false),
      (m) => '${m[1]}***',
    );
  }
}
