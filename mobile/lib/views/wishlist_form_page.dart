import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../controllers/wishlist_controller.dart';
import '../models/wishlist_model.dart';
import '../utils/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/rupiah_input_formatter.dart';
import '../utils/savings_calculator.dart';
import '../utils/validators.dart';
import '../widgets/wishlist_image.dart';

/// Argumen halaman form.
/// - Tambah manual : tanpa argumen
/// - Edit          : WishlistFormArgs.edit(wishlist)
/// - Dari ML Kit   : WishlistFormArgs.fromScan(...) -> form terisi otomatis, sumber_input = ml_scan
class WishlistFormArgs {
  final WishlistModel? wishlist;
  final String? namaBarang;
  final int? hargaTarget;
  final String? kategori;
  final String? catatan;
  final String? fotoPath;
  final String sumberInput;

  const WishlistFormArgs({
    this.wishlist,
    this.namaBarang,
    this.hargaTarget,
    this.kategori,
    this.catatan,
    this.fotoPath,
    this.sumberInput = WishlistModel.sumberManual,
  });

  factory WishlistFormArgs.edit(WishlistModel wishlist) => WishlistFormArgs(wishlist: wishlist);

  factory WishlistFormArgs.fromScan({
    required String namaBarang,
    required int hargaTarget,
    String? kategori,
    String? catatan,
    String? fotoPath,
  }) =>
      WishlistFormArgs(
        namaBarang: namaBarang,
        hargaTarget: hargaTarget,
        kategori: kategori,
        catatan: catatan,
        fotoPath: fotoPath,
        sumberInput: WishlistModel.sumberMlScan,
      );

  bool get isEdit => wishlist != null;
}

class WishlistFormPage extends StatefulWidget {
  const WishlistFormPage({super.key});

  @override
  State<WishlistFormPage> createState() => _WishlistFormPageState();
}

class _WishlistFormPageState extends State<WishlistFormPage> {
  static const _kategoriList = [
    'Elektronik',
    'Fashion',
    'Hobi',
    'Kendaraan',
    'Pendidikan',
    'Perabot',
    'Travel',
    'Lainnya',
  ];

  final _formKey = GlobalKey<FormState>();

  /// Setelah submit pertama, error diperbarui otomatis saat pengguna mengetik.
  AutovalidateMode _autoValidate = AutovalidateMode.disabled;
  final _controller = Get.find<WishlistController>();
  final _namaC = TextEditingController();
  final _hargaC = TextEditingController();
  final _catatanC = TextEditingController();
  final _tanggalC = TextEditingController();

  late final WishlistFormArgs _args;
  String? _kategori;
  DateTime? _tanggal;
  String? _fotoPath;

  WishlistModel? get _lama => _args.wishlist;

  @override
  void initState() {
    super.initState();
    final arg = Get.arguments;
    _args = arg is WishlistFormArgs ? arg : const WishlistFormArgs();

    final w = _args.wishlist;
    _namaC.text = w?.namaBarang ?? _args.namaBarang ?? '';
    final harga = w?.hargaTarget ?? _args.hargaTarget;
    if (harga != null && harga > 0) _hargaC.text = RupiahInputFormatter.format(harga);
    _catatanC.text = w?.catatan ?? _args.catatan ?? '';
    _kategori = w?.kategori ?? _args.kategori;
    _tanggal = w?.tanggalTarget;
    _fotoPath = _args.fotoPath;
    _syncTanggalText();

    // Pratinjau rekomendasi diperbarui saat harga diketik.
    _hargaC.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _namaC.dispose();
    _hargaC.dispose();
    _catatanC.dispose();
    _tanggalC.dispose();
    super.dispose();
  }

  void _syncTanggalText() {
    _tanggalC.text = _tanggal == null ? '' : Fmt.tanggal(_tanggal!);
  }

  Future<void> _pilihTanggal() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final awal = _tanggal ?? today.add(const Duration(days: 30));
    final picked = await showDatePicker(
      context: context,
      initialDate: awal.isBefore(today) ? today : awal,
      firstDate: today,
      lastDate: DateTime(now.year + 20),
      helpText: 'Pilih tanggal target',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (picked != null) {
      setState(() {
        _tanggal = picked;
        _syncTanggalText();
      });
    }
  }

  Future<void> _pilihFoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Kamera'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Galeri'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;

    try {
      final file = await ImagePicker().pickImage(source: source, maxWidth: 1280, imageQuality: 80);
      if (file != null) setState(() => _fotoPath = file.path);
    } catch (e) {
      Get.snackbar(
          'Foto', 'Tidak dapat membuka ${source == ImageSource.camera ? 'kamera' : 'galeri'}.',
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  Future<void> _simpan() async {
    FocusScope.of(context).unfocus();
    setState(() => _autoValidate = AutovalidateMode.onUserInteraction);
    if (!_formKey.currentState!.validate()) return;

    final input = WishlistInput(
      namaBarang: _namaC.text,
      kategori: _kategori,
      hargaTarget: RupiahInputFormatter.parse(_hargaC.text)!,
      tanggalTarget: _tanggal!,
      catatan: _catatanC.text,
      sumberInput: _lama?.sumberInput ?? _args.sumberInput,
    );

    final hasil = _args.isEdit
        ? await _controller.updateWishlist(_lama!.id, input, fotoPath: _fotoPath)
        : await _controller.createWishlist(input, fotoPath: _fotoPath);

    // Navigator.pop (bukan Get.back) agar tidak hanya menutup snackbar.
    if (hasil != null && mounted) Navigator.of(context).pop(hasil);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final kategoriOptions = [
      ..._kategoriList,
      if (_kategori != null && !_kategoriList.contains(_kategori)) _kategori!,
    ];

    return Scaffold(
      appBar: AppBar(title: Text(_args.isEdit ? 'Edit Wishlist' : 'Tambah Wishlist')),
      body: Form(
        key: _formKey,
        autovalidateMode: _autoValidate,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_args.sumberInput == WishlistModel.sumberMlScan && !_args.isEdit)
              Card(
                color: AppTheme.mlScan.withValues(alpha: 0.1),
                child: const ListTile(
                  leading: Icon(Icons.document_scanner_outlined, color: AppTheme.mlScan),
                  title: Text('Data dari hasil scan ML Kit'),
                  subtitle: Text('Periksa kembali nama & harga sebelum disimpan.'),
                ),
              ),
            const SizedBox(height: 8),
            _FotoPicker(
              fotoPath: _fotoPath,
              fotoServer: _lama?.foto,
              onPick: _pilihFoto,
              onRemove: _fotoPath == null ? null : () => setState(() => _fotoPath = null),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _namaC,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              maxLength: 150,
              decoration: const InputDecoration(
                labelText: 'Nama barang *',
                prefixIcon: Icon(Icons.shopping_bag_outlined),
              ),
              validator: Validators.namaBarang,
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _kategori,
              decoration: const InputDecoration(
                labelText: 'Kategori',
                prefixIcon: Icon(Icons.category_outlined),
              ),
              items: [
                for (final k in kategoriOptions) DropdownMenuItem(value: k, child: Text(k)),
              ],
              onChanged: (v) => setState(() => _kategori = v),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _hargaC,
              keyboardType: TextInputType.number,
              inputFormatters: [RupiahInputFormatter()],
              decoration: const InputDecoration(
                labelText: 'Harga target *',
                prefixText: 'Rp ',
                prefixIcon: Icon(Icons.payments_outlined),
              ),
              validator: (v) => Validators.nominal(v, label: 'Harga target'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _tanggalC,
              readOnly: true,
              onTap: _pilihTanggal,
              decoration: const InputDecoration(
                labelText: 'Tanggal target *',
                prefixIcon: Icon(Icons.event),
                suffixIcon: Icon(Icons.arrow_drop_down),
              ),
              validator: (_) =>
                  Validators.tanggalTarget(_tanggal, tanggalLama: _lama?.tanggalTarget),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _catatanC,
              maxLines: 3,
              maxLength: 1000,
              decoration: const InputDecoration(
                labelText: 'Catatan',
                alignLabelWithHint: true,
                prefixIcon: Icon(Icons.notes),
              ),
            ),
            const SizedBox(height: 8),
            _RekomendasiPreview(
              harga: RupiahInputFormatter.parse(_hargaC.text),
              tanggal: _tanggal,
              terkumpul: _lama?.danaTerkumpul ?? 0,
            ),
            const SizedBox(height: 24),
            Obx(
              () => FilledButton.icon(
                onPressed: _controller.isSubmitting.value ? null : _simpan,
                icon: _controller.isSubmitting.value
                    ? const SizedBox(
                        width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.save_outlined),
                label: Text(_args.isEdit ? 'Simpan Perubahan' : 'Simpan Wishlist'),
              ),
            ),
            const SizedBox(height: 8),
            Text('* wajib diisi', style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _FotoPicker extends StatelessWidget {
  const _FotoPicker({
    required this.fotoPath,
    required this.fotoServer,
    required this.onPick,
    this.onRemove,
  });

  final String? fotoPath;
  final String? fotoServer;
  final VoidCallback onPick;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final Widget preview = fotoPath != null
        ? ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child:
                Image.file(File(fotoPath!), height: 160, width: double.infinity, fit: BoxFit.cover),
          )
        : WishlistImage(foto: fotoServer, size: double.infinity, height: 160, borderRadius: 16);

    return Stack(
      children: [
        preview,
        Positioned(
          right: 8,
          bottom: 8,
          child: Row(
            children: [
              if (onRemove != null)
                IconButton.filledTonal(
                  tooltip: 'Batalkan foto baru',
                  onPressed: onRemove,
                  icon: const Icon(Icons.close),
                ),
              const SizedBox(width: 4),
              FilledButton.tonalIcon(
                onPressed: onPick,
                icon: const Icon(Icons.add_a_photo_outlined),
                label: Text(fotoPath == null && fotoServer == null ? 'Tambah foto' : 'Ganti foto'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Rekomendasi setoran dihitung otomatis sebelum data dikirim ke server.
class _RekomendasiPreview extends StatelessWidget {
  const _RekomendasiPreview({required this.harga, required this.tanggal, required this.terkumpul});

  final int? harga;
  final DateTime? tanggal;
  final int terkumpul;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (harga == null || harga! <= 0 || tanggal == null) {
      return Card(
        child: ListTile(
          leading: const Icon(Icons.calculate_outlined),
          title: const Text('Rekomendasi setoran'),
          subtitle: const Text('Isi harga & tanggal target untuk melihat rekomendasi.'),
          textColor: theme.colorScheme.outline,
        ),
      );
    }

    final r = SavingsCalculator.hitung(
        hargaTarget: harga!, tanggalTarget: tanggal!, terkumpul: terkumpul);
    return Card(
      color: theme.colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.tips_and_updates_outlined),
                const SizedBox(width: 8),
                Text('Rekomendasi setoran', style: theme.textTheme.titleSmall),
              ],
            ),
            const SizedBox(height: 8),
            if (r.sisaDana == 0)
              const Text('Dana terkumpul sudah memenuhi target.')
            else ...[
              Text('Agar tercapai dalam ${r.sisaHari < 1 ? 1 : r.sisaHari} hari, sisihkan:'),
              const SizedBox(height: 8),
              Row(
                children: [
                  _Nilai(label: 'Per hari', nilai: r.harian),
                  _Nilai(label: 'Per minggu', nilai: r.mingguan),
                  _Nilai(label: 'Per bulan', nilai: r.bulanan),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Nilai extends StatelessWidget {
  const _Nilai({required this.label, required this.nilai});

  final String label;
  final int nilai;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelSmall),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(Fmt.rupiah(nilai), style: theme.textTheme.titleSmall),
          ),
        ],
      ),
    );
  }
}
