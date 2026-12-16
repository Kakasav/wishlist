import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../controllers/scan_controller.dart';
import '../models/scan_args.dart';
import '../routes/app_routes.dart';
import '../services/mlkit_service.dart';

/// Halaman Scan Google ML Kit: pilih mode, ambil gambar dari kamera/galeri,
/// lalu teks dibaca dan diolah sebelum dikonfirmasi di [AppRoutes.scanConfirm].
///
/// Argumen opsional: [ScanMode] awal (dikirim dari Dashboard).
class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  late final ScanController _c;

  /// true bila halaman dibuka dari tombol khusus (Dashboard/Wishlist): mode sudah
  /// ditentukan, jadi pilihan mode tidak ditampilkan lagi.
  bool _modeTetap = false;

  static String judulMode(ScanMode mode) => mode == ScanMode.labelHarga
      ? 'Scan Label Harga'
      : 'Scan Bukti Transfer Tabungan';

  @override
  void initState() {
    super.initState();
    _c = Get.put(ScanController());
    final arg = Get.arguments;
    if (arg is ScanMode) {
      _c.mode.value = arg;
      _modeTetap = true;
    }
  }

  @override
  void dispose() {
    Get.delete<ScanController>();
    super.dispose();
  }

  Future<void> _scan(ImageSource sumber) => _lanjut(_c.scan(sumber));

  Future<void> _lanjut(Future<ScanConfirmArgs?> proses) async {
    final args = await proses;
    if (args == null || !mounted) return;
    await Get.toNamed(AppRoutes.scanConfirm, arguments: args);
  }

  void _inputManual() =>
      Get.toNamed(AppRoutes.scanConfirm, arguments: _c.inputManual());

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Obx(() => Text(judulMode(_c.mode.value)))),
      body: Obx(() {
        final mode = _c.mode.value;
        final processing = _c.isProcessing.value;
        final gambar = _c.gambar.value;
        final error = _c.error.value;
        final didukung = MlKitService.didukung;
        // Kamera & Galeri hanya aktif di HP/emulator Android; di laptop (Chrome) dinonaktifkan.
        final bisaScan = didukung && !processing;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (!_modeTetap) ...[
              SegmentedButton<ScanMode>(
                segments: const [
                  ButtonSegment(
                    value: ScanMode.labelHarga,
                    icon: Icon(Icons.sell_outlined),
                    label: Text('Label Harga'),
                  ),
                  ButtonSegment(
                    value: ScanMode.strukTransfer,
                    icon: Icon(Icons.receipt_long_outlined),
                    label: Text('Bukti Transfer'),
                  ),
                ],
                selected: {mode},
                onSelectionChanged:
                    processing ? null : (v) => _c.gantiMode(v.first),
              ),
              const SizedBox(height: 12),
            ],
            if (!didukung) ...[
              const _TidakDidukungCard(),
              const SizedBox(height: 12),
            ],
            _PetunjukCard(mode: mode),
            const SizedBox(height: 12),
            _Pratinjau(path: gambar?.path, processing: processing),
            if (error != null) ...[
              const SizedBox(height: 12),
              _ErrorCard(
                error: error,
                onCobaLagi:
                    error.jenis == JenisErrorScan.kameraTidakAda || processing
                        ? null
                        : () => _lanjut(_c.cobaLagi()),
                onManual: _inputManual,
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed:
                        bisaScan ? () => _scan(ImageSource.camera) : null,
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: const Text('Kamera'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed:
                        bisaScan ? () => _scan(ImageSource.gallery) : null,
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Galeri'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton.icon(
                onPressed: processing ? null : _inputManual,
                icon: const Icon(Icons.edit_outlined),
                label: Text(
                  mode == ScanMode.labelHarga
                      ? 'Isi wishlist manual tanpa scan'
                      : 'Isi setoran manual tanpa scan',
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Teks dibaca langsung di perangkat (on-device) oleh Google ML Kit, tanpa dikirim ke internet.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.outline),
            ),
          ],
        );
      }),
    );
  }
}

/// Ditampilkan saat aplikasi dibuka di browser/laptop: scan tidak tersedia,
/// pengguna diarahkan ke input manual.
class _TidakDidukungCard extends StatelessWidget {
  const _TidakDidukungCard();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.secondaryContainer,
      child: ListTile(
        leading: Icon(Icons.phone_android, color: scheme.onSecondaryContainer),
        title: Text(
          'Mohon maaf, fitur ini hanya tersedia melalui HP Android',
          style: TextStyle(
              color: scheme.onSecondaryContainer, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          'Silakan buka aplikasi Tabungan Wishlist di HP Android untuk memakai fitur scan. '
          'Di browser kamu tetap bisa mengisi data secara manual di bawah.',
          style: TextStyle(color: scheme.onSecondaryContainer),
        ),
      ),
    );
  }
}

class _PetunjukCard extends StatelessWidget {
  const _PetunjukCard({required this.mode});

  final ScanMode mode;

  @override
  Widget build(BuildContext context) {
    final label = mode == ScanMode.labelHarga;
    return Card(
      child: ListTile(
        leading:
            Icon(label ? Icons.sell_outlined : Icons.receipt_long_outlined),
        title: Text(label
            ? 'Scan label harga / katalog'
            : 'Scan struk setor / bukti transfer'),
        subtitle: Text(
          label
              ? 'Foto label harga di toko atau pilih screenshot halaman produk. Nama barang & harga '
                  'akan diisi otomatis menjadi wishlist baru.'
              : 'Foto struk setor tunai atau pilih screenshot bukti transfer. Nominal & tanggal transaksi '
                  'akan dicatat sebagai setoran wishlist.',
        ),
      ),
    );
  }
}

class _Pratinjau extends StatelessWidget {
  const _Pratinjau({required this.path, required this.processing});

  final String? path;
  final bool processing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 240,
        color: scheme.surfaceContainerHighest,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (path != null)
              Image.file(File(path!), fit: BoxFit.contain)
            else
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.document_scanner_outlined,
                      size: 64, color: scheme.outline),
                  const SizedBox(height: 8),
                  Text('Belum ada gambar',
                      style: TextStyle(color: scheme.outline)),
                ],
              ),
            if (processing)
              Container(
                color: Colors.black54,
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: Colors.white),
                    SizedBox(height: 12),
                    Text('Membaca teks dengan Google ML Kit…',
                        style: TextStyle(color: Colors.white)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard(
      {required this.error, required this.onCobaLagi, required this.onManual});

  final ScanException error;
  final VoidCallback? onCobaLagi;
  final VoidCallback onManual;

  IconData get _icon => switch (error.jenis) {
        JenisErrorScan.izinDitolak => Icons.no_photography_outlined,
        JenisErrorScan.kameraTidakAda => Icons.videocam_off_outlined,
        JenisErrorScan.teksKosong => Icons.blur_on,
        JenisErrorScan.nominalTidakDitemukan => Icons.search_off,
        JenisErrorScan.gagalMembaca => Icons.error_outline,
      };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(_icon, color: scheme.onErrorContainer),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(error.message,
                      style: TextStyle(color: scheme.onErrorContainer)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (onCobaLagi != null)
                  FilledButton.tonalIcon(
                    onPressed: onCobaLagi,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Coba Lagi'),
                  ),
                OutlinedButton.icon(
                  onPressed: onManual,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Input Manual'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
