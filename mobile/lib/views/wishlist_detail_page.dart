import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/wishlist_controller.dart';
import '../models/savings_model.dart';
import '../models/wishlist_model.dart';
import '../routes/app_routes.dart';
import '../utils/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/money_text.dart';
import '../widgets/savings_sheet.dart';
import '../widgets/state_views.dart';
import '../widgets/wishlist_card.dart';
import '../widgets/wishlist_image.dart';
import 'wishlist_form_page.dart';
import '../services/api_exception.dart';

/// Detail wishlist + riwayat setoran. Argumen route: id wishlist (int).
/// Memakai FutureBuilder: menunggu -> error -> data.
class WishlistDetailPage extends StatefulWidget {
  const WishlistDetailPage({super.key});

  @override
  State<WishlistDetailPage> createState() => _WishlistDetailPageState();
}

class _WishlistDetailPageState extends State<WishlistDetailPage> {
  final _controller = Get.find<WishlistController>();
  late final int _id;
  late Future<WishlistModel> _future;
  Worker? _worker;

  @override
  void initState() {
    super.initState();
    _id = Get.arguments as int;
    _future = _controller.getDetail(_id);
    // Muat ulang otomatis setiap kali ada setoran / edit dari halaman lain.
    _worker = ever(_controller.dataVersion, (_) {
      if (mounted) _muatUlang();
    });
  }

  @override
  void dispose() {
    _worker?.dispose();
    super.dispose();
  }

  void _muatUlang() {
    setState(() {
      _future = _controller.getDetail(_id);
    });
  }

  Future<void> _onRefresh() async {
    _muatUlang();
    try {
      await _future;
    } catch (_) {
      // error sudah ditampilkan oleh FutureBuilder
    }
  }

  Future<void> _hapus(WishlistModel w) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.delete_outline),
        title: const Text('Hapus wishlist?'),
        content: Text(
          '"${w.namaBarang}" beserta ${w.riwayat.length} riwayat setorannya akan dihapus permanen.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              minimumSize: const Size(88, 40),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yakin != true) return;

    final ok = await _controller.deleteWishlist(w.id);
    if (ok && mounted) Navigator.of(context).pop();
  }

  Future<void> _batalkanTransaksi(WishlistModel w, SavingsModel s) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Batalkan transaksi?'),
        content: Text(
          '${s.isSetor ? 'Setoran' : 'Penarikan'} ${Fmt.rupiah(s.nominal)} pada '
          '${Fmt.tanggalJam(s.tanggal)} akan dihapus dan saldo disesuaikan.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Tidak')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Ya, batalkan')),
        ],
      ),
    );
    if (yakin == true) await _controller.cancelSaving(w.id, s.id);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<WishlistModel>(
      future: _future,
      builder: (context, snapshot) {
        final w = snapshot.data;

        final menunggu = snapshot.connectionState != ConnectionState.done;

        Widget body;
        // Saat memuat ulang, data lama tetap ditampilkan agar layar tidak berkedip.
        if (menunggu && (w == null || snapshot.hasError)) {
          body = const Center(child: CircularProgressIndicator());
        } else if (snapshot.hasError) {
          body = ErrorView(
              message: ApiException.ramah(snapshot.error), onRetry: _muatUlang);
        } else {
          body = RefreshIndicator(
              onRefresh: _onRefresh,
              child: _DetailBody(
                wishlist: w!,
                onBatalkan: (s) => _batalkanTransaksi(w, s),
              ));
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('Detail Wishlist'),
            actions: [
              if (w != null && !snapshot.hasError) ...[
                IconButton(
                  tooltip: 'Edit',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => Get.toNamed(
                    AppRoutes.wishlistForm,
                    arguments: WishlistFormArgs.edit(w),
                  ),
                ),
                IconButton(
                  tooltip: 'Hapus',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _hapus(w),
                ),
              ],
            ],
          ),
          body: body,
          bottomNavigationBar: w == null || snapshot.hasError
              ? null
              : SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(48)),
                            onPressed: w.danaTerkumpul > 0
                                ? () => showSavingsSheet(w,
                                    tipe: SavingsModel.tipeTarik)
                                : null,
                            icon: const Icon(Icons.north_east),
                            label: const Text('Tarik Dana'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => showSavingsSheet(w),
                            icon: const Icon(Icons.savings_outlined),
                            label: const Text('Setor'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        );
      },
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.wishlist, required this.onBatalkan});

  final WishlistModel wishlist;
  final ValueChanged<SavingsModel> onBatalkan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final w = wishlist;
    final warna = w.isTercapai ? AppTheme.success : theme.colorScheme.primary;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        WishlistImage(
            foto: w.foto, size: double.infinity, height: 200, borderRadius: 16),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                w.namaBarang,
                style: theme.textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            StatusChip(wishlist: w),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            if (w.kategori != null)
              Chip(
                  label: Text(w.kategori!),
                  visualDensity: VisualDensity.compact),
            Chip(
              avatar: Icon(
                w.isFromMlScan
                    ? Icons.document_scanner_outlined
                    : Icons.edit_note,
                size: 16,
              ),
              label: Text(w.isFromMlScan ? 'Scan ML Kit' : 'Input manual'),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Dana terkumpul', style: theme.textTheme.labelMedium),
                MoneyText(
                  w.danaTerkumpul,
                  style: theme.textTheme.headlineSmall
                      ?.copyWith(color: warna, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: w.progress,
                    minHeight: 12,
                    color: warna,
                    backgroundColor: warna.withValues(alpha: 0.15),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(Fmt.persen(w.progressPersen),
                        style: theme.textTheme.titleSmall),
                    const Spacer(),
                    Text('Target ', style: theme.textTheme.bodySmall),
                    MoneyText(w.hargaTarget,
                        alwaysVisible: true, style: theme.textTheme.titleSmall),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.event),
                title: const Text('Tanggal target'),
                subtitle: Text(Fmt.tanggal(w.tanggalTarget)),
                trailing: Text(w.isTercapai ? '' : Fmt.sisaHari(w.sisaHari)),
              ),
              ListTile(
                leading: const Icon(Icons.hourglass_bottom),
                title: const Text('Sisa dana dibutuhkan'),
                subtitle: Text(Fmt.rupiah(w.sisaDana)),
              ),
              if (!w.isTercapai)
                ListTile(
                  leading: const Icon(Icons.tips_and_updates_outlined),
                  title: const Text('Rekomendasi setoran'),
                  subtitle: Text(
                    '${Fmt.rupiah(w.rekomendasiHarian)} / hari  ·  '
                    '${Fmt.rupiah(w.rekomendasiBulanan)} / bulan',
                  ),
                ),
              if (w.catatan != null)
                ListTile(
                  leading: const Icon(Icons.notes),
                  title: const Text('Catatan'),
                  subtitle: Text(w.catatan!),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text('Riwayat Setoran (${w.riwayat.length})',
            style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        if (w.riwayat.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(8),
              child: EmptyView(
                message:
                    'Belum ada setoran. Tekan "Setor" untuk mulai menabung.',
                icon: Icons.receipt_long_outlined,
              ),
            ),
          )
        else
          Card(
            child: Column(
              children: [
                for (final s in w.riwayat)
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor:
                          (s.isSetor ? AppTheme.success : AppTheme.danger)
                              .withValues(alpha: 0.12),
                      child: Icon(
                        s.isSetor ? Icons.south_west : Icons.north_east,
                        size: 18,
                        color: s.isSetor ? AppTheme.success : AppTheme.danger,
                      ),
                    ),
                    title: MoneyText(
                      s.nominal,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: s.isSetor ? AppTheme.success : AppTheme.danger,
                      ),
                    ),
                    subtitle: Text(
                      [
                        Fmt.tanggalJam(s.tanggal),
                        if (s.catatan != null) s.catatan!,
                        if (s.isFromMlScan) 'via scan ML Kit',
                      ].join(' · '),
                    ),
                    trailing: IconButton(
                      tooltip: 'Batalkan transaksi',
                      icon: const Icon(Icons.undo),
                      onPressed: () => onBatalkan(s),
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 24),
      ],
    );
  }
}
