import 'rupiah_input_formatter.dart';

/// Validasi input di sisi Android (lapis pertama sebelum divalidasi ulang oleh CI4).
class Validators {
  Validators._();

  static const maxHarga = 999999999999;

  static String? required(String? value, String label) {
    if (value == null || value.trim().isEmpty) return '$label wajib diisi';
    return null;
  }

  static String? name(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Nama wajib diisi';
    if (v.length < 3) return 'Nama minimal 3 karakter';
    return null;
  }

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Email wajib diisi';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) return 'Format email tidak valid';
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Password wajib diisi';
    if (value.length < 6) return 'Password minimal 6 karakter';
    return null;
  }

  static String? namaBarang(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Nama barang wajib diisi';
    if (v.length < 3) return 'Nama barang minimal 3 karakter';
    if (v.length > 150) return 'Nama barang maksimal 150 karakter';
    return null;
  }

  /// Harga / nominal dalam format "1.500.000".
  static String? nominal(String? value, {String label = 'Nominal', int? max, String? maxMessage}) {
    final angka = RupiahInputFormatter.parse(value);
    if (angka == null) return '$label wajib diisi';
    if (angka <= 0) return '$label harus lebih dari 0';
    if (angka > maxHarga) return '$label terlalu besar';
    if (max != null && angka > max) return maxMessage ?? '$label melebihi batas';
    return null;
  }

  static String? tanggalTarget(DateTime? value, {DateTime? tanggalLama}) {
    if (value == null) return 'Tanggal target wajib dipilih';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tanggal = DateTime(value.year, value.month, value.day);
    // Tanggal lama yang sudah lewat tetap boleh dipertahankan saat edit.
    final tidakBerubah = tanggalLama != null &&
        DateTime(tanggalLama.year, tanggalLama.month, tanggalLama.day) == tanggal;
    if (tanggal.isBefore(today) && !tidakBerubah) {
      return 'Tanggal target tidak boleh sebelum hari ini';
    }
    return null;
  }
}
