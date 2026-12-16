import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Warna semantik fitur Orang 2 (scan ML Kit, catatan, pengingat).
/// Warna dasar mengikuti [AppTheme] agar tampilan tetap seragam.
class AppColors {
  AppColors._();

  static const primary = AppTheme.seed;
  static const sukses = AppTheme.success;
  static const bahaya = AppTheme.danger;
  static const mlScan = AppTheme.mlScan;
  static const peringatan = Color(0xFFD97706);
  static const info = Color(0xFF2563EB);

  /// Penanda toko dengan harga termurah pada catatan perbandingan harga.
  static const termurah = sukses;

  /// Warna notifikasi Android (aksen ikon kecil di status bar).
  static const notifikasi = primary;

  /// Merah jika jatuh tempo, kuning jika ≤ 7 hari, hijau jika masih lama.
  static Color sisaHari(int hari) {
    if (hari <= 0) return bahaya;
    if (hari <= 7) return peringatan;
    return sukses;
  }
}
