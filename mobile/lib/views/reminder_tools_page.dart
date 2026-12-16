import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controllers/reminder_controller.dart';
import '../models/reminder_model.dart';
import '../models/wishlist_model.dart';
import '../services/background_service.dart';
import '../utils/app_colors.dart';
import '../utils/date_formatter.dart';
import '../utils/formatters.dart';
import '../utils/rupiah_input_formatter.dart';
import '../utils/validators.dart';
import '../widgets/savings_sheet.dart';
import '../widgets/state_views.dart';
import '../services/api_exception.dart';

/// Pengingat Nabung & Tools: pengingat terjadwal, hitung mundur target (Timer.periodic), simulasi proyeksi
/// (Isolate), uji notifikasi dan kontrol WorkManager.
class ReminderToolsPage extends StatelessWidget {
  const ReminderToolsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.isRegistered<ReminderController>()
        ? Get.find<ReminderController>()
        : Get.put(ReminderController(), permanent: true);

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Pengingat & Perencanaan'),
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(icon: Icon(Icons.alarm), text: 'Pengingat'),
              Tab(icon: Icon(Icons.hourglass_bottom), text: 'Hitung Mundur'),
              Tab(icon: Icon(Icons.insights_outlined), text: 'Proyeksi'),
              Tab(icon: Icon(Icons.autorenew), text: 'Otomatis'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _PengingatTab(c: c),
            _HitungMundurTab(c: c),
            _ProyeksiTab(c: c),
            _BackgroundTab(c: c),
          ],
        ),
      ),
    );
  }
}

const _teksHanyaAndroid =
    'Notifikasi dan pengingat otomatis hanya berjalan di aplikasi Android. Di browser, data tetap '
    'tersimpan tetapi notifikasi tidak muncul.';

void _pesan(String judul, String isi) =>
    Get.snackbar(judul, isi, snackPosition: SnackPosition.BOTTOM);

// =====================================================================
// TAB 1: Pengingat terjadwal
// =====================================================================

class _PengingatTab extends StatelessWidget {
  const _PengingatTab({required this.c});

  final ReminderController c;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final list = c.reminders;
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (!c.notifDidukung)
            const _InfoCard(
              icon: Icons.phone_android,
              warna: AppColors.info,
              teks: _teksHanyaAndroid,
            ),
          if (c.notifDidukung && !c.izinNotifikasi.value)
            _InfoCard(
              icon: Icons.notifications_off_outlined,
              warna: AppColors.bahaya,
              teks:
                  'Izin notifikasi belum diberikan, pengingat tidak akan tampil.',
              aksi: 'Izinkan',
              onAksi: c.mintaIzinNotifikasi,
            ),
          if (c.notifDidukung && !c.alarmTepat.value)
            _InfoCard(
              icon: Icons.schedule,
              warna: AppColors.peringatan,
              teks:
                  'Tanpa izin "Alarm & pengingat", Android bisa menunda notifikasi beberapa menit.',
              aksi: 'Atur',
              onAksi: c.mintaIzinAlarmTepat,
            ),
          FilledButton.icon(
            onPressed: () => _tambah(context),
            icon: const Icon(Icons.add_alarm),
            label: const Text('Tambah Pengingat'),
          ),
          const SizedBox(height: 16),
          if (c.isLoading.value && list.isEmpty)
            const Center(child: CircularProgressIndicator())
          else if (list.isEmpty)
            const EmptyView(
              icon: Icons.notifications_none,
              message:
                  'Belum ada pengingat.\nBuat jadwal menabung rutin, mis. setiap hari pukul 20.00.',
            )
          else
            for (final r in list) _ReminderTile(c: c, r: r),
        ],
      );
    });
  }

  Future<void> _tambah(BuildContext context) async {
    final hasil = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ReminderForm(c: c),
    );
    if (hasil == true) _pesan('Berhasil', 'Pengingat berhasil dijadwalkan.');
  }
}

class _ReminderTile extends StatelessWidget {
  const _ReminderTile({required this.c, required this.r});

  final ReminderController c;
  final ReminderModel r;

  @override
  Widget build(BuildContext context) {
    final lewat = r.jadwalBerikutnya() == null;
    final waktu = DateFormatter.jam(r.jam, r.menit);
    return Card(
      child: ListTile(
        leading:
            CircleAvatar(child: Icon(r.harian ? Icons.repeat : Icons.event)),
        title: Text(r.judul),
        subtitle: Text(
          r.harian
              ? 'Setiap hari pukul $waktu'
              : '${DateFormatter.tanggal(r.tanggal!)}, $waktu${lewat ? ' · sudah lewat' : ''}',
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Switch(
              value: r.aktif && !lewat,
              onChanged: (v) async {
                final error = await c.setAktif(r, v);
                if (error != null) _pesan('Perhatian', error);
              },
            ),
            IconButton(
              tooltip: 'Hapus',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => c.hapus(r),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReminderForm extends StatefulWidget {
  const _ReminderForm({required this.c});

  final ReminderController c;

  @override
  State<_ReminderForm> createState() => _ReminderFormState();
}

class _ReminderFormState extends State<_ReminderForm> {
  final _formKey = GlobalKey<FormState>();
  final _judulC = TextEditingController(text: 'Sisihkan uang untuk wishlist');
  bool _harian = true;
  TimeOfDay _jam = const TimeOfDay(hour: 20, minute: 0);
  DateTime _tanggal = DateTime.now();
  bool _menyimpan = false;

  @override
  void dispose() {
    _judulC.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _menyimpan = true);
    final error = await widget.c.tambah(
      judul: _judulC.text,
      jam: _jam.hour,
      menit: _jam.minute,
      tanggal: _harian ? null : DateFormatter.hariSaja(_tanggal),
    );
    if (!mounted) return;
    setState(() => _menyimpan = false);
    if (error == null) {
      Navigator.of(context).pop(true);
    } else {
      _pesan('Perhatian', error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 0, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Pengingat Baru',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            TextFormField(
              controller: _judulC,
              maxLength: 100,
              decoration: const InputDecoration(
                  labelText: 'Pesan pengingat',
                  prefixIcon: Icon(Icons.message_outlined)),
              validator: (v) => Validators.required(v, 'Pesan pengingat'),
            ),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                    value: true,
                    icon: Icon(Icons.repeat),
                    label: Text('Setiap hari')),
                ButtonSegment(
                    value: false,
                    icon: Icon(Icons.event),
                    label: Text('Sekali')),
              ],
              selected: {_harian},
              onSelectionChanged: (v) => setState(() => _harian = v.first),
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.access_time),
              title: const Text('Jam'),
              trailing: Text(DateFormatter.jam(_jam.hour, _jam.minute),
                  style: Theme.of(context).textTheme.titleMedium),
              onTap: () async {
                final t =
                    await showTimePicker(context: context, initialTime: _jam);
                if (t != null) setState(() => _jam = t);
              },
            ),
            if (!_harian)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_month),
                title: const Text('Tanggal'),
                trailing: Text(DateFormatter.tanggal(_tanggal),
                    style: Theme.of(context).textTheme.titleMedium),
                onTap: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: _tanggal,
                    firstDate: DateFormatter.hariSaja(now),
                    lastDate: DateTime(now.year + 2),
                  );
                  if (d != null) setState(() => _tanggal = d);
                },
              ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _menyimpan ? null : _simpan,
              icon: const Icon(Icons.save_outlined),
              label: const Text('Simpan Pengingat'),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================================
// TAB 2: Hitung mundur target wishlist (Timer.periodic)
// =====================================================================

class _HitungMundurTab extends StatefulWidget {
  const _HitungMundurTab({required this.c});

  final ReminderController c;

  @override
  State<_HitungMundurTab> createState() => _HitungMundurTabState();
}

class _HitungMundurTabState extends State<_HitungMundurTab> {
  @override
  void initState() {
    super.initState();
    widget.c.muatHitungMundur();
    // Timer.periodic hanya berjalan selama tab ini terlihat.
    widget.c.mulaiHitungMundur();
  }

  @override
  void dispose() {
    widget.c.hentikanHitungMundur();
    super.dispose();
  }

  Future<void> _setor(WishlistModel w) async {
    final hasil = await showSavingsSheet(w);
    if (hasil != null) await widget.c.muatHitungMundur();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final theme = Theme.of(context);
    return RefreshIndicator(
      onRefresh: c.muatHitungMundur,
      child: Obx(() {
        final list = c.targetBerjalan;
        final sekarang = c.sekarang.value;
        return ListView(
          padding: const EdgeInsets.all(16),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Text(
              'Sisa waktu menuju tanggal target tiap wishlist, diperbarui setiap detik, '
              'beserta berapa yang perlu kamu tabung per hari / per minggu agar tepat waktu.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            if (c.memuatTarget.value && list.isEmpty)
              const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()))
            else if (c.errorTarget.value != null)
              _InfoCard(
                icon: Icons.error_outline,
                warna: AppColors.bahaya,
                teks: c.errorTarget.value!,
                aksi: 'Coba lagi',
                onAksi: c.muatHitungMundur,
              )
            else if (list.isEmpty)
              const _InfoCard(
                icon: Icons.info_outline,
                warna: AppColors.info,
                teks:
                    'Belum ada wishlist yang sedang berjalan. Tambahkan wishlist dulu di menu Wishlist.',
              )
            else
              for (final w in list)
                _KartuHitungMundur(
                    w: w,
                    h: HitungMundurTarget.dari(w, sekarang),
                    onSetor: () => _setor(w)),
          ],
        );
      }),
    );
  }
}

class _KartuHitungMundur extends StatelessWidget {
  const _KartuHitungMundur(
      {required this.w, required this.h, required this.onSetor});

  final WishlistModel w;
  final HitungMundurTarget h;
  final VoidCallback onSetor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final warna = h.lewat
        ? AppColors.bahaya
        : (h.hari < 7 ? AppColors.peringatan : theme.colorScheme.primary);
    const angka = TextStyle(fontFeatures: [FontFeature.tabularFigures()]);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                    child:
                        Text(w.namaBarang, style: theme.textTheme.titleMedium)),
                const SizedBox(width: 8),
                Text('Target ${DateFormatter.tanggal(w.tanggalTarget)}',
                    style: theme.textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Icon(
                    h.lewat
                        ? Icons.warning_amber_rounded
                        : Icons.hourglass_bottom,
                    color: warna),
                const SizedBox(width: 8),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      h.lewat
                          ? 'Tanggal target sudah lewat'
                          : '${h.hari} hari ${h.jamMenitDetik}',
                      style: theme.textTheme.headlineSmall
                          ?.copyWith(color: warna, fontWeight: FontWeight.w700)
                          .merge(angka),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                  value: (w.progressPersen / 100).clamp(0, 1).toDouble(),
                  minHeight: 8),
            ),
            const SizedBox(height: 8),
            Text(
                'Terkumpul ${Fmt.rupiah(w.danaTerkumpul)} dari ${Fmt.rupiah(w.hargaTarget)} · kurang ${Fmt.rupiah(w.sisaDana)}'),
            const SizedBox(height: 4),
            Text(
              h.lewat
                  ? 'Ubah tanggal target atau setor sisa ${Fmt.rupiah(w.sisaDana)} secepatnya.'
                  : 'Perlu nabung ${Fmt.rupiah(h.perHari)}/hari atau ${Fmt.rupiah(h.perMinggu)}/minggu',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.tonalIcon(
                onPressed: onSetor,
                icon: const Icon(Icons.savings_outlined),
                label: const Text('Setor'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================================
// TAB 3: Kalkulator proyeksi multi-wishlist (Isolate)
// =====================================================================

class _ProyeksiTab extends StatefulWidget {
  const _ProyeksiTab({required this.c});

  final ReminderController c;

  @override
  State<_ProyeksiTab> createState() => _ProyeksiTabState();
}

class _ProyeksiTabState extends State<_ProyeksiTab> {
  final _formKey = GlobalKey<FormState>();
  final _budgetC =
      TextEditingController(text: RupiahInputFormatter.format(1000000));

  @override
  void dispose() {
    _budgetC.dispose();
    super.dispose();
  }

  void _hitung() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    widget.c.hitungProyeksi(RupiahInputFormatter.parse(_budgetC.text)!);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Masukkan berapa uang yang sanggup kamu tabung tiap bulan. Aplikasi akan membagi uang itu '
          'ke semua wishlist yang belum tercapai (yang targetnya paling dekat didahulukan), lalu '
          'memperkirakan kapan tiap barang bisa terbeli dan apakah sesuai tanggal targetnya.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),
        Form(
          key: _formKey,
          child: TextFormField(
            controller: _budgetC,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              RupiahInputFormatter()
            ],
            decoration: const InputDecoration(
              labelText: 'Kemampuan menabung per bulan',
              prefixText: 'Rp ',
              prefixIcon: Icon(Icons.account_balance_wallet_outlined),
            ),
            validator: (v) => Validators.nominal(v, label: 'Anggaran bulanan'),
          ),
        ),
        const SizedBox(height: 12),
        Obx(() => FilledButton.icon(
              onPressed: c.menghitung.value ? null : _hitung,
              icon: c.menghitung.value
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.calculate_outlined),
              label: const Text('Hitung Proyeksi'),
            )),
        const SizedBox(height: 16),
        Obx(() {
          final error = c.errorProyeksi.value;
          if (error != null) {
            return _InfoCard(
                icon: Icons.info_outline,
                warna: AppColors.peringatan,
                teks: error);
          }
          final hasil = c.proyeksi.value;
          if (hasil == null) return const SizedBox.shrink();
          return _HasilProyeksiView(hasil: hasil);
        }),
      ],
    );
  }
}

class _HasilProyeksiView extends StatelessWidget {
  const _HasilProyeksiView({required this.hasil});

  final HasilProyeksi hasil;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semua = hasil.bulanSemuaTercapai;
    final cukup = hasil.budgetBulanan >= hasil.kebutuhanBulanan;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          color: (cukup ? AppColors.sukses : AppColors.peringatan)
              .withValues(alpha: 0.12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  semua == null
                      ? 'Dengan anggaran ini, sebagian wishlist tidak tercapai dalam 50 tahun.'
                      : 'Semua wishlist tercapai sekitar ${DateFormatter.bulanKe(semua - 1)} ($semua bulan).',
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                Text(
                    '${hasil.jumlahTepatWaktu} dari ${hasil.items.length} wishlist tepat waktu.'),
                Text(cukup
                    ? 'Anggaranmu cukup. Minimal ${Fmt.rupiah(hasil.kebutuhanBulanan)}/bulan agar semua tepat waktu.'
                    : 'Anggaranmu kurang ${Fmt.rupiah(hasil.kebutuhanBulanan - hasil.budgetBulanan)}/bulan. '
                        'Agar semua tepat waktu butuh ${Fmt.rupiah(hasil.kebutuhanBulanan)}/bulan.'),
              ],
            ),
          ),
        ),
        for (final item in hasil.items)
          Card(
            child: ListTile(
              title: Text(item.input.nama),
              subtitle: Text(
                'Kurang ${Fmt.rupiah(item.input.sisaDana)} · sisihkan ${Fmt.rupiah(item.alokasiBulanPertama)} bulan ini\n'
                '${item.bulanTercapai == null ? 'Belum tercapai dalam 50 tahun' : 'Perkiraan terbeli ${DateFormatter.bulanKe(item.bulanTercapai! - 1)}'}'
                ' · target ${item.input.tanggalTarget != null ? DateFormatter.tanggal(item.input.tanggalTarget!) : DateFormatter.bulanKe(item.input.bulanTarget - 1)}',
              ),
              isThreeLine: true,
              trailing: Chip(
                label: Text(item.tepatWaktu ? 'Tepat waktu' : 'Telat'),
                backgroundColor:
                    (item.tepatWaktu ? AppColors.sukses : AppColors.bahaya)
                        .withValues(alpha: 0.15),
              ),
            ),
          ),
      ],
    );
  }
}

// =====================================================================
// TAB 4: Otomatis (cek deadline harian via WorkManager; uji notifikasi hanya saat debug)
// =====================================================================

class _BackgroundTab extends StatelessWidget {
  const _BackgroundTab({required this.c});

  final ReminderController c;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (!BackgroundService.didukung) ...[
          const _InfoCard(
              icon: Icons.phone_android,
              warna: AppColors.info,
              teks: _teksHanyaAndroid),
          const SizedBox(height: 8),
        ],
        Text('Pengecekan tanggal target',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              Obx(() => SwitchListTile(
                    secondary: const Icon(Icons.event_repeat),
                    title: const Text('Cek tanggal target otomatis'),
                    subtitle: const Text(
                      'Sekali sehari (perlu internet), walau aplikasi ditutup. Wishlist dengan sisa '
                      '≤ ${BackgroundService.batasHari} hari akan diingatkan.',
                    ),
                    value: c.cekDeadlineAktif.value,
                    onChanged: !BackgroundService.didukung
                        ? null
                        : (v) async {
                            await c.setCekDeadline(v);
                            _pesan(
                                'Pengecekan otomatis',
                                v
                                    ? 'Pengecekan harian diaktifkan.'
                                    : 'Pengecekan harian dimatikan.');
                          },
                  )),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.play_circle_outline),
                title: const Text('Jalankan pengecekan sekarang'),
                subtitle: const Text(
                    'Aplikasi akan memeriksa wishlist yang mendekati tanggal target.'),
                enabled: BackgroundService.didukung,
                onTap: () async {
                  await c.cekDeadlineSekarang();
                  _pesan('Pengecekan dimulai',
                      'Notifikasi akan muncul jika ada wishlist yang mendekati tanggal target.');
                },
              ),
            ],
          ),
        ),
        // Alat uji untuk pengembang; tidak tampil di aplikasi rilis.
        if (kDebugMode) ...[
          const SizedBox(height: 16),
          Text('Uji notifikasi (mode pengembang)',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.notifications_active_outlined),
                  title: const Text('Notifikasi instan'),
                  enabled: c.notifDidukung,
                  onTap: c.ujiNotifikasiInstan,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.schedule_send_outlined),
                  title: const Text('Notifikasi terjadwal (10 detik)'),
                  subtitle: const Text(
                      'Tutup aplikasi untuk memastikan notifikasi tetap muncul.'),
                  enabled: c.notifDidukung,
                  onTap: () async {
                    try {
                      await c.ujiNotifikasiTerjadwal();
                      _pesan('Terjadwal',
                          'Notifikasi akan muncul dalam 10 detik.');
                    } catch (e) {
                      _pesan(
                          'Gagal',
                          ApiException.ramah(e,
                              cadangan:
                                  'Notifikasi belum bisa dijadwalkan. Periksa izin notifikasi lalu coba lagi.'));
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard(
      {required this.icon,
      required this.warna,
      required this.teks,
      this.aksi,
      this.onAksi});

  final IconData icon;
  final Color warna;
  final String teks;
  final String? aksi;
  final VoidCallback? onAksi;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: warna.withValues(alpha: 0.12),
      child: ListTile(
        leading: Icon(icon, color: warna),
        title: Text(teks),
        trailing: aksi == null
            ? null
            : TextButton(onPressed: onAksi, child: Text(aksi!)),
      ),
    );
  }
}
