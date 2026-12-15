import '../routes/app_routes.dart';
import '../services/text_parser_service.dart';

/// Data yang dikirim dari halaman Scan ke halaman Konfirmasi Scan.
class ScanConfirmArgs {
  const ScanConfirmArgs({
    required this.mode,
    this.imagePath,
    this.teks = '',
    this.label,
    this.struk,
    this.peringatan,
  });

  /// Input manual (tanpa hasil OCR), mis. saat kamera ditolak atau nominal tidak terbaca.
  const ScanConfirmArgs.manual(this.mode, {this.imagePath, this.teks = '', this.label, this.struk})
      : peringatan = null;

  final ScanMode mode;
  final String? imagePath;

  /// Teks mentah hasil Google ML Kit.
  final String teks;
  final HasilScanLabel? label;
  final HasilScanStruk? struk;

  /// Pesan untuk pengguna jika ada data yang perlu diperiksa.
  final String? peringatan;

  bool get dariScan => teks.isNotEmpty;

  bool get nominalDitemukan =>
      mode == ScanMode.labelHarga ? label?.harga != null : struk?.nominal != null;
}
