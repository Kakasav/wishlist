import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/wishlist_controller.dart';
import '../models/savings_model.dart';
import '../models/wishlist_model.dart';
import '../utils/formatters.dart';
import '../utils/rupiah_input_formatter.dart';
import '../utils/validators.dart';
import 'money_text.dart';
import 'state_views.dart';
import '../services/api_exception.dart';

/// Modal Setor / Tarik Dana. Mengembalikan wishlist terbaru jika transaksi berhasil.
Future<WishlistModel?> showSavingsSheet(
  WishlistModel wishlist, {
  String tipe = SavingsModel.tipeSetor,
}) {
  return Get.bottomSheet<WishlistModel>(
    _SavingsSheet(wishlist: wishlist, tipeAwal: tipe),
    isScrollControlled: true,
    backgroundColor: Get.theme.colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
  );
}

/// Pilih wishlist berjalan terlebih dulu, lalu buka modal setoran
/// (dipakai tombol pintas "Catat Setoran" di Dashboard).
Future<void> showPilihWishlistLaluSetor() async {
  final controller = Get.find<WishlistController>();
  final dipilih = await Get.bottomSheet<WishlistModel>(
    const _PilihWishlistSheet(),
    isScrollControlled: true,
    backgroundColor: Get.theme.colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
  );
  if (dipilih != null && controller.initialized) {
    await showSavingsSheet(dipilih);
  }
}

class _SavingsSheet extends StatefulWidget {
  const _SavingsSheet({required this.wishlist, required this.tipeAwal});

  final WishlistModel wishlist;
  final String tipeAwal;

  @override
  State<_SavingsSheet> createState() => _SavingsSheetState();
}

class _SavingsSheetState extends State<_SavingsSheet> {
  final _formKey = GlobalKey<FormState>();

  /// Setelah submit pertama, error diperbarui otomatis saat pengguna mengetik.
  AutovalidateMode _autoValidate = AutovalidateMode.disabled;
  final _nominalC = TextEditingController();
  final _catatanC = TextEditingController();
  final _controller = Get.find<WishlistController>();
  late String _tipe = widget.tipeAwal;

  bool get _isSetor => _tipe == SavingsModel.tipeSetor;

  @override
  void dispose() {
    _nominalC.dispose();
    _catatanC.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    FocusScope.of(context).unfocus();
    setState(() => _autoValidate = AutovalidateMode.onUserInteraction);
    if (!_formKey.currentState!.validate()) return;

    final hasil = await _controller.addSaving(
      wishlistId: widget.wishlist.id,
      tipe: _tipe,
      nominal: RupiahInputFormatter.parse(_nominalC.text)!,
      catatan: _catatanC.text,
    );
    // Navigator.pop (bukan Get.back) karena Get.back akan menutup snackbar lebih dulu.
    if (hasil != null && mounted) Navigator.of(context).pop(hasil);
  }

  void _isiCepat(int nominal) {
    _nominalC.text = RupiahInputFormatter.format(nominal);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final w = widget.wishlist;
    final saranCepat = <int>{
      if (w.rekomendasiHarian > 0) w.rekomendasiHarian,
      if (w.rekomendasiBulanan > 0) w.rekomendasiBulanan,
      if (w.sisaDana > 0) w.sisaDana,
    }.toList();

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        autovalidateMode: _autoValidate,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _isSetor ? 'Catat Setoran' : 'Tarik Dana Darurat',
                style: theme.textTheme.titleLarge,
              ),
              Text(w.namaBarang, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text('Terkumpul: ', style: theme.textTheme.bodySmall),
                  MoneyText(w.danaTerkumpul, style: theme.textTheme.bodySmall),
                ],
              ),
              const SizedBox(height: 16),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: SavingsModel.tipeSetor,
                    label: Text('Setor'),
                    icon: Icon(Icons.south_west),
                  ),
                  ButtonSegment(
                    value: SavingsModel.tipeTarik,
                    label: Text('Tarik'),
                    icon: Icon(Icons.north_east),
                  ),
                ],
                selected: {_tipe},
                onSelectionChanged: (v) => setState(() => _tipe = v.first),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nominalC,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [RupiahInputFormatter()],
                decoration: const InputDecoration(
                    labelText: 'Nominal', prefixText: 'Rp '),
                validator: (v) => Validators.nominal(
                  v,
                  max: _isSetor ? w.sisaDana : w.danaTerkumpul,
                  maxMessage: _isSetor
                      ? (w.sisaDana <= 0
                          ? 'Target sudah tercapai, tidak perlu setoran lagi'
                          : 'Nominal melebihi sisa target (${Fmt.rupiah(w.sisaDana)})')
                      : 'Saldo tidak mencukupi. Dana terkumpul hanya ${Fmt.rupiah(w.danaTerkumpul)}',
                ),
              ),
              if (_isSetor && saranCepat.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final n in saranCepat)
                      ActionChip(
                        label: Text(Fmt.rupiah(n)),
                        onPressed: () => _isiCepat(n),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _catatanC,
                maxLength: 255,
                decoration: const InputDecoration(
                  labelText: 'Catatan (opsional)',
                  hintText: 'mis. Sisa uang jajan',
                ),
              ),
              const SizedBox(height: 8),
              Obx(
                () => FilledButton.icon(
                  onPressed: _controller.isSubmitting.value ? null : _simpan,
                  icon: _controller.isSubmitting.value
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          _isSetor ? Icons.savings_outlined : Icons.money_off),
                  label: Text(_isSetor ? 'Simpan Setoran' : 'Tarik Dana'),
                  style: _isSetor
                      ? null
                      : FilledButton.styleFrom(
                          backgroundColor: theme.colorScheme.error),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PilihWishlistSheet extends StatefulWidget {
  const _PilihWishlistSheet();

  @override
  State<_PilihWishlistSheet> createState() => _PilihWishlistSheetState();
}

class _PilihWishlistSheetState extends State<_PilihWishlistSheet> {
  final _controller = Get.find<WishlistController>();
  late Future<List<WishlistModel>> _future;

  @override
  void initState() {
    super.initState();
    _future = _controller.getActiveWishlists();
  }

  void _muatUlang() {
    setState(() {
      _future = _controller.getActiveWishlists();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.6,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Text('Setor ke wishlist mana?',
                style: theme.textTheme.titleLarge),
          ),
          Expanded(
            child: FutureBuilder<List<WishlistModel>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return ErrorView(
                      message: ApiException.ramah(snapshot.error),
                      onRetry: _muatUlang);
                }
                final items = snapshot.data ?? [];
                if (items.isEmpty) {
                  return const EmptyView(
                      message: 'Tidak ada wishlist yang sedang berjalan.');
                }
                return ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final w = items[i];
                    return ListTile(
                      title: Text(w.namaBarang),
                      subtitle: Text(
                        '${Fmt.persen(w.progressPersen)} · sisa ${Fmt.rupiah(w.sisaDana)}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).pop(w),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
