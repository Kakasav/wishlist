import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../databases/db_helper.dart';
import '../controllers/note_controller.dart';
import '../models/note_model.dart';
import '../utils/app_colors.dart';
import '../utils/date_formatter.dart';
import '../utils/formatters.dart';
import '../utils/rupiah_input_formatter.dart';
import '../utils/validators.dart';
import '../widgets/state_views.dart';

/// Catatan Perbandingan Harga (offline, SQLite).
/// Catatan dengan nama barang yang sama dikelompokkan, dan toko termurah ditandai.
class NotesPage extends StatelessWidget {
  const NotesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(NoteController());

    return Scaffold(
      appBar: AppBar(title: const Text('Catatan Harga')),
      body: Column(
        children: [
          if (DBHelper.pakaiWeb)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  Icon(Icons.info_outline,
                      size: 16, color: Theme.of(context).colorScheme.outline),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Catatan tersimpan di browser ini saja.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.outline,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Cari barang, toko, atau catatan',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
              onChanged: (v) => controller.query.value = v,
            ),
          ),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value && controller.notes.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }
              if (controller.errorMessage.value.isNotEmpty &&
                  controller.notes.isEmpty) {
                return ErrorView(
                    message: controller.errorMessage.value,
                    onRetry: controller.loadNotes);
              }
              final kelompok = controller.kelompok;
              if (kelompok.isEmpty) {
                return EmptyView(
                  icon: Icons.price_change_outlined,
                  message: controller.notes.isEmpty
                      ? 'Belum ada catatan.\nCatat harga barang incaran di beberapa toko untuk mencari yang termurah.'
                      : 'Tidak ada catatan yang cocok.',
                );
              }
              return RefreshIndicator(
                onRefresh: controller.loadNotes,
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  itemCount: kelompok.length,
                  itemBuilder: (context, i) => _KelompokCard(
                    kelompok: kelompok[i],
                    onTambahToko: () => _bukaForm(context, controller,
                        judulAwal: kelompok[i].judul),
                    onEdit: (n) => _bukaForm(context, controller, note: n),
                    onHapus: (n) => _konfirmasiHapus(context, controller, n),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _bukaForm(context, controller),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Catatan'),
      ),
    );
  }

  Future<void> _bukaForm(
    BuildContext context,
    NoteController controller, {
    NoteModel? note,
    String? judulAwal,
  }) async {
    final berhasil = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) =>
          _NoteForm(controller: controller, note: note, judulAwal: judulAwal),
    );
    if (berhasil == true) {
      Get.snackbar(
        'Berhasil',
        note == null
            ? 'Catatan berhasil ditambahkan.'
            : 'Catatan berhasil diperbarui.',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Future<void> _konfirmasiHapus(
      BuildContext context, NoteController controller, NoteModel note) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus catatan?'),
        content: Text(
            'Catatan "${note.title}"${note.toko == null ? '' : ' di ${note.toko}'} akan dihapus.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.bahaya),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yakin != true) return;
    final ok = await controller.removeNote(note.id!);
    Get.snackbar(
      ok ? 'Berhasil' : 'Gagal',
      ok ? 'Catatan berhasil dihapus.' : controller.errorMessage.value,
      snackPosition: SnackPosition.BOTTOM,
    );
  }
}

class _KelompokCard extends StatelessWidget {
  const _KelompokCard({
    required this.kelompok,
    required this.onTambahToko,
    required this.onEdit,
    required this.onHapus,
  });

  final KelompokCatatan kelompok;
  final VoidCallback onTambahToko;
  final ValueChanged<NoteModel> onEdit;
  final ValueChanged<NoteModel> onHapus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final termurah = kelompok.termurah;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              title: Text(kelompok.judul, style: theme.textTheme.titleMedium),
              subtitle: Text(
                termurah == null
                    ? '${kelompok.catatan.length} catatan'
                    : 'Termurah di ${termurah.toko ?? 'toko tanpa nama'} · hemat ${Fmt.rupiah(kelompok.selisih)}',
              ),
              trailing: IconButton(
                tooltip: 'Tambah harga dari toko lain',
                icon: const Icon(Icons.add_business_outlined),
                onPressed: onTambahToko,
              ),
            ),
            const Divider(height: 1),
            for (final n in kelompok.catatan)
              ListTile(
                onTap: () => onEdit(n),
                leading: Icon(
                  n.id == termurah?.id
                      ? Icons.verified
                      : Icons.storefront_outlined,
                  color: n.id == termurah?.id ? AppColors.termurah : null,
                ),
                title: Row(
                  children: [
                    Expanded(
                        child: Text(n.toko ?? 'Catatan',
                            overflow: TextOverflow.ellipsis)),
                    if (n.harga != null)
                      Text(
                        Fmt.rupiah(n.harga!),
                        style: theme.textTheme.titleSmall?.copyWith(
                          color:
                              n.id == termurah?.id ? AppColors.termurah : null,
                        ),
                      ),
                  ],
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (n.id == termurah?.id)
                      const Text('Termurah',
                          style: TextStyle(
                              color: AppColors.termurah,
                              fontWeight: FontWeight.w600)),
                    if (n.content.isNotEmpty)
                      Text(n.content,
                          maxLines: 3, overflow: TextOverflow.ellipsis),
                    Text(
                      'Diubah ${DateFormatter.tanggalJam(n.updatedAt)}',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: theme.colorScheme.outline),
                    ),
                  ],
                ),
                trailing: IconButton(
                  tooltip: 'Hapus',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => onHapus(n),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NoteForm extends StatefulWidget {
  const _NoteForm({required this.controller, this.note, this.judulAwal});

  final NoteController controller;
  final NoteModel? note;
  final String? judulAwal;

  @override
  State<_NoteForm> createState() => _NoteFormState();
}

class _NoteFormState extends State<_NoteForm> {
  final _formKey = GlobalKey<FormState>();
  AutovalidateMode _autoValidate = AutovalidateMode.disabled;
  late final TextEditingController _tokoC;
  late final TextEditingController _hargaC;
  late final TextEditingController _isiC;
  TextEditingController? _judulC;
  bool _menyimpan = false;

  bool get _isEdit => widget.note != null;

  @override
  void initState() {
    super.initState();
    final n = widget.note;
    _tokoC = TextEditingController(text: n?.toko ?? '');
    _hargaC = TextEditingController(
        text: n?.harga == null ? '' : RupiahInputFormatter.format(n!.harga!));
    _isiC = TextEditingController(text: n?.content ?? '');
  }

  @override
  void dispose() {
    _tokoC.dispose();
    _hargaC.dispose();
    _isiC.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    setState(() => _autoValidate = AutovalidateMode.onUserInteraction);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _menyimpan = true);

    final judul = _judulC!.text.trim();
    final harga = RupiahInputFormatter.parse(_hargaC.text);
    final ok = _isEdit
        ? await widget.controller.editNote(
            note: widget.note!,
            title: judul,
            content: _isiC.text,
            toko: _tokoC.text,
            harga: harga)
        : await widget.controller.addNote(
            title: judul, content: _isiC.text, toko: _tokoC.text, harga: harga);

    if (!mounted) return;
    setState(() => _menyimpan = false);
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      Get.snackbar('Gagal', widget.controller.errorMessage.value,
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  @override
  Widget build(BuildContext context) {
    final saran = widget.controller.daftarBarang;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 0, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _formKey,
        autovalidateMode: _autoValidate,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(_isEdit ? 'Edit Catatan' : 'Catatan Baru',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              Autocomplete<String>(
                initialValue: TextEditingValue(
                    text: widget.note?.title ?? widget.judulAwal ?? ''),
                optionsBuilder: (v) {
                  final q = v.text.trim().toLowerCase();
                  if (q.isEmpty) return const Iterable<String>.empty();
                  return saran.where((s) =>
                      s.toLowerCase().contains(q) && s.toLowerCase() != q);
                },
                fieldViewBuilder: (context, controller, focusNode, onSubmit) {
                  _judulC = controller;
                  return TextFormField(
                    controller: controller,
                    focusNode: focusNode,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Nama barang',
                      helperText:
                          'Gunakan nama yang sama untuk membandingkan harga antar toko',
                      prefixIcon: Icon(Icons.shopping_bag_outlined),
                    ),
                    validator: Validators.namaBarang,
                  );
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _tokoC,
                textCapitalization: TextCapitalization.words,
                inputFormatters: [LengthLimitingTextInputFormatter(100)],
                decoration: const InputDecoration(
                  labelText: 'Toko (opsional)',
                  prefixIcon: Icon(Icons.storefront_outlined),
                ),
                validator: Validators.namaToko,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _hargaC,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  RupiahInputFormatter()
                ],
                decoration: const InputDecoration(
                  labelText: 'Harga',
                  helperText: 'Wajib, untuk membandingkan harga antar toko',
                  prefixText: 'Rp ',
                  prefixIcon: Icon(Icons.payments_outlined),
                ),
                validator: (v) {
                  final harga = RupiahInputFormatter.parse(v);
                  if (harga == null) return 'Harga wajib diisi';
                  if (harga <= 0) return 'Harga harus lebih dari 0';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _isiC,
                maxLines: 4,
                maxLength: 1000,
                decoration: const InputDecoration(
                  labelText: 'Catatan / alasan membeli (opsional)',
                  alignLabelWithHint: true,
                  prefixIcon: Icon(Icons.notes_outlined),
                ),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _menyimpan ? null : _simpan,
                icon: _menyimpan
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.save_outlined),
                label: Text(_isEdit ? 'Simpan Perubahan' : 'Simpan Catatan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
