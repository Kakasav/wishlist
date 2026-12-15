import 'dart:async';

import 'package:get/get.dart';

import '../databases/db_helper.dart';
import '../models/reminder_model.dart';
import '../services/api_exception.dart';
import '../services/background_service.dart';
import '../services/notification_service.dart';
import '../utils/date_formatter.dart';
import 'wishlist_controller.dart';

/// Pengingat menabung (SQLite + notifikasi terjadwal), Timer tantangan nabung,
/// simulasi proyeksi (Isolate) dan kontrol WorkManager.
class ReminderController extends GetxController {
  ReminderController({DBHelper? db, NotificationService? notif})
      : _db = db ?? DBHelper.instance,
        _notif = notif ?? Get.find<NotificationService>();

  final DBHelper _db;
  final NotificationService _notif;

  // ===================== PENGINGAT TERJADWAL =====================
  final reminders = <ReminderModel>[].obs;
  final isLoading = false.obs;
  final izinNotifikasi = true.obs;
  final alarmTepat = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadReminders();
    cekIzin();
    BackgroundService.isAktif().then((v) => cekDeadlineAktif.value = v);
  }

  Future<void> cekIzin() async {
    izinNotifikasi.value = await _notif.izinAktif();
    alarmTepat.value = await _notif.bisaAlarmTepat();
  }

  Future<void> mintaIzinNotifikasi() async {
    await _notif.mintaIzin();
    await cekIzin();
  }

  Future<void> mintaIzinAlarmTepat() async {
    await _notif.mintaIzinAlarmTepat();
    await cekIzin();
  }

  Future<void> loadReminders() async {
    isLoading(true);
    try {
      reminders.assignAll(await _db.getReminders());
    } finally {
      isLoading(false);
    }
  }

  /// Menambah pengingat. Mengembalikan pesan error, atau null jika berhasil.
  Future<String?> tambah({required String judul, required int jam, required int menit, DateTime? tanggal}) async {
    final draft = ReminderModel(judul: judul.trim(), jam: jam, menit: menit, tanggal: tanggal);
    if (draft.jadwalBerikutnya() == null) return 'Waktu pengingat sudah lewat. Pilih waktu yang akan datang.';
    try {
      final tersimpan = await _db.insertReminder(draft);
      await _jadwalkan(tersimpan);
      await loadReminders();
      return null;
    } catch (e) {
      return 'Pengingat gagal disimpan: $e';
    }
  }

  /// Mengaktifkan / menonaktifkan pengingat. Mengembalikan pesan error, atau null.
  Future<String?> setAktif(ReminderModel r, bool aktif) async {
    if (aktif && r.jadwalBerikutnya() == null) {
      return 'Waktu pengingat sekali-jalan ini sudah lewat. Hapus lalu buat pengingat baru.';
    }
    try {
      if (aktif) {
        await _jadwalkan(r);
      } else {
        await _notif.batal(r.idNotifikasi);
      }
      await _db.updateReminder(r.copyWith(aktif: aktif));
      await loadReminders();
      return null;
    } catch (e) {
      return 'Gagal mengubah pengingat: $e';
    }
  }

  Future<void> hapus(ReminderModel r) async {
    await _notif.batal(r.idNotifikasi);
    await _db.deleteReminder(r.id!);
    await loadReminders();
  }

  Future<void> _jadwalkan(ReminderModel r) {
    return _notif.jadwalkan(
      id: r.idNotifikasi,
      judul: 'Waktunya menabung! 💰',
      isi: r.judul,
      waktu: r.jadwalBerikutnya()!,
      harian: r.harian,
    );
  }

  // ===================== UJI NOTIFIKASI =====================
  Future<void> ujiNotifikasiInstan() => _notif.tampilkan(
        id: NotificationService.idUjiInstan,
        kanal: KanalNotifikasi.pengingat,
        judul: 'Uji notifikasi instan',
        isi: 'Notifikasi lokal Tabungan Wishlist berfungsi dengan baik.',
      );

  Future<void> ujiNotifikasiTerjadwal({int detik = 10}) => _notif.jadwalkan(
        id: NotificationService.idUjiTerjadwal,
        judul: 'Uji notifikasi terjadwal',
        isi: 'Notifikasi ini dijadwalkan $detik detik yang lalu.',
        waktu: DateTime.now().add(Duration(seconds: detik)),
      );

  // ===================== TIMER TANTANGAN NABUNG =====================
  final durasiTimer = const Duration(minutes: 5).obs;
  final sisaTimer = const Duration(minutes: 5).obs;
  final timerBerjalan = false.obs;
  Timer? _timer;

  void pilihDurasi(Duration d) {
    if (timerBerjalan.value) return;
    durasiTimer.value = d;
    sisaTimer.value = d;
  }

  /// Hitung mundur dengan Timer.periodic (setiap 1 detik).
  void mulaiTimer() {
    if (timerBerjalan.value) return;
    if (sisaTimer.value <= Duration.zero) sisaTimer.value = durasiTimer.value;
    timerBerjalan(true);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      final sisa = sisaTimer.value - const Duration(seconds: 1);
      if (sisa <= Duration.zero) {
        sisaTimer.value = Duration.zero;
        _hentikanTimer();
        _notif.tampilkan(
          id: NotificationService.idTimer,
          kanal: KanalNotifikasi.timer,
          judul: 'Tantangan nabung selesai! ⏱️',
          isi: 'Sesi ${DateFormatter.durasi(durasiTimer.value)} berakhir. Yuk catat setoranmu sekarang.',
        );
      } else {
        sisaTimer.value = sisa;
      }
    });
  }

  void jedaTimer() => _hentikanTimer();

  void resetTimer() {
    _hentikanTimer();
    sisaTimer.value = durasiTimer.value;
  }

  void _hentikanTimer() {
    _timer?.cancel();
    _timer = null;
    timerBerjalan(false);
  }

  // ===================== SIMULASI PROYEKSI (ISOLATE) =====================
  final proyeksi = Rxn<HasilProyeksi>();
  final menghitung = false.obs;
  final errorProyeksi = RxnString();

  Future<void> hitungProyeksi(int budgetBulanan) async {
    menghitung(true);
    errorProyeksi.value = null;
    try {
      final wishlists = await Get.find<WishlistController>().getActiveWishlists();
      final input = wishlists.map(ProyeksiInput.dariWishlist).toList();
      if (input.isEmpty) {
        proyeksi.value = null;
        errorProyeksi.value = 'Belum ada wishlist berjalan untuk disimulasikan.';
        return;
      }
      proyeksi.value = await IsolateService.hitungProyeksi(input, budgetBulanan);
    } on ApiException catch (e) {
      errorProyeksi.value = e.message;
    } catch (e) {
      errorProyeksi.value = 'Simulasi gagal: $e';
    } finally {
      menghitung(false);
    }
  }

  // ===================== WORKMANAGER =====================
  final cekDeadlineAktif = false.obs;

  Future<void> setCekDeadline(bool aktif) async {
    await BackgroundService.setAktif(aktif);
    cekDeadlineAktif.value = aktif;
  }

  Future<void> cekDeadlineSekarang() => BackgroundService.jalankanSekarang();

  @override
  void onClose() {
    _timer?.cancel();
    super.onClose();
  }
}
