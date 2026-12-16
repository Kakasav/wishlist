import 'dart:convert';

import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/env.dart';
import '../models/user_model.dart';

/// Pembungkus SharedPreferences (Data Persistence) untuk sesi login & preferensi.
class StorageService extends GetxService {
  static const _kLoggedIn = 'logged_in';
  static const _kToken = 'auth_token';
  static const _kUser = 'user';
  static const _kDarkMode = 'dark_mode';
  static const _kHideBalance = 'hide_balance';
  static const _kBaseUrl = 'api_base_url';

  /// Kunci yang juga dibaca BackgroundService (WorkManager berjalan di isolate terpisah
  /// tanpa GetX, sehingga membaca SharedPreferences secara langsung).
  static const keyToken = _kToken;
  static const keyBaseUrl = _kBaseUrl;

  late final SharedPreferences _prefs;

  Future<StorageService> init() async {
    _prefs = await SharedPreferences.getInstance();
    return this;
  }

  // ---------- Sesi login ----------
  bool get isLoggedIn => (_prefs.getBool(_kLoggedIn) ?? false) && token != null;

  String? get token => _prefs.getString(_kToken);

  UserModel? get user {
    final raw = _prefs.getString(_kUser);
    if (raw == null) return null;
    try {
      return UserModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSession(UserModel user, String token) async {
    await _prefs.setBool(_kLoggedIn, true);
    await _prefs.setString(_kToken, token);
    await _prefs.setString(_kUser, jsonEncode(user.toJson()));
  }

  /// Memperbarui data profil yang tersimpan (mis. setelah ganti foto) tanpa mengubah token.
  Future<void> saveUser(UserModel user) => _prefs.setString(_kUser, jsonEncode(user.toJson()));

  /// Menghapus data sesi saja; preferensi tema & alamat server tetap disimpan.
  Future<void> clearSession() async {
    await _prefs.remove(_kLoggedIn);
    await _prefs.remove(_kToken);
    await _prefs.remove(_kUser);
  }

  // ---------- Preferensi pengguna ----------
  bool get isDarkMode => _prefs.getBool(_kDarkMode) ?? false;
  Future<void> setDarkMode(bool value) => _prefs.setBool(_kDarkMode, value);

  bool get hideBalance => _prefs.getBool(_kHideBalance) ?? false;
  Future<void> setHideBalance(bool value) => _prefs.setBool(_kHideBalance, value);

  String get baseUrl => Env.rapikan(_prefs.getString(_kBaseUrl) ?? Env.apiBaseUrl);
  Future<void> setBaseUrl(String value) => _prefs.setString(_kBaseUrl, value);
  Future<void> resetBaseUrl() => _prefs.remove(_kBaseUrl);
}
