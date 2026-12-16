import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart' show XFile;

import '../models/user_model.dart';
import '../routes/app_routes.dart';
import '../services/api_client.dart';
import '../services/api_exception.dart';
import '../services/auth_service.dart';
import '../services/storage_service.dart';

/// Mengatur login/registrasi, sesi otomatis (SharedPreferences),
/// preferensi tema Dark/Light, privasi saldo, alamat server, dan logout.
class AuthController extends GetxController {
  AuthController(
      {AuthService? service, StorageService? storage, ApiClient? client})
      : _service = service ?? AuthService(),
        _storage = storage ?? Get.find<StorageService>(),
        _client = client ?? Get.find<ApiClient>();

  final AuthService _service;
  final StorageService _storage;
  final ApiClient _client;

  final user = Rxn<UserModel>();
  final isLoading = false.obs;
  final isProfilLoading = false.obs;

  /// Batas ukuran foto profil (sama dengan validasi server).
  static const maksUkuranFoto = 3 * 1024 * 1024;
  final isDarkMode = false.obs;
  final hideBalance = false.obs;
  final baseUrl = ''.obs;

  bool _sedangLogout = false;

  bool get isLoggedIn => _storage.isLoggedIn;

  @override
  void onInit() {
    super.onInit();
    user.value = _storage.user;
    isDarkMode.value = _storage.isDarkMode;
    hideBalance.value = _storage.hideBalance;
    baseUrl.value = _client.baseUrl;

    // Token kedaluwarsa / dicabut -> kembali ke halaman login.
    _client.onUnauthorized = () {
      if (_storage.isLoggedIn) {
        _akhiriSesi(pesan: 'Sesi berakhir. Silakan login kembali.');
      }
    };
  }

  // ---------------- Autentikasi ----------------
  Future<void> login(String email, String password) async {
    if (isLoading.value) return;
    isLoading(true);
    try {
      final result = await _service.login(email.trim(), password);
      await _simpanSesi(result.data.user, result.data.token);
      Get.offAllNamed(AppRoutes.home);
    } on ApiException catch (e) {
      _snackbarError('Login gagal', e.message);
    } finally {
      isLoading(false);
    }
  }

  Future<void> register(String name, String email, String password) async {
    if (isLoading.value) return;
    isLoading(true);
    try {
      final result =
          await _service.register(name.trim(), email.trim(), password);
      await _simpanSesi(result.data.user, result.data.token);
      Get.offAllNamed(AppRoutes.home);
      Get.snackbar('Selamat datang', 'Akun berhasil dibuat.',
          snackPosition: SnackPosition.BOTTOM);
    } on ApiException catch (e) {
      _snackbarError('Registrasi gagal', e.message);
    } finally {
      isLoading(false);
    }
  }

  Future<void> logout() async {
    try {
      // Cabut token di server; jika offline, sesi lokal tetap dihapus.
      await _service.logout();
    } on ApiException catch (_) {}
    await _akhiriSesi();
  }

  Future<void> _simpanSesi(UserModel u, String token) async {
    await _storage.saveSession(u, token);
    user.value = u;
  }

  Future<void> _akhiriSesi({String? pesan}) async {
    if (_sedangLogout) return;
    _sedangLogout = true;
    try {
      await _storage.clearSession();
      user.value = null;
      Get.offAllNamed(AppRoutes.login);
      if (pesan != null) {
        Get.snackbar('Sesi berakhir', pesan,
            snackPosition: SnackPosition.BOTTOM);
      }
    } finally {
      _sedangLogout = false;
    }
  }

  // ---------------- Profil ----------------
  /// Mengganti foto profil. Foto > 3 MB langsung ditolak tanpa diunggah.
  Future<bool> gantiFoto(XFile file) async {
    if (isProfilLoading.value) return false;
    if (await file.length() > maksUkuranFoto) {
      _snackbarError('Foto terlalu besar',
          'Ukuran foto maksimal 3 MB. Pilih foto lain atau perkecil dulu.');
      return false;
    }
    isProfilLoading(true);
    try {
      final result = await _service.uploadFoto(file);
      user.value = result.data;
      await _storage.saveUser(result.data);
      Get.snackbar('Berhasil', 'Foto profil diperbarui.',
          snackPosition: SnackPosition.BOTTOM);
      return true;
    } on ApiException catch (e) {
      _snackbarError('Gagal mengganti foto', e.message);
      return false;
    } finally {
      isProfilLoading(false);
    }
  }

  /// Mengganti password. Mengembalikan pesan error (null jika berhasil) agar form bisa menampilkannya.
  /// Mengganti password. Mengembalikan pesan error (null jika berhasil) agar form bisa menampilkannya.
  Future<String?> gantiPassword(
      String lama, String baru, String konfirmasi) async {
    if (isProfilLoading.value) return null;
    isProfilLoading(true);
    try {
      final result = await _service.gantiPassword(lama, baru, konfirmasi);
      // Server mengganti token; simpan yang baru agar sesi di perangkat ini tetap aktif.
      final tokenBaru = result.data;
      if (tokenBaru != null && user.value != null) {
        await _storage.saveSession(user.value!, tokenBaru);
      }
      Get.snackbar('Berhasil', 'Password berhasil diganti.',
          snackPosition: SnackPosition.BOTTOM);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } finally {
      isProfilLoading(false);
    }
  }

  // ---------------- Preferensi ----------------
  Future<void> setDarkMode(bool value) async {
    isDarkMode.value = value;
    Get.changeThemeMode(value ? ThemeMode.dark : ThemeMode.light);
    await _storage.setDarkMode(value);
  }

  Future<void> toggleHideBalance() => setHideBalance(!hideBalance.value);

  Future<void> setHideBalance(bool value) async {
    hideBalance.value = value;
    await _storage.setHideBalance(value);
  }

  /// Mengubah alamat REST API (mis. IP laptop saat demo di HP fisik).
  Future<void> setBaseUrl(String? url) async {
    final value = url?.trim() ?? '';
    if (value.isEmpty) {
      await _storage.resetBaseUrl();
    } else {
      await _storage.setBaseUrl(value.replaceFirst(RegExp(r'/+$'), ''));
    }
    _client.updateBaseUrl(_storage.baseUrl);
    baseUrl.value = _storage.baseUrl;
  }

  void _snackbarError(String title, String message) {
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.red.shade600,
      colorText: Colors.white,
      margin: const EdgeInsets.all(12),
    );
  }
}
