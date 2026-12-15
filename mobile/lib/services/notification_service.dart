import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/wishlist_model.dart';
import '../utils/app_colors.dart';
import '../utils/formatters.dart';

/// Kanal notifikasi Android (dapat diatur pengguna di Pengaturan HP).
enum KanalNotifikasi {
  pengingat('pengingat_menabung', 'Pengingat Menabung', 'Jadwal pengingat menabung rutin'),
  setoran('info_setoran', 'Setoran & Target', 'Notifikasi saat setoran dicatat atau target tercapai'),
  deadline('deadline_wishlist', 'Deadline Wishlist', 'Peringatan wishlist yang mendekati tanggal target'),
  timer('timer_nabung', 'Timer Tantangan Nabung', 'Notifikasi saat timer tantangan selesai');

  const KanalNotifikasi(this.id, this.nama, this.deskripsi);

  final String id;
  final String nama;
  final String deskripsi;

  NotificationDetails get detail => NotificationDetails(
        android: AndroidNotificationDetails(
          id,
          nama,
          channelDescription: deskripsi,
          importance: Importance.high,
          priority: Priority.high,
          color: AppColors.notifikasi,
        ),
      );
}

/// Notifikasi lokal (instan & terjadwal) dengan flutter_local_notifications.
class NotificationService {
  NotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  // Rentang ID notifikasi agar tidak saling menimpa.
  static const idUjiInstan = 1;
  static const idUjiTerjadwal = 2;
  static const idTimer = 3;
  static const idSetoranAwal = 100; // + id wishlist
  static const idDeadlineAwal = 5000; // + id wishlist
  // Pengingat terjadwal: ReminderModel.offsetIdNotifikasi (1000) + id baris SQLite.

  final FlutterLocalNotificationsPlugin _plugin;
  bool _siap = false;

  /// Fitur notifikasi hanya untuk Android (target aplikasi).
  bool get didukung => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  /// Inisialisasi plugin. Dipanggil di main.dart dan juga di isolate WorkManager.
  Future<void> initialize() async {
    if (!didukung || _siap) return;
    aturZonaWaktu();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _siap = true;
  }

  /// Zona waktu lokal untuk notifikasi terjadwal, ditentukan dari offset perangkat
  /// (WIB/WITA/WIT, atau zona lain dengan offset yang sama).
  static void aturZonaWaktu() {
    tz.initializeTimeZones();
    final offset = DateTime.now().timeZoneOffset;
    final nama = switch (offset.inMinutes) {
      420 => 'Asia/Jakarta',
      480 => 'Asia/Makassar',
      540 => 'Asia/Jayapura',
      _ => null,
    };
    tz.Location? lokasi = nama == null ? null : tz.getLocation(nama);
    lokasi ??= tz.timeZoneDatabase.locations.values.firstWhere(
      (l) => l.currentTimeZone.offset == offset,
      orElse: () => tz.UTC,
    );
    tz.setLocalLocation(lokasi);
  }

  /// Meminta izin notifikasi (Android 13+). Mengembalikan true jika diizinkan.
  Future<bool> mintaIzin() async {
    if (!didukung) return false;
    return await _android?.requestNotificationsPermission() ?? false;
  }

  Future<bool> izinAktif() async {
    if (!didukung) return false;
    return await _android?.areNotificationsEnabled() ?? false;
  }

  /// Apakah notifikasi boleh tampil tepat waktu (exact alarm, Android 12+).
  Future<bool> bisaAlarmTepat() async {
    if (!didukung) return false;
    return await _android?.canScheduleExactNotifications() ?? false;
  }

  /// Membuka layar izin "Alarm & pengingat" di Pengaturan Android.
  Future<void> mintaIzinAlarmTepat() async {
    if (!didukung) return;
    await _android?.requestExactAlarmsPermission();
  }

  // ===================== INSTAN =====================

  Future<void> tampilkan({
    required int id,
    required String judul,
    required String isi,
    KanalNotifikasi kanal = KanalNotifikasi.setoran,
  }) async {
    if (!didukung) return;
    await initialize();
    await _plugin.show(id: id, title: judul, body: isi, notificationDetails: kanal.detail);
  }

  /// Dipanggil WishlistController setelah setoran berhasil disimpan ke server.
  Future<void> notifikasiSetoran({
    required WishlistModel wishlist,
    required int nominal,
    required bool baruTercapai,
  }) {
    return tampilkan(
      id: idSetoranAwal + wishlist.id,
      judul: baruTercapai ? '🎉 Target tercapai!' : 'Setoran tercatat',
      isi: baruTercapai
          ? 'Tabungan "${wishlist.namaBarang}" sudah 100% (${Fmt.rupiah(wishlist.hargaTarget)}). Saatnya beli!'
          : '${Fmt.rupiah(nominal)} masuk ke "${wishlist.namaBarang}". '
              'Progres ${Fmt.persen(wishlist.progressPersen)}, kurang ${Fmt.rupiah(wishlist.sisaDana)}.',
    );
  }

  // ===================== TERJADWAL =====================

  /// Menjadwalkan notifikasi. [harian] = berulang setiap hari pada jam yang sama.
  /// Melempar [ArgumentError] jika jadwal sekali-jalan sudah lewat.
  Future<void> jadwalkan({
    required int id,
    required String judul,
    required String isi,
    required DateTime waktu,
    bool harian = false,
    KanalNotifikasi kanal = KanalNotifikasi.pengingat,
  }) async {
    if (!didukung) return;
    if (!harian && !waktu.isAfter(DateTime.now())) {
      throw ArgumentError('Waktu pengingat sudah lewat. Pilih waktu yang akan datang.');
    }
    await initialize();

    var jadwal = tz.TZDateTime.from(waktu, tz.local);
    final sekarang = tz.TZDateTime.now(tz.local);
    while (harian && !jadwal.isAfter(sekarang)) {
      jadwal = jadwal.add(const Duration(days: 1));
    }

    await _plugin.zonedSchedule(
      id: id,
      title: judul,
      body: isi,
      scheduledDate: jadwal,
      notificationDetails: kanal.detail,
      // Tepat waktu jika izin alarm diberikan; jika tidak, Android boleh menunda beberapa menit.
      androidScheduleMode: await bisaAlarmTepat()
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: harian ? DateTimeComponents.time : null,
    );
  }

  Future<void> batal(int id) async {
    if (!didukung) return;
    await initialize();
    await _plugin.cancel(id: id);
  }
}
