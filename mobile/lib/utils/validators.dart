import 'rupiah_input_formatter.dart';

/// Validasi input di sisi Android (lapis pertama sebelum divalidasi ulang oleh CI4).
class Validators {
  Validators._();

  static const maxHarga = 999999999999;

  static String? required(String? value, String label) {
    if (value == null || value.trim().isEmpty) return '$label wajib diisi';
    return null;
  }

  /// Karakter yang boleh ada di nama: huruf (termasuk huruf beraksen), spasi, titik,
  /// apostrof, dan tanda hubung. Angka & simbol lain ditolak.
  static final namaDiizinkan = RegExp(r"[\p{L} .'\-]", unicode: true);
  static final _namaValid = RegExp(r"^[\p{L} .'\-]+$", unicode: true);

  static String? name(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Nama wajib diisi';
    if (!_namaValid.hasMatch(v)) return 'Nama hanya boleh berisi huruf';
    if (v.length < 3) return 'Nama minimal 3 karakter';
    if (v.length > 100) return 'Nama maksimal 100 karakter';
    return null;
  }

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Email wajib diisi';
    if (v.length > 150) return 'Email maksimal 150 karakter';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v))
      return 'Format email tidak valid, contoh: nama@gmail.com';
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Password wajib diisi';
    if (value.length < 6) return 'Password minimal 6 karakter';
    if (value.length > 72) return 'Password maksimal 72 karakter';
    return null;
  }

  /// Nama barang / toko: boleh huruf, angka (mis. "iPhone 15"), spasi dan tanda baca umum
  /// . , ' - / & ( ) +, tetapi wajib mengandung minimal satu huruf.
  static final _adaHuruf = RegExp(r'\p{L}', unicode: true);
  static final _namaBarangValid =
      RegExp(r"^[\p{L}0-9 .,'\-/&()+]+$", unicode: true);

  static String? _cekNamaBenda(String v, String label) {
    if (!_adaHuruf.hasMatch(v)) return '$label harus mengandung huruf';
    if (!_namaBarangValid.hasMatch(v))
      return '$label tidak boleh berisi simbol seperti @ # \$ % * !';
    return null;
  }

  static String? namaBarang(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Nama barang wajib diisi';
    if (v.length < 3) return 'Nama barang minimal 3 karakter';
    if (v.length > 150) return 'Nama barang maksimal 150 karakter';
    return _cekNamaBenda(v, 'Nama barang');
  }

  /// Nama toko (opsional).
  static String? namaToko(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null;
    if (v.length < 2) return 'Nama toko minimal 2 karakter';
    if (v.length > 100) return 'Nama toko maksimal 100 karakter';
    return _cekNamaBenda(v, 'Nama toko');
  }

  /// Harga / nominal dalam format "1.500.000".
  static String? nominal(String? value,
      {String label = 'Nominal', int? max, String? maxMessage}) {
    final angka = RupiahInputFormatter.parse(value);
    if (angka == null) return '$label wajib diisi';
    if (angka <= 0) return '$label harus lebih dari 0';
    if (angka > maxHarga) return '$label terlalu besar';
    if (max != null && angka > max)
      return maxMessage ?? '$label melebihi batas';
    return null;
  }

  static String? tanggalTarget(DateTime? value, {DateTime? tanggalLama}) {
    if (value == null) return 'Tanggal target wajib dipilih';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tanggal = DateTime(value.year, value.month, value.day);
    // Tanggal lama yang sudah lewat tetap boleh dipertahankan saat edit.
    final tidakBerubah = tanggalLama != null &&
        DateTime(tanggalLama.year, tanggalLama.month, tanggalLama.day) ==
            tanggal;
    if (tanggal.isBefore(today) && !tidakBerubah) {
      return 'Tanggal target tidak boleh sebelum hari ini';
    }
    return null;
  }
}
