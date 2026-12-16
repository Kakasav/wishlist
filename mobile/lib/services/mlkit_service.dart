import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

/// Jenis kegagalan pada alur kamera / Google ML Kit, agar halaman bisa memberi
/// pesan yang jelas beserta opsi "Coba Lagi" atau "Input Manual".
enum JenisErrorScan {
  izinDitolak,
  kameraTidakAda,
  gagalMembaca,
  teksKosong,
  nominalTidakDitemukan
}

class ScanException implements Exception {
  const ScanException(this.jenis, this.message);

  final JenisErrorScan jenis;
  final String message;

  @override
  String toString() => message;
}

/// Ringkasan kualitas foto (dipakai untuk menjelaskan mengapa teks tidak terbaca).
class KualitasGambar {
  const KualitasGambar({required this.kecerahan, required this.ketajaman});

  /// Rata-rata luminans 0–255.
  final double kecerahan;

  /// Varians Laplacian; makin kecil makin buram.
  final double ketajaman;

  static const batasGelap = 60.0;
  static const batasTerang = 230.0;
  static const batasBuram = 25.0;

  bool get terlaluGelap => kecerahan < batasGelap;
  bool get terlaluTerang => kecerahan > batasTerang;
  bool get buram => ketajaman < batasBuram;
  bool get baik => !terlaluGelap && !terlaluTerang && !buram;

  /// Saran perbaikan foto, atau null jika kualitas foto wajar.
  String? get saran {
    if (terlaluGelap)
      return 'Foto terlalu gelap. Nyalakan lampu/flash atau pindah ke tempat yang lebih terang.';
    if (terlaluTerang)
      return 'Foto terlalu terang/silau. Hindari pantulan cahaya langsung pada label.';
    if (buram)
      return 'Foto tampak buram. Tahan HP lebih stabil dan pastikan kamera sudah fokus.';
    return null;
  }

  /// Menghitung kecerahan & ketajaman dari piksel RGBA (fungsi murni, dapat diuji).
  static KualitasGambar analisis(Uint8List rgba, int lebar, int tinggi) {
    final abu = Float64List(lebar * tinggi);
    var total = 0.0;
    for (var i = 0; i < abu.length; i++) {
      final p = i * 4;
      final y = 0.299 * rgba[p] + 0.587 * rgba[p + 1] + 0.114 * rgba[p + 2];
      abu[i] = y;
      total += y;
    }

    // Varians Laplacian 4-tetangga: ukuran ketajaman tepi yang umum dipakai.
    var jumlah = 0.0, jumlahKuadrat = 0.0;
    var n = 0;
    for (var yy = 1; yy < tinggi - 1; yy++) {
      for (var xx = 1; xx < lebar - 1; xx++) {
        final i = yy * lebar + xx;
        final lap = abu[i - 1] +
            abu[i + 1] +
            abu[i - lebar] +
            abu[i + lebar] -
            4 * abu[i];
        jumlah += lap;
        jumlahKuadrat += lap * lap;
        n++;
      }
    }
    final rata = n == 0 ? 0.0 : jumlah / n;
    final varians = n == 0 ? 0.0 : jumlahKuadrat / n - rata * rata;

    return KualitasGambar(
      kecerahan: abu.isEmpty ? 0 : total / abu.length,
      ketajaman: varians,
    );
  }
}

/// Layanan kamera/galeri + Google ML Kit Text Recognition (OCR).
class MlKitService {
  MlKitService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  /// Google ML Kit hanya tersedia di Android & iOS (tidak ada versi web/desktop).
  /// Bisa ditimpa di test lewat [paksaDidukung].
  static bool get didukung =>
      paksaDidukung ??
      (!kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS));

  @visibleForTesting
  static bool? paksaDidukung;

  final ImagePicker _picker;
  TextRecognizer? _recognizer;

  TextRecognizer get _textRecognizer =>
      _recognizer ??= TextRecognizer(script: TextRecognitionScript.latin);

  /// Membuka kamera atau galeri. Mengembalikan null jika pengguna membatalkan.
  Future<XFile?> ambilGambar(ImageSource sumber) async {
    try {
      return await _picker.pickImage(
        source: sumber,
        imageQuality: 90,
        maxWidth: 2000,
        maxHeight: 2000,
      );
    } on PlatformException catch (e) {
      switch (e.code) {
        case 'camera_access_denied':
          throw const ScanException(
            JenisErrorScan.izinDitolak,
            'Izin kamera ditolak. Izinkan akses kamera di Pengaturan HP > Aplikasi > Tabungan Wishlist, '
            'atau pilih gambar dari galeri.',
          );
        case 'photo_access_denied':
          throw const ScanException(
            JenisErrorScan.izinDitolak,
            'Izin galeri ditolak. Izinkan akses foto di Pengaturan HP, atau gunakan kamera.',
          );
        case 'no_available_camera':
          throw const ScanException(
            JenisErrorScan.kameraTidakAda,
            'Kamera tidak tersedia di perangkat ini. Pilih gambar dari galeri.',
          );
        default:
          if (kDebugMode) debugPrint('[Scan] ${e.code}: ${e.message}');
          throw ScanException(
            JenisErrorScan.gagalMembaca,
            'Maaf, ${_nama(sumber)} belum bisa dibuka. Silakan coba lagi.',
          );
      }
    }
  }

  /// Membaca teks mentah dari gambar memakai TextRecognizer (on-device).
  Future<String> bacaTeks(String path) async {
    try {
      final hasil =
          await _textRecognizer.processImage(InputImage.fromFilePath(path));
      return hasil.text.trim();
    } on PlatformException catch (e) {
      if (kDebugMode) debugPrint('[Scan] ML Kit ${e.code}: ${e.message}');
      throw const ScanException(
        JenisErrorScan.gagalMembaca,
        'Maaf, teks pada gambar belum bisa dibaca. Pastikan foto terang dan tidak buram, lalu coba lagi.',
      );
    }
  }

  /// Memeriksa kecerahan & ketajaman foto (gambar diperkecil dulu agar cepat).
  /// Mengembalikan null jika gambar tidak dapat dianalisis.
  Future<KualitasGambar?> cekKualitas(String path) async {
    try {
      final bytes = await File(path).readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 200);
      final frame = await codec.getNextFrame();
      final image = frame.image;
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      final hasil = data == null
          ? null
          : KualitasGambar.analisis(
              data.buffer.asUint8List(), image.width, image.height);
      image.dispose();
      codec.dispose();
      return hasil;
    } catch (_) {
      return null;
    }
  }

  String _nama(ImageSource s) => s == ImageSource.camera ? 'kamera' : 'galeri';

  void dispose() {
    _recognizer?.close();
    _recognizer = null;
  }
}
