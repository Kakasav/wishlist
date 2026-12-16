import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../databases/db_helper.dart';
import '../models/reminder_model.dart';
import '../models/wishlist_model.dart';
import '../services/api_exception.dart';
import '../services/background_service.dart';
import '../services/notification_service.dart';
import 'wishlist_controller.dart';

/// Pengingat menabung (SQLite + notifikasi terjadwal), hitung mundur target (Timer.periodic),
/// simulasi proyeksi (Isolate) dan kontrol WorkManager.
class ReminderController extends GetxController with WidgetsBindingObserver {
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

  /// Notifikasi & alarm hanya tersedia di Android (tidak di browser).
  bool get notifDidukung => _notif.didukung;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    loadReminders();
    cekIzin();
    BackgroundService.isAktif().then((v) => cekDeadlineAktif.value = v);
  }

  /// Setelah kembali dari halaman pengaturan Android (Izinkan/Atur), status izin dicek ulang
  /// agar peringatan langsung hilang.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) cekIzin();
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
  Future<String?> tambah(
      {required String judul,
      required int jam,
      required int menit,
      DateTime? tanggal}) async {
    final draft = ReminderModel(
        judul: judul.trim(), jam: jam, menit: menit, tanggal: tanggal);
    if (draft.jadwalBerikutnya() == null)
      return 'Waktu pengingat sudah lewat. Pilih waktu yang akan datang.';
    try {
      final tersimpan = await _db.insertReminder(draft);
      await _jadwalkan(tersimpan);
      await loadReminders();
      return null;
    } catch (e) {
      return ApiException.ramah(e,
          cadangan: 'Maaf, pengingat belum bisa disimpan. Silakan coba lagi.');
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
      return ApiException.ramah(e,
          cadangan: 'Maaf, pengingat belum bisa diubah. Silakan coba lagi.');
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

  // ===================== HITUNG MUNDUR TARGET (Timer.periodic) =====================
  final targetBerjalan = <WishlistModel>[].obs;
  final memuatTarget = false.obs;
  final errorTarget = RxnString();

  /// Waktu sekarang, diperbarui tiap detik oleh Timer.periodic selama tab dibuka.
  final sekarang = DateTime.now().obs;
  Timer? _timer;

  Future<void> muatHitungMundur() async {
    memuatTarget(true);
    errorTarget.value = null;
    try {
      final list = await Get.find<WishlistController>().getActiveWishlists();
      list.sort((a, b) => a.tanggalTarget.compareTo(b.tanggalTarget));
      targetBerjalan.assignAll(list);
    } on ApiException catch (e) {
      errorTarget.value = e.message;
    } catch (e) {
      errorTarget.value = ApiException.ramah(e,
          cadangan:
              'Maaf, daftar wishlist belum bisa dimuat. Silakan coba lagi.');
    } finally {
      memuatTarget(false);
    }
  }

  /// Mulai hitung mundur live (setiap 1 detik) dengan Timer.periodic.
  void mulaiHitungMundur() {
    sekarang.value = DateTime.now();
    _timer ??= Timer.periodic(
        const Duration(seconds: 1), (_) => sekarang.value = DateTime.now());
  }

  void hentikanHitungMundur() {
    _timer?.cancel();
    _timer = null;
  }

  // ===================== SIMULASI PROYEKSI (ISOLATE) =====================
  final proyeksi = Rxn<HasilProyeksi>();
  final menghitung = false.obs;
  final errorProyeksi = RxnString();

  Future<void> hitungProyeksi(int budgetBulanan) async {
    menghitung(true);
    errorProyeksi.value = null;
    try {
      final wishlists =
          await Get.find<WishlistController>().getActiveWishlists();
      final input = wishlists.map(ProyeksiInput.dariWishlist).toList();
      if (input.isEmpty) {
        proyeksi.value = null;
        errorProyeksi.value =
            'Belum ada wishlist berjalan untuk disimulasikan.';
        return;
      }
      proyeksi.value =
          await IsolateService.hitungProyeksi(input, budgetBulanan);
    } on ApiException catch (e) {
      errorProyeksi.value = e.message;
    } catch (e) {
      errorProyeksi.value = ApiException.ramah(e,
          cadangan:
              'Maaf, perhitungan belum bisa dilakukan. Silakan coba lagi.');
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
    WidgetsBinding.instance.removeObserver(this);
    hentikanHitungMundur();
    super.onClose();
  }
}

/// Hasil hitung mundur satu wishlist menuju tanggal targetnya (fungsi murni, diuji unit test).
class HitungMundurTarget {
  HitungMundurTarget._(this.sisaWaktu, this.perHari, this.perMinggu);

  /// Batas waktu = akhir hari tanggal target (pukul 23.59.59).
  factory HitungMundurTarget.dari(WishlistModel w, DateTime sekarang) {
    final t = w.tanggalTarget;
    final batas = DateTime(t.year, t.month, t.day).add(const Duration(days: 1));
    final sisa = batas.difference(sekarang);
    final dana = w.sisaDana < 0 ? 0 : w.sisaDana;
    if (sisa <= Duration.zero)
      return HitungMundurTarget._(Duration.zero, dana, dana);
    final hari = (sisa.inSeconds / Duration.secondsPerDay).ceil();
    final minggu = (hari / 7).ceil();
    return HitungMundurTarget._(
        sisa, (dana / hari).ceil(), (dana / minggu).ceil());
  }

  final Duration sisaWaktu;

  /// Nominal yang perlu ditabung per hari / per minggu agar tepat waktu.
  final int perHari;
  final int perMinggu;

  bool get lewat => sisaWaktu == Duration.zero;
  int get hari => sisaWaktu.inDays;

  /// "HH:MM:SS" sisa di luar hitungan hari.
  String get jamMenitDetik {
    final d = sisaWaktu - Duration(days: hari);
    String dua(int n) => n.toString().padLeft(2, '0');
    return '${dua(d.inHours)}:${dua(d.inMinutes % 60)}:${dua(d.inSeconds % 60)}';
  }
}
