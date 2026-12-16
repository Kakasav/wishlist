import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../models/scan_args.dart';
import '../routes/app_routes.dart';
import '../services/mlkit_service.dart';
import '../services/text_parser_service.dart';

/// Alur scan: ambil gambar -> Google ML Kit OCR -> engine Regex -> data siap dikonfirmasi.
class ScanController extends GetxController {
  ScanController({MlKitService? mlKit, TextParserService parser = const TextParserService()})
      : _mlKit = mlKit ?? MlKitService(),
        _parser = parser;

  final MlKitService _mlKit;
  final TextParserService _parser;

  final mode = ScanMode.labelHarga.obs;
  final gambar = Rxn<XFile>();
  final isProcessing = false.obs;
  final error = Rxn<ScanException>();

  /// Hasil sebagian (mis. nama barang terbaca tapi nominal tidak) untuk opsi "Isi Manual".
  ScanConfirmArgs? _hasilSebagian;
  ImageSource _sumberTerakhir = ImageSource.camera;

  void gantiMode(ScanMode value) {
    if (mode.value == value) return;
    mode.value = value;
    reset();
  }

  void reset() {
    gambar.value = null;
    error.value = null;
    _hasilSebagian = null;
  }

  /// Mengembalikan data untuk halaman konfirmasi, atau null jika dibatalkan / gagal
  /// (detail kegagalan tersedia di [error]).
  Future<ScanConfirmArgs?> scan(ImageSource sumber) async {
    if (isProcessing.value) return null;
    _sumberTerakhir = sumber;
    error.value = null;
    _hasilSebagian = null;

    try {
      final file = await _mlKit.ambilGambar(sumber);
      if (file == null) return null; // pengguna menutup kamera/galeri
      gambar.value = file;
      isProcessing(true);

      final teks = await _mlKit.bacaTeks(file.path);
      if (teks.isEmpty) {
        final kualitas = await _mlKit.cekKualitas(file.path);
        _hasilSebagian = ScanConfirmArgs.manual(mode.value, imagePath: file.path);
        throw ScanException(
          JenisErrorScan.teksKosong,
          'Tidak ada teks yang terbaca pada gambar. '
          '${kualitas?.saran ?? 'Pastikan label/struk terlihat jelas dan memenuhi bingkai foto.'}',
        );
      }

      final hasil = olahTeks(teks, imagePath: file.path);
      if (!hasil.nominalDitemukan) {
        final kualitas = await _mlKit.cekKualitas(file.path);
        _hasilSebagian = hasil;
        throw ScanException(
          JenisErrorScan.nominalTidakDitemukan,
          '${mode.value == ScanMode.labelHarga ? 'Harga' : 'Nominal transfer'} tidak ditemukan pada gambar. '
          '${kualitas?.saran ?? 'Pastikan angka Rupiah (mis. "Rp 150.000") ikut terfoto.'}',
        );
      }
      return hasil;
    } on ScanException catch (e) {
      error.value = e;
      return null;
    } finally {
      isProcessing(false);
    }
  }

  Future<ScanConfirmArgs?> cobaLagi() => scan(_sumberTerakhir);

  /// Mengolah teks OCR sesuai mode scan (dipisah agar mudah diuji tanpa kamera).
  ScanConfirmArgs olahTeks(String teks, {String? imagePath}) {
    return mode.value == ScanMode.labelHarga
        ? ScanConfirmArgs(mode: mode.value, imagePath: imagePath, teks: teks, label: _parser.parseLabelHarga(teks))
        : ScanConfirmArgs(mode: mode.value, imagePath: imagePath, teks: teks, struk: _parser.parseStrukTransfer(teks));
  }

  /// Membuka form konfirmasi kosong / berisi hasil sebagian agar pengguna mengisi sendiri.
  ScanConfirmArgs inputManual() =>
      _hasilSebagian ?? ScanConfirmArgs.manual(mode.value, imagePath: gambar.value?.path);

  @override
  void onClose() {
    _mlKit.dispose();
    super.onClose();
  }
}
