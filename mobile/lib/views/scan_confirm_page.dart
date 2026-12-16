import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controllers/wishlist_controller.dart';
import '../models/scan_args.dart';
import '../models/wishlist_model.dart';
import '../routes/app_routes.dart';
import '../services/api_exception.dart';
import '../utils/app_colors.dart';
import '../utils/date_formatter.dart';
import '../utils/formatters.dart';
import '../utils/rupiah_input_formatter.dart';
import '../utils/savings_calculator.dart';
import '../utils/validators.dart';
import '../widgets/state_views.dart';

/// Halaman Konfirmasi & Koreksi Hasil Scan.
///
/// Data olahan Google ML Kit ditampilkan dalam form yang bisa diperbaiki, lalu tombol
/// "Simpan ke Server" mengirimnya lewat [WishlistController] (sumber_input = "ml_scan"):
/// - Label harga  -> POST /api/wishlists
/// - Bukti transfer -> POST /api/wishlists/{id}/savings
class ScanConfirmPage extends StatefulWidget {
  const ScanConfirmPage({super.key});

  @override
  State<ScanConfirmPage> createState() => _ScanConfirmPageState();
}

class _ScanConfirmPageState extends State<ScanConfirmPage> {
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
  final _controller = Get.find<WishlistController>();
  AutovalidateMode _autoValidate = AutovalidateMode.disabled;

  late final ScanConfirmArgs _args;
  final _namaC = TextEditingController();
  final _nominalC = TextEditingController();
  final _catatanC = TextEditingController();
  final _tanggalC = TextEditingController();

  // Mode label harga
  String? _kategori;
  late DateTime _tanggalTarget;
  bool _pakaiFoto = true;

  // Mode bukti transfer
  late Future<List<WishlistModel>> _futureWishlist;
  WishlistModel? _tujuan;
  late DateTime _tanggalTransaksi;

  bool get _modeLabel => _args.mode == ScanMode.labelHarga;

  List<int> get _kandidat =>
      (_modeLabel
          ? _args.label?.kandidatHarga
          : _args.struk?.kandidatNominal) ??
      const [];

  int? get _nominal => RupiahInputFormatter.parse(_nominalC.text);

  @override
  void initState() {
    super.initState();
    final arg = Get.arguments;
    _args = arg is ScanConfirmArgs
        ? arg
        : const ScanConfirmArgs.manual(ScanMode.labelHarga);

    final now = DateTime.now();
    if (_modeLabel) {
      _namaC.text = _args.label?.namaBarang ?? '';
      final harga = _args.label?.harga;
      if (harga != null) _nominalC.text = RupiahInputFormatter.format(harga);
      _tanggalTarget = DateTime(now.year, now.month + 3, now.day);
      _tanggalC.text = Fmt.tanggal(_tanggalTarget);
      _pakaiFoto = _args.imagePath != null;
    } else {
      final nominal = _args.struk?.nominal;
      if (nominal != null)
        _nominalC.text = RupiahInputFormatter.format(nominal);
      final t = _args.struk?.tanggal;
      // Tanggal di masa depan pasti salah baca: pakai hari ini.
      _tanggalTransaksi =
          t != null && !t.isAfter(now) ? t : DateFormatter.hariSaja(now);
      _tanggalC.text = Fmt.tanggal(_tanggalTransaksi);
      _futureWishlist = _muatWishlist();
    }
  }

  Future<List<WishlistModel>> _muatWishlist() async {
    final list = await _controller.getActiveWishlists();
    if (mounted && list.length == 1) setState(() => _tujuan = list.first);
    return list;
  }

  @override
  void dispose() {
    _namaC.dispose();
    _nominalC.dispose();
    _catatanC.dispose();
    _tanggalC.dispose();
    super.dispose();
  }

  // ===================== Aksi =====================

  Future<void> _pilihTanggal() async {
    final now = DateTime.now();
    final hariIni = DateFormatter.hariSaja(now);
    final dipilih = await showDatePicker(
      context: context,
      initialDate: _modeLabel ? _tanggalTarget : _tanggalTransaksi,
      firstDate: _modeLabel ? hariIni : DateTime(now.year - 1),
      lastDate: _modeLabel ? DateTime(now.year + 20) : hariIni,
      helpText: _modeLabel ? 'Tanggal target' : 'Tanggal transaksi',
    );
    if (dipilih == null) return;
    setState(() {
      if (_modeLabel) {
        _tanggalTarget = dipilih;
      } else {
        _tanggalTransaksi = dipilih;
      }
      _tanggalC.text = Fmt.tanggal(dipilih);
    });
  }

  Future<void> _simpan() async {
    FocusScope.of(context).unfocus();
    setState(() => _autoValidate = AutovalidateMode.onUserInteraction);
    if (!_formKey.currentState!.validate()) return;

    final WishlistModel? hasil;
    if (_modeLabel) {
      final catatan = _catatanC.text.trim();
      hasil = await _controller.createWishlistFromScan(
        namaBarang: _namaC.text.trim(),
        hargaTarget: _nominal!,
        tanggalTarget: _tanggalTarget,
        kategori: _kategori,
        catatan: catatan.isEmpty
            ? (_args.dariScan ? 'Dibuat dari scan label harga' : null)
            : catatan,
        fotoPath: _pakaiFoto ? _args.imagePath : null,
      );
    } else {
      final catatan = _catatanC.text.trim();
      hasil = await _controller.addSavingFromScan(
        wishlistId: _tujuan!.id,
        nominal: _nominal!,
        catatan: catatan.isEmpty
            ? (_args.dariScan ? null : 'Setoran manual dari halaman scan')
            : catatan,
        tanggal: DateFormatter.samaHari(_tanggalTransaksi, DateTime.now())
            ? DateTime.now()
            : DateTime(_tanggalTransaksi.year, _tanggalTransaksi.month,
                _tanggalTransaksi.day, 12),
      );
    }

    if (hasil == null || !mounted)
      return; // pesan error sudah ditampilkan controller
    // Tutup halaman scan & konfirmasi, lalu buka detail wishlist yang baru disimpan.
    Get.offNamedUntil(
      AppRoutes.wishlistDetail,
      ModalRoute.withName(AppRoutes.home),
      arguments: hasil.id,
    );
  }

  // ===================== UI =====================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title:
              Text(_modeLabel ? 'Konfirmasi Wishlist' : 'Konfirmasi Setoran')),
      body: _modeLabel
          ? _buildForm(_fieldLabel())
          : FutureBuilder<List<WishlistModel>>(
              future: _futureWishlist,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  final e = snap.error;
                  return ErrorView(
                    message: e is ApiException
                        ? e.message
                        : 'Gagal memuat daftar wishlist.',
                    onRetry: () =>
                        setState(() => _futureWishlist = _muatWishlist()),
                  );
                }
                final list = snap.data ?? const <WishlistModel>[];
                if (list.isEmpty) {
                  return EmptyView(
                    icon: Icons.savings_outlined,
                    message:
                        'Belum ada wishlist berjalan untuk menerima setoran.',
                    actionLabel: 'Buat Wishlist',
                    onAction: () => Get.offNamed(AppRoutes.wishlistForm),
                  );
                }
                return _buildForm(_fieldStruk(list));
              },
            ),
    );
  }

  Widget _buildForm(List<Widget> fields) {
    return Form(
      key: _formKey,
      autovalidateMode: _autoValidate,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _StatusBanner(args: _args),
          const SizedBox(height: 16),
          ...fields,
          if (_args.dariScan) ...[
            const SizedBox(height: 8),
            Card(
              child: ExpansionTile(
                leading: const Icon(Icons.text_snippet_outlined),
                title: const Text('Teks hasil Google ML Kit'),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [SelectableText(_args.teks)],
              ),
            ),
          ],
          const SizedBox(height: 16),
          Obx(() {
            final loading = _controller.isSubmitting.value;
            return FilledButton.icon(
              onPressed: loading ? null : _simpan,
              icon: loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.cloud_upload_outlined),
              label: const Text('Simpan ke Server'),
            );
          }),
        ],
      ),
    );
  }

  List<Widget> _fieldLabel() {
    final harga = _nominal;
    return [
      if (_args.imagePath != null) ...[
        _FotoScan(path: _args.imagePath!),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Jadikan foto barang'),
          subtitle: const Text(
              'Foto hasil scan diunggah ke server bersama wishlist.'),
          value: _pakaiFoto,
          onChanged: (v) => setState(() => _pakaiFoto = v),
        ),
        const SizedBox(height: 8),
      ],
      TextFormField(
        controller: _namaC,
        textCapitalization: TextCapitalization.sentences,
        maxLength: 150,
        decoration: const InputDecoration(
          labelText: 'Nama barang',
          prefixIcon: Icon(Icons.shopping_bag_outlined),
        ),
        validator: Validators.namaBarang,
      ),
      const SizedBox(height: 8),
      _fieldNominal(label: 'Harga target'),
      const SizedBox(height: 16),
      DropdownButtonFormField<String>(
        initialValue: _kategori,
        decoration: const InputDecoration(
          labelText: 'Kategori',
          prefixIcon: Icon(Icons.category_outlined),
        ),
        items: [
          for (final k in _kategoriList)
            DropdownMenuItem(value: k, child: Text(k))
        ],
        onChanged: (v) => setState(() => _kategori = v),
      ),
      const SizedBox(height: 16),
      _fieldTanggal(
        label: 'Tanggal target',
        validator: (_) => Validators.tanggalTarget(_tanggalTarget),
      ),
      const SizedBox(height: 16),
      _EstimasiCard(harga: harga, tanggalTarget: _tanggalTarget),
      const SizedBox(height: 16),
      _fieldCatatan(),
    ];
  }

  List<Widget> _fieldStruk(List<WishlistModel> list) {
    final tujuan = _tujuan == null
        ? null
        : list.firstWhereOrNull((w) => w.id == _tujuan!.id);
    return [
      if (_args.imagePath != null) ...[
        _FotoScan(path: _args.imagePath!),
        const SizedBox(height: 16)
      ],
      DropdownButtonFormField<int>(
        initialValue: tujuan?.id,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Setor ke wishlist',
          prefixIcon: Icon(Icons.favorite_border),
        ),
        items: [
          for (final w in list)
            DropdownMenuItem(
              value: w.id,
              child: Text('${w.namaBarang} · sisa ${Fmt.rupiah(w.sisaDana)}',
                  overflow: TextOverflow.ellipsis),
            ),
        ],
        validator: (v) => v == null ? 'Pilih wishlist tujuan setoran' : null,
        onChanged: (id) =>
            setState(() => _tujuan = list.firstWhereOrNull((w) => w.id == id)),
      ),
      const SizedBox(height: 16),
      _fieldNominal(
        label: 'Nominal setoran',
        max: tujuan?.sisaDana,
        maxMessage: tujuan == null
            ? null
            : 'Nominal melebihi sisa target (${Fmt.rupiah(tujuan.sisaDana)})',
      ),
      if (tujuan != null) ...[
        const SizedBox(height: 8),
        _ProyeksiSetoran(wishlist: tujuan, nominal: _nominal),
      ],
      const SizedBox(height: 16),
      _fieldTanggal(
        label: 'Tanggal transaksi',
        validator: (_) => _tanggalTransaksi.isAfter(DateTime.now())
            ? 'Tanggal transaksi tidak boleh melebihi hari ini'
            : null,
      ),
      const SizedBox(height: 16),
      _fieldCatatan(),
    ];
  }

  Widget _fieldNominal({required String label, int? max, String? maxMessage}) {
    final kandidat = _kandidat;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _nominalC,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            RupiahInputFormatter()
          ],
          decoration: InputDecoration(
            labelText: label,
            prefixText: 'Rp ',
            prefixIcon: const Icon(Icons.payments_outlined),
          ),
          validator: (v) => Validators.nominal(v,
              label: label, max: max, maxMessage: maxMessage),
          onChanged: (_) => setState(() {}),
        ),
        if (kandidat.length > 1) ...[
          const SizedBox(height: 8),
          Text('Angka lain yang terbaca:',
              style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final n in kandidat)
                ChoiceChip(
                  label: Text(Fmt.rupiah(n)),
                  selected: _nominal == n,
                  onSelected: (_) => setState(
                      () => _nominalC.text = RupiahInputFormatter.format(n)),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _fieldTanggal(
      {required String label, required FormFieldValidator<String> validator}) {
    return TextFormField(
      controller: _tanggalC,
      readOnly: true,
      onTap: _pilihTanggal,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.event_outlined),
        suffixIcon: const Icon(Icons.edit_calendar_outlined),
      ),
      validator: validator,
    );
  }

  Widget _fieldCatatan() {
    return TextFormField(
      controller: _catatanC,
      maxLength: 255,
      maxLines: 2,
      decoration: const InputDecoration(
        labelText: 'Catatan (opsional)',
        prefixIcon: Icon(Icons.notes_outlined),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.args});

  final ScanConfirmArgs args;

  @override
  Widget build(BuildContext context) {
    final label = args.mode == ScanMode.labelHarga;
    final (IconData icon, Color warna, String pesan) = !args.dariScan
        ? (
            Icons.edit_note,
            AppColors.info,
            'Input manual: isi data ${label ? 'barang' : 'setoran'} di bawah ini.'
          )
        : args.nominalDitemukan
            ? (
                Icons.auto_awesome,
                AppColors.mlScan,
                'Data terbaca oleh Google ML Kit. Periksa & perbaiki bila perlu sebelum disimpan.',
              )
            : (
                Icons.warning_amber_rounded,
                AppColors.peringatan,
                '${label ? 'Harga' : 'Nominal'} tidak terbaca dari gambar. Silakan isi secara manual.',
              );
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: warna.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(icon, color: warna),
          const SizedBox(width: 12),
          Expanded(child: Text(pesan)),
        ],
      ),
    );
  }
}

class _FotoScan extends StatelessWidget {
  const _FotoScan({required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.file(File(path),
          height: 160, width: double.infinity, fit: BoxFit.cover),
    );
  }
}

/// Estimasi nabung harian/bulanan sebelum data dikirim ke server.
class _EstimasiCard extends StatelessWidget {
  const _EstimasiCard({required this.harga, required this.tanggalTarget});

  final int? harga;
  final DateTime tanggalTarget;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (harga == null || harga! <= 0) {
      return const Card(
        child: ListTile(
          leading: Icon(Icons.calculate_outlined),
          title: Text('Estimasi nabung'),
          subtitle: Text('Isi harga untuk melihat estimasi setoran.'),
        ),
      );
    }
    final r = SavingsCalculator.hitung(
        hargaTarget: harga!, tanggalTarget: tanggalTarget);
    Widget nilai(String label, int n) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.labelSmall),
              FittedBox(
                  child:
                      Text(Fmt.rupiah(n), style: theme.textTheme.titleSmall)),
            ],
          ),
        );
    return Card(
      color: theme.colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Estimasi nabung (${r.sisaHari < 1 ? 1 : r.sisaHari} hari)',
                style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Row(children: [
              nilai('Per hari', r.harian),
              nilai('Per minggu', r.mingguan),
              nilai('Per bulan', r.bulanan)
            ]),
          ],
        ),
      ),
    );
  }
}

/// Progres wishlist setelah setoran ini dicatat.
class _ProyeksiSetoran extends StatelessWidget {
  const _ProyeksiSetoran({required this.wishlist, required this.nominal});

  final WishlistModel wishlist;
  final int? nominal;

  @override
  Widget build(BuildContext context) {
    final setor = (nominal ?? 0).clamp(0, wishlist.sisaDana);
    final baru = wishlist.danaTerkumpul + setor;
    final progres = wishlist.hargaTarget == 0
        ? 0.0
        : (baru / wishlist.hargaTarget).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LinearProgressIndicator(
            value: progres,
            minHeight: 8,
            borderRadius: BorderRadius.circular(8)),
        const SizedBox(height: 4),
        Text(
          progres >= 1
              ? 'Setoran ini membuat target tercapai 100%! 🎉'
              : 'Setelah setor: ${Fmt.rupiah(baru)} dari ${Fmt.rupiah(wishlist.hargaTarget)} '
                  '(${Fmt.persen(progres * 100)})',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
