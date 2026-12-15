import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controllers/reminder_controller.dart';
import '../models/reminder_model.dart';
import '../services/background_service.dart';
import '../utils/app_colors.dart';
import '../utils/date_formatter.dart';
import '../utils/formatters.dart';
import '../utils/rupiah_input_formatter.dart';
import '../utils/validators.dart';
import '../widgets/savings_sheet.dart';
import '../widgets/state_views.dart';

/// Pengingat Nabung & Tools: pengingat terjadwal, Timer tantangan, simulasi proyeksi
/// (Isolate), uji notifikasi dan kontrol WorkManager.
class ReminderToolsPage extends StatelessWidget {
  const ReminderToolsPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Permanen agar Timer tetap berjalan walau halaman ditutup sementara.
    final c = Get.isRegistered<ReminderController>()
        ? Get.find<ReminderController>()
        : Get.put(ReminderController(), permanent: true);

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Pengingat & Tools'),
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(icon: Icon(Icons.alarm), text: 'Pengingat'),
              Tab(icon: Icon(Icons.timer_outlined), text: 'Timer'),
              Tab(icon: Icon(Icons.insights_outlined), text: 'Proyeksi'),
              Tab(icon: Icon(Icons.settings_backup_restore), text: 'Background'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _PengingatTab(c: c),
            _TimerTab(c: c),
            _ProyeksiTab(c: c),
            _BackgroundTab(c: c),
          ],
        ),
      ),
    );
  }
}

void _pesan(String judul, String isi) => Get.snackbar(judul, isi, snackPosition: SnackPosition.BOTTOM);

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
          if (!c.izinNotifikasi.value)
            _InfoCard(
              icon: Icons.notifications_off_outlined,
              warna: AppColors.bahaya,
              teks: 'Izin notifikasi belum diberikan, pengingat tidak akan tampil.',
              aksi: 'Izinkan',
              onAksi: c.mintaIzinNotifikasi,
            ),
          if (!c.alarmTepat.value)
            _InfoCard(
              icon: Icons.schedule,
              warna: AppColors.peringatan,
              teks: 'Tanpa izin "Alarm & pengingat", Android bisa menunda notifikasi beberapa menit.',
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
              message: 'Belum ada pengingat.\nBuat jadwal menabung rutin, mis. setiap hari pukul 20.00.',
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
        leading: CircleAvatar(child: Icon(r.harian ? Icons.repeat : Icons.event)),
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
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Pengingat Baru', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            TextFormField(
              controller: _judulC,
              maxLength: 100,
              decoration: const InputDecoration(labelText: 'Pesan pengingat', prefixIcon: Icon(Icons.message_outlined)),
              validator: (v) => Validators.required(v, 'Pesan pengingat'),
            ),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, icon: Icon(Icons.repeat), label: Text('Setiap hari')),
                ButtonSegment(value: false, icon: Icon(Icons.event), label: Text('Sekali')),
              ],
              selected: {_harian},
              onSelectionChanged: (v) => setState(() => _harian = v.first),
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.access_time),
              title: const Text('Jam'),
              trailing: Text(DateFormatter.jam(_jam.hour, _jam.minute), style: Theme.of(context).textTheme.titleMedium),
              onTap: () async {
                final t = await showTimePicker(context: context, initialTime: _jam);
                if (t != null) setState(() => _jam = t);
              },
            ),
            if (!_harian)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_month),
                title: const Text('Tanggal'),
                trailing: Text(DateFormatter.tanggal(_tanggal), style: Theme.of(context).textTheme.titleMedium),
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
// TAB 2: Timer tantangan nabung (Timer.periodic)
// =====================================================================

class _TimerTab extends StatelessWidget {
  const _TimerTab({required this.c});

  final ReminderController c;

  static const _pilihan = [Duration(minutes: 1), Duration(minutes: 5), Duration(minutes: 10), Duration(minutes: 25)];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Obx(() {
      final total = c.durasiTimer.value;
      final sisa = c.sisaTimer.value;
      final jalan = c.timerBerjalan.value;
      final selesai = sisa == Duration.zero;
      final progres = total.inSeconds == 0 ? 0.0 : sisa.inSeconds / total.inSeconds;

      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Tantang dirimu menyisihkan uang sebelum waktu habis. Saat selesai, notifikasi muncul '
            'dan kamu bisa langsung mencatat setoran.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          Center(
            child: SizedBox(
              width: 220,
              height: 220,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(value: progres, strokeWidth: 12),
                  Center(
                    child: Text(
                      DateFormatter.durasi(sisa),
                      style: theme.textTheme.displayMedium?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            children: [
              for (final d in _pilihan)
                ChoiceChip(
                  label: Text('${d.inMinutes} menit'),
                  selected: total == d,
                  onSelected: jalan ? null : (_) => c.pilihDurasi(d),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: jalan ? c.jedaTimer : c.mulaiTimer,
                icon: Icon(jalan ? Icons.pause : Icons.play_arrow),
                label: Text(jalan ? 'Jeda' : (sisa < total && !selesai ? 'Lanjut' : 'Mulai')),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: c.resetTimer,
                icon: const Icon(Icons.restart_alt),
                label: const Text('Reset'),
              ),
            ],
          ),
          if (selesai) ...[
            const SizedBox(height: 24),
            Card(
              color: theme.colorScheme.primaryContainer,
              child: const ListTile(
                leading: Icon(Icons.celebration_outlined),
                title: Text('Waktu habis!'),
                subtitle: Text('Catat uang yang berhasil kamu sisihkan.'),
                trailing: FilledButton(onPressed: showPilihWishlistLaluSetor, child: Text('Setor')),
              ),
            ),
          ],
        ],
      );
    });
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
  final _budgetC = TextEditingController(text: RupiahInputFormatter.format(1000000));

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
          'Simulasikan pembagian tabungan bulanan ke semua wishlist berjalan. Perhitungan dijalankan '
          'di Isolate (background thread) sehingga aplikasi tetap responsif.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),
        Form(
          key: _formKey,
          child: TextFormField(
            controller: _budgetC,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, RupiahInputFormatter()],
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
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.calculate_outlined),
              label: const Text('Hitung Proyeksi'),
            )),
        const SizedBox(height: 16),
        Obx(() {
          final error = c.errorProyeksi.value;
          if (error != null) {
            return _InfoCard(icon: Icons.info_outline, warna: AppColors.peringatan, teks: error);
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
          color: (cukup ? AppColors.sukses : AppColors.peringatan).withValues(alpha: 0.12),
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
                Text('${hasil.jumlahTepatWaktu} dari ${hasil.items.length} wishlist tepat waktu.'),
                Text('Kebutuhan agar semua tepat waktu: ${Fmt.rupiah(hasil.kebutuhanBulanan)}/bulan'
                    '${cukup ? ' ✓' : ' (kurang ${Fmt.rupiah(hasil.kebutuhanBulanan - hasil.budgetBulanan)})'}'),
                const SizedBox(height: 4),
                Text(
                  'Dihitung di Isolate dalam ${hasil.lamaHitung.inMicroseconds / 1000} ms',
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
                ),
              ],
            ),
          ),
        ),
        for (final item in hasil.items)
          Card(
            child: ListTile(
              title: Text(item.input.nama),
              subtitle: Text(
                'Sisa ${Fmt.rupiah(item.input.sisaDana)} · bulan ini ${Fmt.rupiah(item.alokasiBulanPertama)}\n'
                '${item.bulanTercapai == null ? 'Tidak tercapai' : 'Tercapai ${DateFormatter.bulanKe(item.bulanTercapai! - 1)}'}'
                ' · target ${DateFormatter.bulanKe(item.input.bulanTarget - 1)}',
              ),
              isThreeLine: true,
              trailing: Chip(
                label: Text(item.tepatWaktu ? 'Tepat' : 'Telat'),
                backgroundColor: (item.tepatWaktu ? AppColors.sukses : AppColors.bahaya).withValues(alpha: 0.15),
              ),
            ),
          ),
      ],
    );
  }
}

// =====================================================================
// TAB 4: Uji notifikasi & WorkManager
// =====================================================================

class _BackgroundTab extends StatelessWidget {
  const _BackgroundTab({required this.c});

  final ReminderController c;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Pengecekan deadline (WorkManager)', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              Obx(() => SwitchListTile(
                    secondary: const Icon(Icons.event_repeat),
                    title: const Text('Cek deadline otomatis'),
                    subtitle: const Text(
                      'Sekali sehari (perlu internet), walau aplikasi ditutup. Wishlist dengan sisa '
                      '≤ ${BackgroundService.batasHari} hari akan diingatkan.',
                    ),
                    value: c.cekDeadlineAktif.value,
                    onChanged: (v) async {
                      await c.setCekDeadline(v);
                      _pesan('WorkManager', v ? 'Pengecekan harian diaktifkan.' : 'Pengecekan harian dimatikan.');
                    },
                  )),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.play_circle_outline),
                title: const Text('Jalankan pengecekan sekarang'),
                subtitle: const Text('Tugas dikirim ke WorkManager; notifikasi muncul jika ada deadline dekat.'),
                onTap: () async {
                  await c.cekDeadlineSekarang();
                  _pesan('WorkManager', 'Tugas pengecekan dijadwalkan untuk segera dijalankan.');
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text('Uji notifikasi lokal', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.notifications_active_outlined),
                title: const Text('Notifikasi instan'),
                onTap: c.ujiNotifikasiInstan,
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.schedule_send_outlined),
                title: const Text('Notifikasi terjadwal (10 detik)'),
                subtitle: const Text('Tutup aplikasi untuk memastikan notifikasi tetap muncul.'),
                onTap: () async {
                  try {
                    await c.ujiNotifikasiTerjadwal();
                    _pesan('Terjadwal', 'Notifikasi akan muncul dalam 10 detik.');
                  } catch (e) {
                    _pesan('Gagal', '$e');
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.icon, required this.warna, required this.teks, this.aksi, this.onAksi});

  final IconData icon;
  final Color warna;
  final String teks;
  final String? aksi;
  final VoidCallback? onAksi;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: warna.withValues(alpha: 0.12),
      child: ListTile(
        leading: Icon(icon, color: warna),
        title: Text(teks),
        trailing: aksi == null ? null : TextButton(onPressed: onAksi, child: Text(aksi!)),
      ),
    );
  }
}
